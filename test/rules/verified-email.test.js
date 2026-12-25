'use strict';
const test = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, serverTimestamp } = require('firebase/firestore');

let env;
test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-opportunet-verify',
    firestore: { rules: readFileSync(join(__dirname, '../../firestore.rules'), 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    // Signed up after verification became mandatory, never confirmed.
    await setDoc(doc(db, 'users/nino'), { role: 'user', requiresEmailVerification: true });
    // Signed up before that change.
    await setDoc(doc(db, 'users/dato'), { role: 'user' });
    await setDoc(doc(db, 'users/mari'), { role: 'user' });
    await setDoc(doc(db, 'posts/existing'), { userId: 'dato', text: 'Hi' });
  });
});
test.after(() => env.cleanup());

/** A student's view of the database, with or without a confirmed address. */
function as(uid, emailVerified) {
  return env.authenticatedContext(uid, { email_verified: emailVerified }).firestore();
}

const post = (userId) => ({ userId, username: 'A', text: 'Opportunity!', likes: 0,
  timestamp: serverTimestamp() });
const comment = (userId) => ({ userId, text: 'Nice', timestamp: serverTimestamp() });

test('an unconfirmed address cannot post, so it cannot alert everyone', async () => {
  const db = as('nino', false);
  await assertFails(setDoc(doc(db, 'posts/spam'), post('nino')));
  await assertFails(setDoc(doc(db, 'posts/existing/comments/spam'), comment('nino')));
});

test('confirming the address lets the same account post', async () => {
  const db = as('nino', true);
  await assertSucceeds(setDoc(doc(db, 'posts/fine'), post('nino')));
  await assertSucceeds(setDoc(doc(db, 'posts/existing/comments/fine'), comment('nino')));
});

test('accounts from before the change are not locked out', async () => {
  // Google accounts arrive with a confirmed address; older password
  // accounts were never asked to confirm one.
  for (const [uid, verified] of [['dato', false], ['mari', true]]) {
    const db = as(uid, verified);
    await assertSucceeds(setDoc(doc(db, `posts/by-${uid}`), post(uid)));
    await assertSucceeds(
      setDoc(doc(db, `posts/existing/comments/by-${uid}`), comment(uid)));
  }
});

test('an account with no profile cannot post', async () => {
  const db = as('ghost', false);
  await assertFails(setDoc(doc(db, 'posts/ghost'), post('ghost')));
});

test('reading, liking and saving still work without confirming', async () => {
  const db = as('nino', false);
  await assertSucceeds(getDoc(doc(db, 'posts/existing')));
  await assertSucceeds(getDoc(doc(db, 'users/dato')));
  await assertSucceeds(setDoc(doc(db, 'posts/existing'),
    { userId: 'dato', text: 'Hi', likedBy: ['nino'], likes: 1 }, { merge: true }));
  await assertSucceeds(setDoc(doc(db, 'posts/existing'),
    { savedBy: ['nino'] }, { merge: true }));
});
