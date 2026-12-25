'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { deliverToTokens, tbilisiDay, daysBetween, reminderDaysFor, titleOf, reminderMessage } =
  require('./reminder-logic');

// 2026-11-24 10:00 in Tbilisi (UTC+4).
const now = new Date('2026-11-24T06:00:00Z');

test('uses the Tbilisi calendar day, not UTC', () => {
  // 21:30 UTC on the 24th is already the 25th in Tbilisi.
  assert.strictEqual(tbilisiDay(new Date('2026-11-24T21:30:00Z')), '2026-11-25');
  assert.strictEqual(daysBetween('2026-11-24', '2026-12-01'), 7);
});

test('reminds exactly 7 and 1 days before', () => {
  // The app stores a picked date as local midnight: 20:00 UTC the day before.
  const at = (day) => ({ deadline: { toDate: () => new Date(`${day}T20:00:00Z`) } });
  assert.strictEqual(reminderDaysFor(at('2026-11-30'), now), 7); // Dec 1 in Tbilisi
  assert.strictEqual(reminderDaysFor(at('2026-11-24'), now), 1); // Nov 25
  assert.strictEqual(reminderDaysFor(at('2026-11-25'), now), null); // 2 days
  assert.strictEqual(reminderDaysFor({ deadline: '2026-12-01' }, now), 7);
  assert.strictEqual(reminderDaysFor({ registrationDeadline: '2026-11-25' }, now), 1);
  assert.strictEqual(reminderDaysFor({}, now), null);
  assert.strictEqual(reminderDaysFor({ deadline: 'next week' }, now), null);
});

test('builds a reminder the app can open', () => {
  assert.strictEqual(titleOf({ title: '  BTU   Camp ' }), 'BTU Camp');
  const msg = reminderMessage('exchange', 'abc', 'BTU Camp', 1, 'ka');
  assert.deepStrictEqual(msg.data, { type: 'opportunity', section: 'exchange', targetId: 'abc' });
  assert.strictEqual(msg.notification.body, 'იხურება ხვალ. არ დააგვიანოთ!');
  assert.strictEqual(reminderMessage('olympiads', 'x', '', 7, 'en').notification.body,
    'Closes in 7 days.');
});

test('scheduled retry sends only failed reminder devices', async () => {
  const tokens = ['ok', 'temporary', 'invalid'];
  const removed = [];
  const first = await deliverToTokens(tokens, null, async () => ({ responses: [
    { success: true },
    { success: false, error: { code: 'messaging/server-unavailable' } },
    { success: false, error: { code: 'messaging/registration-token-not-registered' } },
  ] }), async token => removed.push(token));
  assert.strictEqual(first.delivered, 1);
  assert.deepStrictEqual(removed, ['invalid']);
  const second = await deliverToTokens(tokens, first.retry, async group => {
    assert.deepStrictEqual(group, ['temporary']);
    return { responses: [{ success: true }] };
  }, assert.fail);
  assert.deepStrictEqual(second, { delivered: 1, retry: [], undeliverable: 0 });
});

test('a failed multicast remains eligible for retry', async () => {
  const tokens = ['one', 'two'];
  const first = await deliverToTokens(tokens, null, async () => { throw Error('offline'); }, assert.fail);
  assert.strictEqual(first.delivered, 0);
  const second = await deliverToTokens(tokens, first.retry, async group => {
    assert.deepStrictEqual(group, tokens);
    return { responses: group.map(() => ({ success: true })) };
  }, assert.fail);
  assert.deepStrictEqual(second, { delivered: 2, retry: [], undeliverable: 0 });
});

test('a send that cannot succeed is counted, not retried or hidden', async () => {
  const result = await deliverToTokens(['bad'], null, async () => ({ responses: [
    { success: false, error: { code: 'messaging/invalid-argument' } },
  ] }), assert.fail);
  assert.deepStrictEqual(result, { delivered: 0, retry: [], undeliverable: 1 });
});
