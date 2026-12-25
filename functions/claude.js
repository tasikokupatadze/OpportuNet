const MODEL = "claude-sonnet-5-5";

/**
 * Turns OpenAI-style chat messages (what the app sends) into a Claude
 * request: system messages become the system prompt, consecutive turns of
 * the same role are merged, and the conversation starts with a user turn.
 * @param {Array<{role: string, content: string}>} messages Chat messages.
 * @return {{system: string, messages: Array<object>}} Claude request parts.
 */
function toClaudeRequest(messages) {
  const system = [];
  const turns = [];
  for (const m of messages) {
    if (m.role === "system") {
      system.push(m.content);
      continue;
    }
    if (turns.length === 0 && m.role !== "user") continue;
    const last = turns[turns.length - 1];
    if (last && last.role === m.role) {
      last.content += `\n\n${m.content}`;
    } else {
      turns.push({role: m.role, content: m.content});
    }
  }
  return {system: system.join("\n\n"), messages: turns};
}

/**
 * Sends chat messages to Claude and returns the reply text.
 * @param {string} key The Anthropic API key.
 * @param {Array<{role: string, content: string}>} messages Chat messages.
 * @return {Promise<string>} The reply text.
 */
async function askClaude(key, messages) {
  // Loaded here, not at the top: the SDK is slow to load, and Firebase's
  // deploy step (10s limit) and cold starts don't need it.
  const Anthropic = require("@anthropic-ai/sdk");
  const client = new Anthropic({apiKey: key, timeout: 90000, maxRetries: 1});
  const request = toClaudeRequest(messages);
  const response = await client.beta.messages.create({
    model: MODEL,
    max_tokens: 16000,
    ...(request.system ? {system: request.system} : {}),
    messages: request.messages,
    output_config: {effort: "low"},
    // If Sonnet declines, the API retries on a fallback model in the same call.
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
  });
  if (response.stop_reason === "refusal") {
    const category = response.stop_details && response.stop_details.category;
    const error =
        new Error(`Claude declined the request (${category || "refusal"})`);
    error.refused = true;
    throw error;
  }
  const text = response.content
      .filter((block) => block.type === "text")
      .map((block) => block.text)
      .join("")
      .trim();
  // The app shows an empty reply as "Thinking..." forever.
  if (!text) throw new Error(`Empty reply (${response.stop_reason})`);
  return text;
}

module.exports = {MODEL, toClaudeRequest, askClaude};
