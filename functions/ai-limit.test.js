const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {USER_DAILY_LIMIT, TOTAL_DAILY_LIMIT, takeAiTurn} =
    require("./ai-limit");

/**
 * Just enough Firestore for takeAiTurn.
 * @return {object} The fake, with its documents in `docs`.
 */
function fakeDb() {
  const docs = new Map();
  return {
    docs,
    collection: (name) => ({doc: (id) => `${name}/${id}`}),
    runTransaction: (work) => work({
      get: async (ref) => ({get: (key) => (docs.get(ref) || {})[key]}),
      set: (ref, data) => docs.set(ref, data),
    }),
  };
}

test("a user is stopped at the daily limit and starts again next day",
    async () => {
      const db = fakeDb();
      for (let i = 0; i < USER_DAILY_LIMIT; i++) {
        assert.equal(await takeAiTurn(db, "a", "2026-12-23"), true);
      }
      assert.equal(await takeAiTurn(db, "a", "2026-12-23"), false);
      assert.equal(await takeAiTurn(db, "b", "2026-12-23"), true);
      assert.equal(await takeAiTurn(db, "a", "2026-12-24"), true);
      assert.equal(db.docs.get("aiUsage/total").count, 1);
    });

test("many accounts together cannot pass the app-wide limit", async () => {
  const db = fakeDb();
  let allowed = 0;
  for (let i = 0; i < TOTAL_DAILY_LIMIT + 50; i++) {
    if (await takeAiTurn(db, `user${i}`, "2026-12-23")) allowed++;
  }
  assert.equal(allowed, TOTAL_DAILY_LIMIT);
});

test("callAI answers 429 without a paid request once the limit is used",
    async (t) => {
      const db = fakeDb();
      let paid = 0;
      t.mock.method(require("firebase-admin/firestore"), "getFirestore",
          () => db);
      t.mock.method(require("./claude"), "askClaude", async () => {
        paid++;
        return "answer";
      });
      process.env.ANTHROPIC_API_KEY = "test";
      const {callAI} = require("./index"); // Also starts the Firebase app.
      t.mock.method(getAuth(), "verifyIdToken",
          async () => ({uid: "a", email_verified: true}));

      const codes = [];
      for (let i = 0; i < USER_DAILY_LIMIT + 5; i++) {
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
        codes.push(res.statusCode);
      }
      assert.equal(paid, USER_DAILY_LIMIT);
      assert.deepEqual(codes.slice(-5), [429, 429, 429, 429, 429]);
    });
