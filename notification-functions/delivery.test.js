'use strict';
const test = require('node:test');
const assert = require('node:assert');
const Module = require('node:module');
const { FakeFirestore, DELETE } = require('./fake-firestore');

/** Loads index.js against a fake database and a fake FCM. */
function load(db, send) {
  const stubs = {
    'firebase-admin/app': { initializeApp() {} },
    'firebase-admin/firestore': {
      getFirestore: () => db,
      FieldPath: { documentId: () => '__name__' },
      FieldValue: { serverTimestamp: () => 'now', delete: () => DELETE },
      Timestamp: { fromMillis: (ms) => ({ toMillis: () => ms }) },
    },
    'firebase-admin/messaging': { getMessaging: () => ({ sendEachForMulticast: send }) },
    'firebase-functions/logger': { info() {}, warn() {}, error() {} },
  };
  const original = Module._load;
  Module._load = function(name, ...rest) {
    return stubs[name] || original.call(this, name, ...rest);
  };
  try {
    delete require.cache[require.resolve('./index')];
    return require('./index');
  } finally {
    Module._load = original;
  }
}

const post = { type: 'post', targetId: 'p1', actorId: 'author', actorName: 'Nino',
  title: 'New community post', body: 'Nino shared a new post.', eventDate: '' };
const device = (token, lang = 'en') => ({ token, platform: 'android', lang });

/** Fake FCM: counts deliveries per token; [failures] maps token -> error code. */
function fcm(failures = {}) {
  const received = {};
  const send = async ({ tokens }) => ({ responses: tokens.map((token) => {
    if (failures[token]) return { success: false, error: { code: failures[token] } };
    received[token] = (received[token] || 0) + 1;
    return { success: true };
  }) });
  return { send, received, failures };
}

/** Runs the trigger like Cloud Functions does with retry: true. */
async function deliver(db, send, attempts) {
  const { deliverNotificationPush } = load(db, send);
  let failed = 0;
  for (let i = 0; i < attempts; i++) {
    try {
      await deliverNotificationPush.run({ params: { notificationId: 'post_p1' },
        data: { data: () => post } });
    } catch {
      failed++;
    }
  }
  return failed;
}

test('one malformed device token does not resend the push to everyone', async () => {
  const db = new FakeFirestore({
    'users/a/notificationDevices/1': device('good-a'),
    'users/b/notificationDevices/2': device('malformed'),
    'users/c/notificationDevices/3': device('good-c', 'ka'),
  });
  const { send, received } = fcm({ malformed: 'messaging/invalid-argument' });
  const failed = await deliver(db, send, 5);
  assert.deepStrictEqual(received, { 'good-a': 1, 'good-c': 1 });
  assert.strictEqual(failed, 0);
  // FCM uses the same code for a bad payload, so the device is not deleted.
  assert.ok(db.data('users/b/notificationDevices/2'));
});

test('a temporary failure is retried only for the device that failed', async () => {
  const db = new FakeFirestore({
    'users/a/notificationDevices/1': device('good-a'),
    'users/b/notificationDevices/2': device('busy'),
    'users/c/notificationDevices/3': device('good-c', 'ka'),
  });
  const { send, received, failures } = fcm({ busy: 'messaging/server-unavailable' });
  assert.strictEqual(await deliver(db, send, 2), 2);
  delete failures.busy;
  assert.strictEqual(await deliver(db, send, 2), 0);
  assert.deepStrictEqual(received, { 'good-a': 1, 'good-c': 1, 'busy': 1 });
});

test('an uninstalled app is removed and the author is skipped', async () => {
  const db = new FakeFirestore({
    'users/author/notificationDevices/1': device('own'),
    'users/b/notificationDevices/2': device('gone'),
  });
  const { send, received } = fcm({ gone: 'messaging/registration-token-not-registered' });
  assert.strictEqual(await deliver(db, send, 1), 0);
  assert.deepStrictEqual(received, {});
  assert.strictEqual(db.data('users/b/notificationDevices/2'), undefined);
});

test('re-saving a bookmark mid-send does not stop other reminders', async () => {
  const saved = { key: 'camps/x', lang: 'en' };
  const db = new FakeFirestore({
    'camps/x': { title: 'Camp', deadline: '2026-12-01' },
    'users/a/savedOpportunities/camps_x': saved,
    'users/a/notificationDevices/1': device('phone-a'),
    'users/b/savedOpportunities/camps_x': saved,
    'users/b/notificationDevices/2': device('phone-b'),
  });
  const { send, received } = fcm();
  const { sendDeadlineReminders } = load(db, async (message) => {
    // User a unsaves and saves again while their push is being sent.
    if (message.tokens.includes('phone-a')) db.write('users/a/savedOpportunities/camps_x', saved);
    return send(message);
  });
  await sendDeadlineReminders.run({ scheduleTime: '2026-11-24T06:00:00Z' });
  assert.deepStrictEqual(received, { 'phone-a': 1, 'phone-b': 1 });
  assert.strictEqual(db.data('users/b/savedOpportunities/camps_x').lastReminderDays, 7);
});

test('a bookmark re-saved mid-send keeps the devices left to retry', async () => {
  const saved = { key: 'camps/x', lang: 'en' };
  const db = new FakeFirestore({
    'camps/x': { title: 'Camp', deadline: '2026-12-01' },
    'users/a/savedOpportunities/camps_x': saved,
    'users/a/notificationDevices/1': device('phone-a'),
  });
  const { send } = fcm({ 'phone-a': 'messaging/server-unavailable' });
  const { sendDeadlineReminders } = load(db, async (message) => {
    db.write('users/a/savedOpportunities/camps_x', saved);
    return send(message);
  });
  await assert.rejects(sendDeadlineReminders.run({ scheduleTime: '2026-11-24T06:00:00Z' }),
    /need a retry/);
  const retry = db.data('users/a/savedOpportunities/camps_x').reminderRetry;
  assert.strictEqual(retry.days, 7);
  assert.strictEqual(retry.tokens.length, 1);
});

test('a bookmark removed mid-send is not brought back', async () => {
  const db = new FakeFirestore({
    'camps/x': { title: 'Camp', deadline: '2026-12-01' },
    'users/a/savedOpportunities/camps_x': { key: 'camps/x', lang: 'en' },
    'users/a/notificationDevices/1': device('phone-a'),
  });
  const { send } = fcm();
  const { sendDeadlineReminders } = load(db, async (message) => {
    await db.doc('users/a/savedOpportunities/camps_x').delete();
    return send(message);
  });
  await sendDeadlineReminders.run({ scheduleTime: '2026-11-24T06:00:00Z' });
  assert.strictEqual(db.data('users/a/savedOpportunities/camps_x'), undefined);
});

test('people who blocked the author get no push about their post', async () => {
  const db = new FakeFirestore({
    'users/a/notificationDevices/1': device('phone-a'),
    'users/b/notificationDevices/2': device('phone-b'),
    'users/b/blockedUsers/author': { uid: 'author' },
    'users/c/blockedUsers/someone': { uid: 'someone' },
    'users/c/notificationDevices/3': device('phone-c'),
  });
  const { send, received } = fcm();
  assert.strictEqual(await deliver(db, send, 1), 0);
  assert.deepStrictEqual(received, { 'phone-a': 1, 'phone-c': 1 });
});

const digestRun = { scheduleTime: '2026-11-24T14:00:00Z' };
function digestDb(users) {
  const createdAt = { toDate: () => new Date('2026-11-24T08:00:00Z') };
  const docs = {
    'camps/m': { title: 'Maths camp', subjects: ['Maths'], createdAt },
    'olympiads/p': { title: 'Physics olympiad', subjects: ['Physics'], createdAt },
  };
  for (const [uid, { interests, lang }] of Object.entries(users)) {
    docs[`users/${uid}`] = { interests };
    docs[`users/${uid}/notificationDevices/1`] = device(uid, lang);
  }
  return new FakeFirestore(docs);
}

test('new opportunities: one push each, matched to interests, once a day', async () => {
  const db = digestDb({
    all: {}, maths: { interests: ['maths'], lang: 'ka' }, none: { interests: ['english'] },
  });
  const sent = [];
  const { sendNewOpportunities } = load(db, async ({ tokens, notification, data }) => {
    for (const token of tokens) sent.push([token, notification.title, data.type]);
    return { responses: tokens.map(() => ({ success: true })) };
  });
  await sendNewOpportunities.run(digestRun);
  await sendNewOpportunities.run(digestRun); // A repeated event must not push again.
  assert.deepStrictEqual(sent.sort(), [
    ['all', '2 new opportunities', 'opportunities'],
    ['maths', 'ახალი შესაძლებლობა', 'opportunity'],
  ]);
  // Next day: both listings are old.
  await sendNewOpportunities.run({ scheduleTime: '2026-11-25T14:00:00Z' });
  assert.strictEqual(sent.length, 2);
});

test('new opportunities: a failed device is tried once more, a dead one is removed', async () => {
  const db = digestDb({ ok: {}, flaky: {}, dead: {} });
  const received = [];
  let calls = 0;
  const { sendNewOpportunities } = load(db, async ({ tokens }) => {
    calls++;
    return { responses: tokens.map((token) => {
      if (token === 'dead') return { success: false, error: { code: 'messaging/registration-token-not-registered' } };
      if (token === 'flaky' && calls === 1) return { success: false, error: { code: 'messaging/server-unavailable' } };
      received.push(token);
      return { success: true };
    }) };
  });
  await sendNewOpportunities.run(digestRun);
  assert.deepStrictEqual(received, ['ok', 'flaky']);
  assert.strictEqual(db.data('users/dead/notificationDevices/1'), undefined);
});

test('one author alerts everyone at most five times a day', async () => {
  const db = new FakeFirestore();
  const { notifyNewPost, notifyNewCalendarEvent } = load(db, assert.fail);
  const create = (trigger, id, data) => trigger.run({ data: { id, data: () => data } });
  for (let i = 0; i < 8; i++) {
    await create(notifyNewPost, `p${i}`, { userId: 'spammer', username: 'S' });
    await create(notifyNewPost, `p${i}`, { userId: 'spammer', username: 'S' }); // A retry.
  }
  await create(notifyNewPost, 'other', { userId: 'nino', username: 'Nino' });
  await create(notifyNewCalendarEvent, 'e1', { createdBy: 'spammer', title: 'Exam' });
  const alerts = (await db.collection('notifications').get()).docs.map((doc) => doc.id);
  assert.deepStrictEqual(alerts, ['calendar_e1', 'post_other', 'post_p0', 'post_p1', 'post_p2',
    'post_p3', 'post_p4']);
});

test('sponsored: one listing a day, only to students who asked, counted for the sponsor', async () => {
  const db = new FakeFirestore({
    'camps/m': { title: 'Maths camp', subjects: ['Maths'], sponsoredUntil: '2027-02-28' },
    'camps/z': { title: 'Any camp', sponsoredUntil: '2027-02-28' },
    'camps/free': { title: 'Not paid' },
    'users/yes': { sponsoredAlerts: true, age: '17', interests: ['maths'] },
    'users/ka': { sponsoredAlerts: true, age: '16', interests: [] },
    'users/young': { sponsoredAlerts: true, age: '15', interests: ['maths'] },
    'users/off': { sponsoredAlerts: false, age: '17', interests: ['maths'] },
    'users/never': { age: '17', interests: ['maths'] },
    'opportunityStats/camps_m': { days: { '2027-02-01': { view: 3 } } },
  });
  for (const uid of ['yes', 'ka', 'young', 'off', 'never']) {
    db.write(`users/${uid}/notificationDevices/1`, device(uid, uid === 'ka' ? 'ka' : 'en'));
  }
  let sent = [];
  const { sendSponsoredAlert } = load(db, async ({ tokens, notification, data }) => {
    for (const token of tokens) sent.push([token, notification.body, data.targetId]);
    return { responses: tokens.map(() => ({ success: true })) };
  });
  const run = async (day) => {
    sent = [];
    await sendSponsoredAlert.run({ scheduleTime: `${day}T12:00:00Z` });
    return sent.sort();
  };
  assert.deepStrictEqual(await run('2027-02-01'),
    [['ka', 'Maths camp', 'm'], ['yes', 'Maths camp', 'm']]);
  assert.deepStrictEqual(await run('2027-02-01'), []); // A repeated event.
  assert.deepStrictEqual(db.data('opportunityStats/camps_m').days,
    { '2027-02-01': { view: 3, alert: 2 } });
  assert.deepStrictEqual((await run('2027-02-02')).map(([, , id]) => id), ['z', 'z']);
  assert.deepStrictEqual(await run('2027-02-03'), []);
  assert.deepStrictEqual((await run('2027-02-16')).map(([, , id]) => id), ['m', 'm']);
  assert.deepStrictEqual(await run('2027-03-10'), []); // The paid period is over.
});

test('sponsored: a retry after a crash does not push twice', async () => {
  const docs = { 'camps/m': { title: 'Camp', sponsoredUntil: '2027-02-28' } };
  for (let i = 0; i < 201; i++) {
    const uid = `u${String(i).padStart(3, '0')}`;
    docs[`users/${uid}`] = { sponsoredAlerts: true, age: '17' };
    docs[`users/${uid}/notificationDevices/1`] = device(uid);
  }
  const db = new FakeFirestore(docs);
  const { send, received } = fcm();
  const { sendSponsoredAlert } = load(db, send);
  const event = { scheduleTime: '2027-02-01T12:00:00Z' };
  const collection = db.collection.bind(db);
  // The second page of students cannot be read the first time.
  let pages = 0;
  db.collection = (path) => {
    if (path === 'users' && ++pages === 2) throw new Error('unavailable');
    return collection(path);
  };
  await assert.rejects(sendSponsoredAlert.run(event), /unavailable/);
  await sendSponsoredAlert.run(event);
  assert.strictEqual(Object.keys(received).length, 201);
  assert.ok(Object.values(received).every((count) => count === 1));
  assert.strictEqual(db.data('opportunityStats/camps_m').days['2027-02-01'].alert, 201);
});
