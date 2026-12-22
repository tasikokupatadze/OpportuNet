const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {needsEmailVerification} = require("./verified-email");

/**
 * Just enough Firestore for the profile lookup.
 * @param {object} profiles Documents keyed by user id.
 * @return {object} The fake.
 */
function fakeDb(profiles) {
  return {
    collection: () => ({doc: (uid) => ({get: async () => ({
      exists: uid in profiles,
      get: (key) => (profiles[uid] || {})[key],
    })})}),
  };
}

const profiles = {
  nino: {requiresEmailVerification: true}, // signed up, never confirmed
  dato: {}, // signed up before verification became mandatory
};

test("only an unconfirmed account that was asked to verify is held back",
    async () => {
      const db = fakeDb(profiles);
      const check = (uid, verified) =>
        needsEmailVerification(db, {uid, email_verified: verified});

      assert.equal(await check("nino", false), true);
      assert.equal(await check("nino", true), false); // confirmed since
      assert.equal(await check("dato", false), false); // older account
      assert.equal(await check("dato", true), false);
      assert.equal(await check("gone", false), true); // no profile
      // A token with no email_verified claim at all counts as unconfirmed.
      assert.equal(await needsEmailVerification(db, {uid: "nino"}), true);
    });

test("callAI refuses an unconfirmed account before paying for anything",
    async (t) => {
      let paid = 0;
      let counted = 0;
      let tokenUid = "nino";
      let tokenVerified = false;
      t.mock.method(require("firebase-admin/firestore"), "getFirestore",
          () => fakeDb(profiles));
      t.mock.method(require("./ai-limit"), "takeAiTurn", async () => {
        counted++;
        return true;
      });
      t.mock.method(require("./claude"), "askClaude", async () => {
        paid++;
        return "answer";
      });
      process.env.ANTHROPIC_API_KEY = "test";
      const {callAI} = require("./index"); // Also starts the Firebase app.
      t.mock.method(getAuth(), "verifyIdToken", async () => ({
        uid: tokenUid, email_verified: tokenVerified,
      }));

      /**
       * Asks one question.
       * @return {Promise<number>} The status code.
       */
      async function ask() {
        const req = {
          method: "POST", headers: {}, get: () => "Bearer token",
          body: {messages: [{role: "user", content: "Hi"}]},
        };
        const res = new ServerResponse(req);
        res.status = (code) => {
          res.statusCode = code;
          return res;
        };
        res.json = () => res.end();
        await callAI(req, res);
        return res.statusCode;
      }

      assert.equal(await ask(), 403);
      assert.equal(paid, 0);
      assert.equal(counted, 0); // No daily allowance was used up either.

      tokenVerified = true; // Confirmed the address.
      assert.equal(await ask(), 200);

      tokenUid = "dato"; // Older account, never asked to verify.
      tokenVerified = false;
      assert.equal(await ask(), 200);
      assert.equal(paid, 2);
    });
