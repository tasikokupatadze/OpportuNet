const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {deleteAccount} = require("./index");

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
