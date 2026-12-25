'use strict';
const test = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, serverTimestamp, Timestamp } = require('firebase/firestore');
const { ref, uploadBytes, deleteObject } = require('firebase/storage');

const read = (name) => readFileSync(join(__dirname, '../..', name), 'utf8');
const own = 'https://firebasestorage.googleapis.com/v0/b/opportunet-bd7b8.firebasestorage.app/o/x?alt=media';
const foreign = [
  'https://tracker.example/pixel.png', 'http:tracker.example/p', 'https:\\\\tracker.example/p',
  '//tracker.example/p', '\nhttps://tracker.example/p',
  'https://firebasestorage.googleapis.com/v0/b/someone-else.appspot.com/o/x',
  'https://firebasestorage.googleapis.com.tracker.example/v0/b/opportunet-bd7b8.x',
];

let env;
test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-opportunet',
    firestore: { rules: read('firestore.rules') },
    storage: { rules: read('storage.rules') },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/nino'), { name: 'Nino', role: 'user' });
    await setDoc(doc(db, 'users/olga'), { name: 'Olga', role: 'organizer' });
    // Saved before these limits existed.
    await setDoc(doc(db, 'users/old'), { name: 'Old', role: 'user', profileImage: foreign[0] });
    await setDoc(doc(db, 'posts/old'),
      { userId: 'old', username: 'Old', text: 'Hi', imageUrl: foreign[0] });
  });
});
test.after(() => env.cleanup());

const as = (uid) => env.authenticatedContext(uid, { email_verified: true });
let id = 0;
const post = (fields = {}) => setDoc(doc(as('nino').firestore(), `posts/n${id++}`),
  { userId: 'nino', username: 'Nino', text: 'Hi', profileImage: '', imageUrl: '',
    timestamp: serverTimestamp(), ...fields });
const comment = (fields = {}) => setDoc(doc(as('nino').firestore(), `posts/old/comments/n${id++}`),
  { userId: 'nino', name: 'Nino', surname: '', text: 'Hi', profileImage: '',
    timestamp: serverTimestamp(), ...fields });

test('posts and comments cannot be dated in the future or be huge', async () => {
  for (const write of [post, comment]) {
    await assertSucceeds(write());
    await assertFails(write({ timestamp: Timestamp.fromDate(new Date('2090-01-01')) }));
    await assertFails(write({ text: 'x'.repeat(10001) }));
    await assertFails(write({ text: { not: 'text' } }));
  }
});

test('pictures may only come from this project', async () => {
  const profile = doc(as('nino').firestore(), 'users/nino');
  await assertSucceeds(updateDoc(profile, { profileImage: own }));
  await assertSucceeds(post({ profileImage: own }));
  await assertSucceeds(comment({ profileImage: own }));
  for (const url of foreign) {
    await assertFails(updateDoc(profile, { profileImage: url }));
    await assertFails(post({ profileImage: url }));
    await assertFails(post({ imageUrl: url }));
    await assertFails(comment({ profileImage: url }));
  }
});

test('values from before the limits do not block other edits', async () => {
  const db = as('old').firestore();
  await assertSucceeds(updateDoc(doc(db, 'users/old'), { aboutMe: 'New' }));
  await assertSucceeds(updateDoc(doc(db, 'posts/old'), { username: 'New name' }));
  await assertFails(updateDoc(doc(db, 'users/old'), { name: 'x'.repeat(201) }));
});

test('students can only replace their own picture; organizers add listing pictures', async () => {
  const image = new Uint8Array([1]);
  const put = (uid, path, contentType = 'image/jpeg') =>
    uploadBytes(ref(as(uid).storage(), path), image, { contentType });
  await assertSucceeds(put('nino', 'profile_images/nino.jpg'));
  await assertSucceeds(put('nino', 'profile_images/nino.jpg'));
  await assertFails(put('nino', 'profile_images/olga.jpg'));
  await assertFails(put('nino', 'profile_images/nino.jpg', 'text/html'));
  await assertFails(put('nino', 'activity_images/1.jpg'));
  await assertFails(put('nino', 'anything/else.jpg'));
  await assertSucceeds(put('olga', 'activity_images/1.jpg'));
  await assertFails(put('olga', 'activity_images/1.jpg')); // Not replaced once published.
  await assertFails(deleteObject(ref(as('nino').storage(), 'activity_images/1.jpg')));
  await assertFails(uploadBytes(ref(env.unauthenticatedContext().storage(),
    'profile_images/nino.jpg'), image, { contentType: 'image/jpeg' }));
});
