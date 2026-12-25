'use strict';
const test = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const { collection, collectionGroup, doc, getDoc, getDocs, setDoc } = require('firebase/firestore');

let env;
test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-opportunet',
    firestore: { rules: readFileSync(join(__dirname, '../../firestore.rules'), 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/nino'), { name: 'Nino', age: '15', role: 'user' });
    await setDoc(doc(db, 'posts/p1'), { userId: 'nino', username: 'Nino', text: 'Hi' });
    await setDoc(doc(db, 'posts/p1/comments/c1'), { userId: 'nino', text: 'Hi' });
    await setDoc(doc(db, 'camps/x'), { title: 'Camp' });
    await setDoc(doc(db, 'aiUsage/user_nino'), { day: '2026-12-23', count: 40 });
  });
});
test.after(() => env.cleanup());

test('one profile can be opened, but the list of students cannot', async () => {
  const db = env.authenticatedContext('luka').firestore();
  await assertSucceeds(getDoc(doc(db, 'users/nino')));
  await assertFails(getDocs(collection(db, 'users')));
});

test('posts and comments need an account; listings stay public', async () => {
  const guest = env.unauthenticatedContext().firestore();
  const student = env.authenticatedContext('luka').firestore();
  for (const path of ['posts', 'posts/p1/comments']) {
    await assertFails(getDocs(collection(guest, path)));
    await assertSucceeds(getDocs(collection(student, path)));
  }
  await assertFails(getDocs(collectionGroup(guest, 'comments')));
  await assertSucceeds(getDocs(collection(guest, 'camps')));
});

test('nobody can reset their AI limit from the app', async () => {
  const db = env.authenticatedContext('nino').firestore();
  await assertFails(getDoc(doc(db, 'aiUsage/user_nino')));
  await assertFails(setDoc(doc(db, 'aiUsage/user_nino'), { count: 0 }));
});
