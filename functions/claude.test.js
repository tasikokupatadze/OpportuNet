const test = require("node:test");
const assert = require("node:assert");
const {toClaudeRequest} = require("./claude");

test("system messages become the system prompt", () => {
  const out = toClaudeRequest([
    {role: "system", content: "Be brief."},
    {role: "user", content: "Hi"},
  ]);
  assert.strictEqual(out.system, "Be brief.");
  assert.deepStrictEqual(out.messages, [{role: "user", content: "Hi"}]);
});

test("consecutive turns of the same role are merged", () => {
  const out = toClaudeRequest([
    {role: "user", content: "First"},
    {role: "user", content: "Second"},
    {role: "assistant", content: "Reply"},
  ]);
  assert.deepStrictEqual(out.messages, [
    {role: "user", content: "First\n\nSecond"},
    {role: "assistant", content: "Reply"},
  ]);
});

test("leading assistant turns are dropped", () => {
  // The app trims old turns, which can leave an assistant reply first.
  const out = toClaudeRequest([
    {role: "system", content: "S"},
    {role: "assistant", content: "Old reply"},
    {role: "user", content: "Question"},
  ]);
  assert.deepStrictEqual(out.messages, [{role: "user", content: "Question"}]);
});

test("input messages are not modified", () => {
  const input = [
    {role: "user", content: "A"},
    {role: "user", content: "B"},
  ];
  toClaudeRequest(input);
  assert.strictEqual(input[0].content, "A");
});
