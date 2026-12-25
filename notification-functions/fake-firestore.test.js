'use strict';
// The fake must behave like Firestore, or delivery.test.js can pass on code
// that fails in production.
const test = require('node:test');
const assert = require('node:assert/strict');
const { FakeFirestore, DELETE } = require('./fake-firestore');

test('a stored document does not share nested values with the caller', async () => {
  const db = new FakeFirestore();
  const payload = { meta: { n: 1 }, tags: ['a'] };
  await db.doc('items/a').set(payload);
  payload.meta.n = 2;
  payload.tags.push('b');
  assert.deepEqual((await db.doc('items/a').get()).data(), { meta: { n: 1 }, tags: ['a'] });
});

test('editing what a read returned does not change the database', async () => {
  const db = new FakeFirestore({ 'items/a': { tags: ['a'], meta: { n: 1 } } });
  const snap = await db.doc('items/a').get();
  snap.data().tags.push('x');
  snap.get('meta').n = 5;
  assert.deepEqual((await db.doc('items/a').get()).data(), { tags: ['a'], meta: { n: 1 } });
});

test('limit and startAfter return new queries instead of changing the old one', async () => {
  const db = new FakeFirestore({ 'items/a': {}, 'items/b': {}, 'items/c': {} });
  const base = db.collection('items');
  const one = base.limit(1);
  const three = base.limit(3);
  const later = base.startAfter(db.doc('items/a'));
  assert.equal((await one.get()).size, 1);
  assert.equal((await three.get()).size, 3);
  assert.equal((await base.get()).size, 3);
  assert.deepEqual((await later.get()).docs.map((doc) => doc.id), ['b', 'c']);
});

test('set with merge keeps the other fields of a nested map', async () => {
  const db = new FakeFirestore({ 'users/u': { settings: { email: true, sms: false } } });
  await db.doc('users/u').set({ settings: { sms: true } }, { merge: true });
  assert.deepEqual(db.data('users/u'), { settings: { email: true, sms: true } });
});

test('update with a dotted path changes only that nested field', async () => {
  const db = new FakeFirestore({ 'users/u': { settings: { email: true, sms: false } } });
  await db.doc('users/u').update({ 'settings.email': false });
  assert.deepEqual(db.data('users/u'), { settings: { email: false, sms: false } });
  await db.doc('users/u').update({ 'settings.sms': DELETE });
  assert.deepEqual(db.data('users/u'), { settings: { email: false } });
  // A top-level key still replaces the whole map, as in Firestore.
  await db.doc('users/u').update({ settings: { push: true } });
  assert.deepEqual(db.data('users/u'), { settings: { push: true } });
});

test('a failed transaction leaves no writes behind', async () => {
  const db = new FakeFirestore({ 'items/b': { n: 1 } });
  await assert.rejects(db.runTransaction(async (tx) => {
    tx.set(db.doc('items/a'), { n: 1 });
    tx.update(db.doc('items/b'), { n: 2 });
    tx.delete(db.doc('items/b'));
    throw new Error('boom');
  }), /boom/);
  assert.equal(db.data('items/a'), undefined);
  assert.deepEqual(db.data('items/b'), { n: 1 });
});

test('field names cannot reach Object.prototype', async () => {
  const db = new FakeFirestore({ 'users/u': { settings: {} } });
  await assert.rejects(db.doc('users/u').set(JSON.parse('{"__proto__": {"polluted": 1}}'),
    { merge: true }), /Unsafe/);
  await assert.rejects(db.doc('users/u').update({ 'settings.__proto__.polluted': 1 }), /Unsafe/);
  assert.strictEqual({}.polluted, undefined);
});
