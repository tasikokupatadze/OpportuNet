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
const {askClaude} = require("./claude");
const {takeAiTurn} = require("./ai-limit");
const {signedInRecently, deleteAccountData} = require("./delete-account");
const {needsEmailVerification} = require("./verified-email");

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
async function callerToken(req) {
  const header = req.get("Authorization") || "";
  if (!header.startsWith("Bearer ")) return null;
  return getAuth().verifyIdToken(header.slice(7));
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

/**
 * Adds the CORS headers the web app needs. A browser's preflight (OPTIONS)
 * is answered by cors itself, which then never calls back.
 * @param {object} req The incoming request.
 * @param {object} res The response.
 * @return {Promise<boolean>} True when the request is already answered.
 */
function allowBrowser(req, res) {
  return new Promise((resolve, reject) => {
    cors(req, res, (err) => {
      if (err) reject(err);
      else resolve(false);
    });
    if (res.writableEnded) resolve(true);
  });
}

exports.callAI = onRequest(
    {secrets: [ANTHROPIC_API_KEY], timeoutSeconds: 120},
    async (req, res) => {
      if (await allowBrowser(req, res)) return;

      if (req.method !== "POST") {
        return res.status(405).json({error: "Use POST"});
      }

      let token;
      try {
        token = await callerToken(req);
      } catch (err) {
        logger.warn("callAI token rejected",
            {code: err.code, msg: err.message});
        return res.status(401).json({error: "Invalid sign-in token"});
      }
      if (!token) {
        return res.status(401).json({error: "Sign in required"});
      }
      const uid = token.uid;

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
        // Before the paid call and before the allowance, so an unconfirmed
        // address can neither spend money nor use up a daily quota.
        if (await needsEmailVerification(getFirestore(), token)) {
          logger.warn("callAI blocked, email not verified", {uid});
          return res.status(403).json({error: "Verify your email first"});
        }
        // Counted before the paid call, so failed and parallel requests count.
        const allowed = await takeAiTurn(
            getFirestore(), uid, tbilisiDay(new Date()));
        if (!allowed) {
          logger.warn("Daily AI limit reached", {uid});
          return res.status(429).json({error: "Daily AI limit reached"});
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

exports.deleteAccount = onRequest(
    {timeoutSeconds: 540, maxInstances: 3},
    async (req, res) => {
      if (await allowBrowser(req, res)) return;
      if (req.method !== "POST") {
        return res.status(405).json({error: "Use POST"});
      }
      const header = req.get("Authorization") || "";
      let decoded;
      try {
        if (!header.startsWith("Bearer ")) throw new Error("No token");
        // true: also refuse tokens of deleted or disabled accounts.
        decoded = await getAuth().verifyIdToken(header.slice(7), true);
      } catch (err) {
        logger.warn("deleteAccount token rejected", {code: err.code});
        return res.status(401).json({error: "Sign in required"});
      }
      // The account always comes from the token, never from the request body.
      if (!signedInRecently(decoded, Date.now())) {
        return res.status(403).json({error: "Sign in again first"});
      }
      try {
        await deleteAccountData({
          db: getFirestore(), auth: getAuth(), bucket: getStorage().bucket(),
        }, decoded.uid);
        res.json({deleted: true});
      } catch (error) {
        logger.error("deleteAccount failed", {
          uid: decoded.uid, code: error.code, msg: error.message,
        });
        res.status(500).json({error: "Deletion did not finish"});
      }
    });

exports.aggregateOpportunityStats =
    require("./stats").aggregateOpportunityStats;

exports.collectOpportunities =
    require("./collect").collectOpportunitiesJob(ANTHROPIC_API_KEY);
