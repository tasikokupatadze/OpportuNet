// Daily caps on paid AI requests. Resets at midnight in Tbilisi.
const USER_DAILY_LIMIT = 40;
const TOTAL_DAILY_LIMIT = 1000;

/**
 * Counts one AI request against the user's and the whole app's daily cap.
 * Each user has one aiUsage doc, overwritten when a new day starts. No
 * Firestore rule matches aiUsage, so the app cannot read or reset it.
 * @param {object} db Firestore.
 * @param {string} uid The signed-in user.
 * @param {string} day YYYY-MM-DD in Tbilisi.
 * @return {Promise<boolean>} False when a cap is already used up.
 */
async function takeAiTurn(db, uid, day) {
  const userRef = db.collection("aiUsage").doc(`user_${uid}`);
  const totalRef = db.collection("aiUsage").doc("total");
  return db.runTransaction(async (transaction) => {
    const [user, total] = await Promise.all(
        [transaction.get(userRef), transaction.get(totalRef)]);
    const usedToday = (snap) => snap.get("day") === day ? snap.get("count") : 0;
    const userCount = usedToday(user);
    const totalCount = usedToday(total);
    if (userCount >= USER_DAILY_LIMIT || totalCount >= TOTAL_DAILY_LIMIT) {
      return false;
    }
    transaction.set(userRef, {day, count: userCount + 1});
    transaction.set(totalRef, {day, count: totalCount + 1});
    return true;
  });
}

module.exports = {USER_DAILY_LIMIT, TOTAL_DAILY_LIMIT, takeAiTurn};
