const crypto = require("crypto");

// Feeds are outside input. These limits, and patterns that never scan past
// the next "<", keep a broken or hostile one from using up the whole run.
const MAX_ITEMS = 50;
const MAX_ITEM_CHARS = 100000;

/**
 * Text inside the first <tag>...</tag> of [xml], CDATA unwrapped.
 * @param {string} xml An item's XML.
 * @param {string} tag Tag name, e.g. "content:encoded".
 * @return {string} The raw inner text, or "".
 */
function tagText(xml, tag) {
  const name = tag.replace(":", "\\:");
  const match = new RegExp(`<${name}(?:\\s[^<>]*)?>([\\s\\S]*?)</${name}>`, "i")
      .exec(xml);
  if (!match) return "";
  return match[1].replace(/^\s*<!\[CDATA\[([\s\S]*?)\]\]>\s*$/, "$1").trim();
}

/**
 * The character for a numeric entity, or a space when it isn't a valid one.
 * @param {number} code A Unicode code point.
 * @return {string} The character.
 */
function fromEntity(code) {
  return code > 0 && code <= 0x10FFFF ? String.fromCodePoint(code) : " ";
}

const NAMED_ENTITIES = {
  nbsp: " ", amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'",
};

/**
 * The text of one HTML entity; unknown names stay as written.
 * @param {string} entity The whole entity, like "&amp;" or "&#60;".
 * @param {string} body What is between "&" and ";".
 * @return {string} The decoded text.
 */
function decodeEntity(entity, body) {
  if (/^#x/i.test(body)) return fromEntity(parseInt(body.slice(2), 16));
  if (body.startsWith("#")) return fromEntity(Number(body.slice(1)));
  return NAMED_ENTITIES[body.toLowerCase()] || entity;
}

/**
 * Plain text from HTML: tags removed, common entities decoded, spaces
 * collapsed.
 * @param {string} html Some HTML.
 * @return {string} Plain text.
 */
function htmlToText(html) {
  return String(html || "")
      .replace(/<(script|style)\b[^<>]*>[\s\S]*?<\/\1>/gi, " ")
      .replace(/<br\s*\/?>|<\/(p|div|li|h\d)>/gi, "\n")
      .replace(/<[^<>]+>/g, " ")
      // One pass, so "&amp;#60;" becomes the text "&#60;", not "<".
      .replace(/&(#\d+|#x[\da-f]+|[a-z]+);/gi, decodeEntity)
      .replace(/[ \t]+/g, " ")
      .replace(/\s*\n\s*/g, "\n")
      .trim();
}

/**
 * The <item> or <entry> elements of a feed, each cut to a sane length.
 * @param {string} xml The feed.
 * @return {Array<string>} Their XML.
 */
function itemBlocks(xml) {
  const open = /<(item|entry)(?:\s[^<>]*)?>/gi;
  const blocks = [];
  let start;
  while (blocks.length < MAX_ITEMS && (start = open.exec(xml))) {
    const close = new RegExp(`</${start[1]}>`, "gi");
    close.lastIndex = open.lastIndex;
    const end = close.exec(xml);
    if (!end) break;
    blocks.push(xml.slice(start.index, end.index).slice(0, MAX_ITEM_CHARS));
    open.lastIndex = close.lastIndex;
  }
  return blocks;
}

/**
 * Items of an RSS 2.0 or Atom feed (WordPress /feed URLs are RSS 2.0).
 * @param {string} xml The feed.
 * @return {Array<object>} {title, link, text, published (ms or null)}.
 */
function parseFeed(xml) {
  return itemBlocks(String(xml || "")).map((block) => {
    let link = htmlToText(tagText(block, "link"));
    if (!link) {
      const href = /<link\b[^<>]*\bhref="([^"]+)"/i.exec(block);
      link = href ? href[1] : "";
    }
    const body = tagText(block, "content:encoded") ||
      tagText(block, "content") || tagText(block, "description") ||
      tagText(block, "summary");
    const date = tagText(block, "pubDate") || tagText(block, "published") ||
      tagText(block, "updated");
    const published = Date.parse(date);
    return {
      title: htmlToText(tagText(block, "title")),
      link: link.trim(),
      text: htmlToText(body),
      published: isNaN(published) ? null : published,
    };
  }).filter((item) => /^https?:\/\//i.test(item.link));
}

/**
 * The URL used for dedupe: no hash, no utm_* parameters, no trailing slash.
 * @param {string} url A link.
 * @return {string} The normalized URL, or "" when it is not http(s).
 */
function normalizeUrl(url) {
  let parsed;
  try {
    parsed = new URL(String(url).trim());
  } catch (e) {
    return "";
  }
  if (!["http:", "https:"].includes(parsed.protocol)) return "";
  parsed.hash = "";
  for (const key of [...parsed.searchParams.keys()]) {
    if (key.toLowerCase().startsWith("utm_")) parsed.searchParams.delete(key);
  }
  return parsed.toString().replace(/\/$/, "");
}

/**
 * pendingOpportunities doc id for a source URL.
 * @param {string} url A normalized URL.
 * @return {string} A stable id.
 */
function pendingId(url) {
  return crypto.createHash("sha1").update(url).digest("hex");
}

module.exports = {tagText, htmlToText, parseFeed, normalizeUrl, pendingId};
