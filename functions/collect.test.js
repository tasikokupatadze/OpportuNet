const test = require("node:test");
const assert = require("node:assert/strict");
const Module = require("node:module");
const {parseFeed} = require("./collect-logic");
const {parseDraft} = require("./opportunity-prompt");

test("an article Claude refuses does not block the ones after it",
    async () => {
      const stored = [];
      const errors = [];
      const seen = new Set();
      const source = {
        id: "s", get: (key) => ({feedUrl: "https://f.org", name: "F"})[key],
        ref: {update: async (data) => errors.push(data.lastError)},
      };
      const empty = {get: async () => ({docs: []})};
      const collections = {
        opportunitySources: {where: () => ({limit: () => ({
          get: async () => ({docs: [source], size: 1}),
        })})},
        pendingOpportunities: {doc: (id) => ({
          get: async () => ({exists: seen.has(id)}),
          create: async (data) => {
            seen.add(id);
            stored.push([data.sourceTitle, data.status]);
          },
        })},
      };
      const item = (name) => `<item><title>${name}</title>` +
        `<link>https://a.org/${name}</link></item>`;
      let calls = 0;
      const stubs = {
        "firebase-admin/firestore": {
          getFirestore: () => ({
            collection: (name) => collections[name] || {select: () => empty},
          }),
          FieldValue: {serverTimestamp: () => 0},
          Timestamp: {fromDate: (date) => date},
        },
        "axios": {get: async () => ({data: item("refused") + item("good")})},
        "firebase-functions/logger": {info() {}, warn() {}},
        "./claude": {askClaude: async (key, messages) => {
          calls++;
          if (JSON.stringify(messages).includes("a.org/refused")) {
            throw Object.assign(new Error("declined"), {refused: true});
          }
          return "{\"title\":\"Good\",\"category\":\"camps\"}";
        }},
      };
      const original = Module._load;
      Module._load = function(name, ...rest) {
        return stubs[name] || original.call(this, name, ...rest);
      };
      let job;
      try {
        job = require("./collect").collectOpportunitiesJob(
            {name: "ANTHROPIC_API_KEY", value: () => "key"});
      } finally {
        Module._load = original;
      }
      await job.run({});
      await job.run({});
      assert.deepEqual(stored, [["refused", "skipped"], ["good", "pending"]]);
      assert.deepEqual(errors, ["", ""]);
      assert.equal(calls, 2); // The second day drafts nothing again.
    });

test("odd character codes in a feed do not lose the whole feed", () => {
  const items = parseFeed(
      "<item><title>Bad &#99999999;</title><link>https://a.org/1</link></item>" +
      "<item><title>Women&#x2019;s</title><link>https://a.org/2</link></item>");
  assert.deepEqual(items.map((i) => i.title), ["Bad", "Women\u2019s"]);
});

test("a deadline that is not a real date is left empty", () => {
  const deadline = (value) =>
    parseDraft(JSON.stringify({title: "A", deadline: value})).deadline;
  assert.equal(deadline("2026-02-30"), "");
  assert.equal(deadline("2028-02-29"), "2028-02-29");
});
