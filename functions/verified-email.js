/**
 * Whether this account must confirm its email address before it can use
 * the app. Password accounts created after verification became mandatory
 * carry requiresEmailVerification on their profile; Google accounts and
 * profiles from before that change do not. The same test runs in the app's
 * AuthGate and in the verifiedWriter() rule in firestore.rules.
 * @param {object} db Firestore.
 * @param {object} decoded The verified ID token.
 * @return {Promise<boolean>} True when the account is not allowed in yet.
 */
async function needsEmailVerification(db, decoded) {
  if (decoded.email_verified === true) return false;
  const profile = await db.collection("users").doc(decoded.uid).get();
  // A missing profile is treated the same way the AuthGate treats it.
  return !profile.exists ||
    profile.get("requiresEmailVerification") === true;
}

module.exports = {needsEmailVerification};
