const {setGlobalOptions} = require("firebase-functions/v2");
const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const cors = require("cors")({origin: true});
const {defineSecret} = require("firebase-functions/params");

const {draftMessages} = require("./opportunity-prompt");
const {tbilisiDay} = require("./stats-logic");
const {askClaude} = require("./claude");

const ANTHROPIC_API_KEY = defineSecret("ANTHROPIC_API_KEY");

admin.initializeApp();
setGlobalOptions({maxInstances: 10});

// shortcut: requests without a token are still allowed so the Play Store
// version from before this change keeps working. Flip to true once most
// users have updated (check the "callAI without token" log line).
const REQUIRE_AUTH = false;

const MAX_MESSAGES = 30;
const MAX_TOTAL_CHARS = 80000;

/**
 * Returns the caller's uid, null when no token was sent, or throws when a
 * token was sent but is invalid.
 * @param {object} req The incoming request.
 * @return {Promise<string|null>} The verified uid or null.
 */
async function callerUid(req) {
  const header = req.get("Authorization") || "";
  if (!header.startsWith("Bearer ")) return null;
  const decoded = await admin.auth().verifyIdToken(header.slice(7));
  return decoded.uid;
}

/**
 * Checks the chat messages the app sends before they reach Claude.
 * @param {*} messages The request's messages field.
 * @return {boolean} Whether the messages are a reasonable chat.
 */
function validMessages(messages) {
  if (!Array.isArray(messages) || messages.length === 0) return false;
  if (messages.length > MAX_MESSAGES) return false;
  let total = 0;
  for (const m of messages) {
    if (!m || typeof m.content !== "string") return false;
    if (!["system", "user", "assistant"].includes(m.role)) return false;
    total += m.content.length;
  }
  return total <= MAX_TOTAL_CHARS;
}

exports.callAI = onRequest(
    {secrets: [ANTHROPIC_API_KEY], timeoutSeconds: 120},
    async (req, res) => {
      await new Promise((resolve, reject) => {
        cors(req, res, (err) => {
          if (err) reject(err);
          else resolve();
        });
      });

      if (req.method !== "POST") {
        return res.status(405).json({error: "Use POST"});
      }

      let uid;
      try {
        uid = await callerUid(req);
      } catch (err) {
        logger.warn("callAI token rejected",
            {code: err.code, msg: err.message});
        // Until REQUIRE_AUTH is on, a bad token is treated like no token
        // (which is already allowed) instead of failing the chat.
        if (REQUIRE_AUTH) {
          return res.status(401).json({error: "Invalid sign-in token"});
        }
        uid = null;
      }
      if (!uid) {
        if (REQUIRE_AUTH) {
          return res.status(401).json({error: "Sign in required"});
        }
        logger.warn("callAI without token");
      }

      // "Fill with AI": the app sends only the post; the prompt lives here
      // so the daily collector uses the same one.
      const draftPost = req.body && req.body.draftPost;
      const isDraft = typeof draftPost === "string";
      const messages = isDraft ?
        draftMessages(draftPost, tbilisiDay(new Date())) :
        req.body && req.body.messages;
      if (!validMessages(messages)) {
        return res.status(400).json({error: "Invalid messages"});
      }

      try {
        const key = ANTHROPIC_API_KEY.value();
        if (!key) {
          logger.error("Missing Anthropic API key");
          return res.status(500).json({error: "AI is not configured"});
        }
        const text = await askClaude(key, messages);
        // Same shape the Groq (OpenAI-style) API returned, so app versions
        // already installed keep working.
        res.json({choices: [{message: {role: "assistant", content: text}}]});
      } catch (error) {
        logger.error(error.message, {uid, status: error.status});
        // Details stay in the logs; the app only needs to know it failed.
        res.status(502).json({error: "AI request failed"});
      }
    });

exports.aggregateOpportunityStats =
    require("./stats").aggregateOpportunityStats;

exports.collectOpportunities =
    require("./collect").collectOpportunitiesJob(ANTHROPIC_API_KEY);
