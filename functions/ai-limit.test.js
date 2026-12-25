const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {USER_DAILY_LIMIT, TOTAL_DAILY_LIMIT, TOTAL_SHARDS, takeAiTurn} =
    require("./ai-limit");

/**
 * Just enough Firestore for takeAiTurn.
 * @return {object} The fake, with its documents in `docs`.
 */
function fakeDb() {
  const docs = new Map();
  const writes = new Map();
  return {
    docs,
    writes,
    collection: (name) => ({doc: (id) => `${name}/${id}`}),
    runTransaction: (work) => work({
      get: async (ref) => ({get: (key) => (docs.get(ref) || {})[key]}),
      set: (ref, data) => {
        docs.set(ref, data);
        writes.set(ref, (writes.get(ref) || 0) + 1);
      },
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
      const today = [...db.docs.entries()].filter(([ref, doc]) =>
        ref.startsWith("aiUsage/total_") && doc.day === "2026-12-24");
      assert.equal(today.reduce((sum, [, doc]) => sum + doc.count, 0), 1);
    });

test("many accounts together cannot pass the app-wide limit", async () => {
  const db = fakeDb();
  let allowed = 0;
  for (let i = 0; i < TOTAL_DAILY_LIMIT + 50; i++) {
    if (await takeAiTurn(db, `user${i}`, "2026-12-23")) allowed++;
  }
  assert.equal(allowed, TOTAL_DAILY_LIMIT);
});

test("requests from different students write different documents",
    async () => {
      const db = fakeDb();
      const requests = TOTAL_SHARDS * 4;
      for (let i = 0; i < requests; i++) {
        await takeAiTurn(db, `user${i}`, "2026-12-23",
            () => i / requests);
      }
      // Apart from each student's own document, no document is written by
      // every request, so parallel requests do not all collide.
      const shared = [...db.writes.entries()]
          .filter(([ref]) => !ref.startsWith("aiUsage/user_"));
      assert.equal(shared.length, TOTAL_SHARDS);
      for (const [, count] of shared) assert.equal(count, 4);
    });

test("a full shard sends the request to one with room", async () => {
  const db = fakeDb();
  db.docs.set("aiUsage/total_0",
      {day: "2026-12-23", count: TOTAL_DAILY_LIMIT / TOTAL_SHARDS});
  assert.equal(await takeAiTurn(db, "a", "2026-12-23", () => 0), true);
  assert.equal(db.docs.get("aiUsage/total_1").count, 1);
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
