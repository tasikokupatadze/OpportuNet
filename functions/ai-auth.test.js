const test = require("node:test");
const assert = require("node:assert/strict");
const {ServerResponse} = require("node:http");
const {getAuth} = require("firebase-admin/auth");
const {callAI} = require("./index");

test("AI validates Firebase tokens before processing prompts", async (t) => {
  const verifier = t.mock.method(getAuth(), "verifyIdToken", async (token) => {
    if (token === "signed-in") return {uid: "student"};
    throw new Error("Invalid test token");
  });
  for (const [header, status] of [
    ["", 401], ["Bearer invalid", 401], ["Bearer signed-in", 400],
  ]) {
    // An empty prompt stops at validation, before any paid model request.
    const req = {method: "POST", headers: {}, get: () => header, body: {}};
    const res = new ServerResponse(req);
    res.status = (code) => {
      res.statusCode = code;
      return res;
    };
    res.json = () => res.end();
    await callAI(req, res);
    assert.equal(res.statusCode, status);
  }
  assert.equal(verifier.mock.callCount(), 2);
});
