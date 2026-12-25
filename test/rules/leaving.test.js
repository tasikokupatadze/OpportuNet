'use strict';
// While deleteAccount runs, and after it, the account cannot add posts or
// comments that the cleanup has already passed.
const test = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, serverTimestamp } = require('firebase/firestore');

let env;
test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-opportunet-leaving',
    firestore: { rules: readFileSync(join(__dirname, '../../firestore.rules'), 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/nino'), { name: 'Nino', role: 'user' });
    await setDoc(doc(db, 'users/luka'), { name: 'Luka', role: 'user', deletingAccount: true });
    await setDoc(doc(db, 'posts/p1'), { userId: 'nino', text: 'Hi' });
  });
});
test.after(() => env.cleanup());

const post = (uid) => ({ userId: uid, text: 'Hello', likes: 0, likedBy: [], savedBy: [],
  commentsCount: 0, timestamp: serverTimestamp() });

test('an active profile can post and comment', async () => {
  const db = env.authenticatedContext('nino').firestore();
  await assertSucceeds(setDoc(doc(db, 'posts/n2'), post('nino')));
  await assertSucceeds(setDoc(doc(db, 'posts/p1/comments/n'), { userId: 'nino', text: 'x', timestamp: serverTimestamp() }));
});

test('a profile being deleted cannot post or comment', async () => {
  const db = env.authenticatedContext('luka').firestore();
  await assertFails(setDoc(doc(db, 'posts/l2'), post('luka')));
  await assertFails(setDoc(doc(db, 'posts/p1/comments/l'), { userId: 'luka', text: 'x', timestamp: serverTimestamp() }));
});

test('a deleted profile cannot post or comment with a token that still works', async () => {
  const db = env.authenticatedContext('gone').firestore();
  await assertFails(setDoc(doc(db, 'posts/g2'), post('gone')));
  await assertFails(setDoc(doc(db, 'posts/p1/comments/g'), { userId: 'gone', text: 'x', timestamp: serverTimestamp() }));
});

test('the app cannot clear or set the deletion mark itself', async () => {
  await assertFails(updateDoc(doc(env.authenticatedContext('luka').firestore(), 'users/luka'),
    { deletingAccount: false }));
  await assertFails(updateDoc(doc(env.authenticatedContext('nino').firestore(), 'users/nino'),
    { deletingAccount: true }));
});
