const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const deletion = require("./delete-account");

const deleted = [];
let fail = false;
deletion.deleteAccountData = async (services, uid) => {
  if (fail) throw new Error("Firestore is down");
  deleted.push(uid);
};
process.env.FIREBASE_CONFIG = JSON.stringify(
    {projectId: "demo", storageBucket: "demo.appspot.com"});
const {deleteAccount} = require("./index");

/**
 * Calls the endpoint.
 * @param {string} header The Authorization header.
 * @param {string} method HTTP method.
 * @return {Promise<number>} The status code.
 */
async function call(header, method = "POST") {
  // The body names another user; it must be ignored.
  const req = {method, headers: {}, get: () => header, body: {uid: "victim"}};
  const res = new ServerResponse(req);
  res.status = (code) => {
    res.statusCode = code;
    return res;
  };
  res.json = () => res.end();
  await deleteAccount(req, res);
  return res.statusCode;
}

test("only a user who just signed in can delete, and only themselves",
    async (t) => {
      const now = Math.floor(Date.now() / 1000);
      t.mock.method(getAuth(), "verifyIdToken", async (token, revoked) => {
        assert.equal(revoked, true);
        if (token === "fresh") return {uid: "nino", auth_time: now - 10};
        if (token === "old") return {uid: "nino", auth_time: now - 3600};
        throw new Error("bad token");
      });
      assert.equal(await call(""), 401);
      assert.equal(await call("Bearer bad"), 401);
      assert.equal(await call("Bearer old"), 403);
      assert.equal(await call("Bearer fresh", "GET"), 405);
      assert.deepEqual(deleted, []);
      assert.equal(await call("Bearer fresh"), 200);
      assert.deepEqual(deleted, ["nino"]);
      fail = true;
      assert.equal(await call("Bearer fresh"), 500);
    });

test("a token without a sign-in time is not recent", () => {
  assert.equal(deletion.signedInRecently({}, Date.now()), false);
});

test("a browser's preflight is answered at once", async () => {
  const {callAI} = require("./index");
  for (const endpoint of [deleteAccount, callAI]) {
    const req = {
      method: "OPTIONS",
      headers: {
        "origin": "https://opportunet.example",
        "access-control-request-method": "POST",
      },
      get: () => "",
    };
    const res = new ServerResponse(req);
    const answered = await Promise.race([
      endpoint(req, res).then(() => true),
      new Promise((resolve) => setTimeout(() => resolve(false), 500)),
    ]);
    assert.equal(answered, true);
    assert.equal(res.statusCode, 204);
  }
});
