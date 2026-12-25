// Daily caps on paid AI requests. Resets at midnight in Tbilisi.
const USER_DAILY_LIMIT = 40;
const TOTAL_DAILY_LIMIT = 1000;
// The app-wide count is split over several documents, each holding an equal
// share of the cap, so parallel requests from different students rarely
// write the same document (Firestore takes about one write per second each).
const TOTAL_SHARDS = 10;
const SHARD_LIMIT = TOTAL_DAILY_LIMIT / TOTAL_SHARDS;

/**
 * Today's count stored in [snap], or 0 when it is from an earlier day.
 * @param {object} snap A document snapshot.
 * @param {string} day YYYY-MM-DD in Tbilisi.
 * @return {number} The count.
 */
function usedToday(snap, day) {
  return snap.get("day") === day ? snap.get("count") : 0;
}

/**
 * Counts one AI request against the user's and the whole app's daily cap.
 * Each user has one aiUsage doc, overwritten when a new day starts. No
 * Firestore rule matches aiUsage, so the app cannot read or reset it.
 * @param {object} db Firestore.
 * @param {string} uid The signed-in user.
 * @param {string} day YYYY-MM-DD in Tbilisi.
 * @param {Function} random Picks the first shard to try; replaced in tests.
 * @return {Promise<boolean>} False when a cap is already used up.
 */
async function takeAiTurn(db, uid, day, random = Math.random) {
  const usage = db.collection("aiUsage");
  const userRef = usage.doc(`user_${uid}`);
  const first = Math.floor(random() * TOTAL_SHARDS);
  return db.runTransaction(async (transaction) => {
    const userCount = usedToday(await transaction.get(userRef), day);
    if (userCount >= USER_DAILY_LIMIT) return false;
    // Usually one read: other shards are read only when this one is full.
    for (let i = 0; i < TOTAL_SHARDS; i++) {
      const shardRef = usage.doc(`total_${(first + i) % TOTAL_SHARDS}`);
      const shardCount = usedToday(await transaction.get(shardRef), day);
      if (shardCount < SHARD_LIMIT) {
        transaction.set(userRef, {day, count: userCount + 1});
        transaction.set(shardRef, {day, count: shardCount + 1});
        return true;
      }
    }
    return false;
  });
}

module.exports = {
  USER_DAILY_LIMIT, TOTAL_DAILY_LIMIT, TOTAL_SHARDS, takeAiTurn,
};
