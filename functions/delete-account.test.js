const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {deleteAccount} = require("./index");
const {deleteUserData} = require("./delete-account");

test("account deletion refuses callers without a valid token", async (t) => {
  t.mock.method(getAuth(), "verifyIdToken", async () => {
    throw new Error("Invalid test token");
  });
  const erased = t.mock.method(getAuth(), "deleteUser", async () => {});
  for (const [method, header, status] of [
    ["GET", "", 405], ["POST", "", 401], ["POST", "Bearer invalid", 401],
  ]) {
    const req = {method, headers: {}, get: () => header, body: {}};
    const res = new ServerResponse(req);
    res.status = (code) => {
      res.statusCode = code;
      return res;
    };
    res.json = () => res.end();
    await deleteAccount(req, res);
    assert.equal(res.statusCode, status);
  }
  assert.equal(erased.mock.callCount(), 0);
});

test("a comment outside a post does not stop the deletion", async () => {
  const deleted = [];
  const stray = {ref: {path: "comments/stray", parent: {parent: null}}};
  const query = (docs) => {
    const q = {where: () => q, get: async () => ({docs})};
    return q;
  };
  const db = {
    collection: () => ({...query([]), doc: (id) => id}),
    collectionGroup: () => query([stray]),
    runTransaction: (run) => run({
      get: async (ref) => {
        assert.ok(ref, "transaction.get needs a reference");
        return {exists: true};
      },
      delete: (ref) => deleted.push(ref.path),
      update: () => assert.fail("there is no post to update"),
    }),
    recursiveDelete: async (id) => deleted.push(`users/${id}`),
  };
  const bucket = {file: () => ({delete: async () => {}})};
  await deleteUserData(db, bucket, "u1");
  assert.deepEqual(deleted, ["comments/stray", "users/u1"]);
});
