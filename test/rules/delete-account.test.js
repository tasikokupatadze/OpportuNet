'use strict';
// Runs the real deletion code against the Firestore emulator.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createRequire } = require('node:module');
const backend = createRequire(require.resolve('../../functions/package.json'));
const { initializeApp } = backend('firebase-admin/app');
const { getFirestore } = backend('firebase-admin/firestore');
const { deleteAccountData } = backend('./delete-account');

initializeApp({ projectId: 'demo-opportunet' });
const db = getFirestore();

const seed = {
  'users/del': { name: 'Nino', age: '15', role: 'organizer' },
  'users/del/savedOpportunities/camps_x': { key: 'camps/x' },
  'users/del/notificationDevices/d': { token: 't' },
  'users/del/notificationReads/n': { readAt: 1 },
  'users/other': { name: 'Luka', role: 'user' },
  'users/other/savedOpportunities/camps_x': { key: 'camps/x' },
  'posts/mine': { userId: 'del', username: 'Nino', commentsCount: 1 },
  'posts/mine/comments/reply': { userId: 'other', text: 'Hi' },
  'posts/theirs': { userId: 'other', likedBy: ['other', 'del'], likes: 2,
    savedBy: ['del'], commentsCount: 3 },
  'posts/theirs/comments/a': { userId: 'del', name: 'Nino' },
  'posts/theirs/comments/b': { userId: 'del', name: 'Nino' },
  'posts/theirs/comments/c': { userId: 'other', name: 'Luka' },
  'notifications/post_mine': { actorId: 'del', actorName: 'Nino' },
  '_notificationDelivery/post_mine': { done: true },
  'notifications/post_theirs': { actorId: 'other' },
  'messages/m1': { userId: 'del', text: 'private question' },
  'messages/m2': { userId: 'other', text: 'keep' },
  'opportunityEvents/e1': { uid: 'del' },
  'opportunityEvents/e2': { uid: 'other' },
  'aiUsage/user_del': { count: 3 },
  'camps/made': { title: 'Camp', createdBy: 'del' },
  'pendingOpportunities/r': { title: 'Draft', reviewedBy: 'del' },
};
const read = async (path) => (await db.doc(path).get()).data();

function services(log, failAuth = false) {
  return {
    db,
    auth: { deleteUser: async (uid) => {
      if (failAuth) throw Object.assign(new Error('offline'), { code: 'auth/internal-error' });
      log.push(`auth ${uid}`);
    } },
    bucket: { file: (name) => ({ delete: async () => { log.push(`file ${name}`); } }) },
  };
}

test('deletes everything about one student and nothing about others', async () => {
  for (const [path, data] of Object.entries(seed)) await db.doc(path).set(data);
  // More than one page of messages.
  const batch = db.batch();
  for (let i = 0; i < 250; i++) batch.set(db.doc(`messages/bulk${i}`), { userId: 'del' });
  await batch.commit();

  // The first run fails at the last step; the second must finish cleanly.
  await assert.rejects(deleteAccountData(services([], true), 'del'));
  const log = [];
  await deleteAccountData(services(log), 'del');
  assert.deepEqual(log, ['file profile_images/del.jpg', 'auth del']);

  for (const path of Object.keys(seed)) {
    const gone = /^users\/del|^posts\/mine|comments\/[ab]$|post_mine$|messages\/m1|Events\/e1|user_del/;
    assert.equal(await read(path) === undefined, gone.test(path), path);
  }
  assert.equal((await db.collection('messages').where('userId', '==', 'del').get()).size, 0);
  assert.deepEqual(await read('posts/theirs'),
    { userId: 'other', likedBy: ['other'], likes: 1, savedBy: [], commentsCount: 1 });
  assert.deepEqual(await read('camps/made'), { title: 'Camp' });
  assert.deepEqual(await read('pendingOpportunities/r'), { title: 'Draft' });

  // Nothing anywhere still holds the id.
  for (const collection of await db.listCollections()) {
    for (const doc of (await collection.get()).docs) {
      assert.ok(!JSON.stringify([doc.id, doc.data()]).includes('"del"'), doc.ref.path);
    }
  }
});
