'use strict';
const test = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteDoc, deleteField, Timestamp } = require('firebase/firestore');

const sections = ['olympiads', 'volunteering', 'exchange', 'camps', 'scholarships'];
const until = (day) => Timestamp.fromDate(new Date(day));

let env;
test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-opportunet',
    firestore: { rules: readFileSync(join(__dirname, '../..', 'firestore.rules'), 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/nino'), { name: 'Nino', role: 'user' });
    await setDoc(doc(db, 'users/olga'), { name: 'Olga', role: 'organizer' });
    for (const section of sections) {
      await setDoc(doc(db, section, 'paid'), { title: 'Paid', sponsoredUntil: until('2027-02-01') });
      await setDoc(doc(db, section, 'plain'), { title: 'Plain' });
    }
  });
});
test.after(() => env.cleanup());

const as = (uid) => env.authenticatedContext(uid, { email_verified: true }).firestore();

test('organizers manage listings but cannot sponsor them', async () => {
  const db = as('olga');
  for (const section of sections) {
    await assertSucceeds(setDoc(doc(db, section, 'new'), { title: 'New' }));
    await assertFails(setDoc(doc(db, section, 'free-ride'),
      { title: 'New', sponsoredUntil: until('2027-02-01') }));
    await assertFails(updateDoc(doc(db, section, 'plain'), { sponsoredUntil: until('2027-02-01') }));
    await assertFails(updateDoc(doc(db, section, 'paid'), { sponsoredUntil: until('2028-02-01') }));
    await assertFails(updateDoc(doc(db, section, 'paid'), { sponsoredUntil: deleteField() }));
    // Other edits to a sponsored listing still work.
    await assertSucceeds(updateDoc(doc(db, section, 'paid'), { title: 'Fixed typo' }));
    await assertSucceeds(deleteDoc(doc(db, section, 'new')));
  }
});

test('students still cannot write listings', async () => {
  const db = as('nino');
  await assertFails(setDoc(doc(db, 'camps/mine'), { title: 'Mine' }));
  await assertFails(updateDoc(doc(db, 'camps/plain'), { title: 'Mine' }));
  await assertFails(deleteDoc(doc(db, 'camps/plain')));
});

test('students choose their own sponsored alerts', async () => {
  const db = as('nino');
  await assertSucceeds(updateDoc(doc(db, 'users/nino'), { sponsoredAlerts: true }));
  await assertSucceeds(updateDoc(doc(db, 'users/nino'), { sponsoredAlerts: false }));
  await assertFails(updateDoc(doc(db, 'users/olga'), { sponsoredAlerts: true }));
});
