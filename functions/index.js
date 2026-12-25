const {setGlobalOptions} = require("firebase-functions/v2");
const {onRequest} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore} = require("firebase-admin/firestore");
const {getStorage} = require("firebase-admin/storage");
const cors = require("cors")({origin: true});
const {defineSecret} = require("firebase-functions/params");

const {draftMessages} = require("./opportunity-prompt");
const {tbilisiDay} = require("./stats-logic");
const {deleteUserData} = require("./delete-account");
const {askClaude} = require("./claude");

const ANTHROPIC_API_KEY = defineSecret("ANTHROPIC_API_KEY");

initializeApp();
setGlobalOptions({maxInstances: 10});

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
  const decoded = await getAuth().verifyIdToken(header.slice(7));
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
        return res.status(401).json({error: "Invalid sign-in token"});
      }
      if (!uid) {
        return res.status(401).json({error: "Sign in required"});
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

// Erases the signed-in caller's data, then their sign-in. The sign-in goes
// last so the user can retry if anything before it fails.
exports.deleteAccount = onRequest(
    {timeoutSeconds: 300, cors: true},
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "Use POST"});
      }
      let uid;
      try {
        uid = await callerUid(req);
      } catch (err) {
        logger.warn("deleteAccount token rejected", {code: err.code});
      }
      if (!uid) return res.status(401).json({error: "Sign in required"});

      try {
        await deleteUserData(getFirestore(), getStorage().bucket(), uid);
        await getAuth().deleteUser(uid);
        res.json({deleted: true});
      } catch (error) {
        if (error.code === "auth/user-not-found") {
          return res.json({deleted: true});
        }
        logger.error("deleteAccount failed", {uid, msg: error.message});
        res.status(500).json({error: "Account deletion failed"});
      }
    });

exports.aggregateOpportunityStats =
    require("./stats").aggregateOpportunityStats;

exports.collectOpportunities =
    require("./collect").collectOpportunitiesJob(ANTHROPIC_API_KEY);
