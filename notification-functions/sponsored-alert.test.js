'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { MIN_AGE, sponsoredListing, nextSponsored, ageFits, wantsSponsored, sponsoredMessage } =
  require('./sponsored-alert');

// 2027-01-31 16:00 in Tbilisi (UTC+4).
const now = new Date('2027-01-31T12:00:00Z');

test('a listing is promoted through its last paid day, unless it has closed', () => {
  const active = (data) => sponsoredListing('camps', 'x', data, now) !== null;
  assert.ok(active({ sponsoredUntil: '2027-01-31' }));
  // Midnight in Tbilisi at the start of the 31st, as the console saves it.
  assert.ok(active({ sponsoredUntil: { toDate: () => new Date('2027-01-30T20:00:00Z') } }));
  assert.ok(!active({ sponsoredUntil: '2027-01-30' }));
  assert.ok(!active({}));
  assert.ok(!active({ sponsoredUntil: '2027-02-20', deadline: '2027-01-30' }));
});

test('the listing that waited longest is next, and none repeats within 15 days', () => {
  const listings = ['a', 'b', 'c'].map((id) => ({ section: 'camps', id }));
  const next = (last) => nextSponsored(listings, new Map(Object.entries(last)), '2027-01-31')?.id;
  assert.strictEqual(next({}), 'a');
  assert.strictEqual(next({ camps_a: '2027-01-30' }), 'b');
  assert.strictEqual(next({ camps_a: '2027-01-16', camps_b: '2027-01-10', camps_c: '2027-01-30' }), 'b');
  assert.strictEqual(next({ camps_a: '2027-01-17', camps_b: '2027-01-17', camps_c: '2027-01-17' }), undefined);
});

test('age texts', () => {
  assert.ok(ageFits('14-18', 16));
  assert.ok(!ageFits('14-18', 19));
  assert.ok(!ageFits('Ages 18 to 25', 17));
  assert.ok(ageFits('16+', 16));
  assert.ok(!ageFits('18+', 17));
  for (const text of ['', '9-12 grades', 'Any student', 'IX-XII კლასი']) assert.ok(ageFits(text, 17), text);
});

test('only students who asked, are old enough and match', () => {
  const listing = { section: 'camps', id: 'x', subjects: ['maths'], ages: '14-18', createdBy: 'org' };
  const nino = { sponsoredAlerts: true, age: '17', interests: ['maths'] };
  const wants = (change, uid = 'nino') => wantsSponsored(listing, uid, { ...nino, ...change });
  assert.ok(wants({}));
  assert.ok(wants({ age: 16, interests: [] }));
  assert.ok(!wants({ sponsoredAlerts: undefined }));
  assert.ok(!wants({ sponsoredAlerts: 'yes' }));
  for (const age of ['15', '', undefined, '16 years', '19']) assert.ok(!wants({ age }), String(age));
  assert.ok(!wants({ interests: ['english'] }));
  assert.ok(!wantsSponsored(listing, 'x', undefined));
});

test('the push says it is sponsored in both languages', () => {
  const listing = { section: 'camps', id: 'x', title: 'Maths camp' };
  assert.deepStrictEqual(sponsoredMessage(listing, 'en').notification,
    { title: 'Sponsored opportunity', body: 'Maths camp' });
  assert.strictEqual(sponsoredMessage(listing, 'ka').notification.title, 'სპონსორირებული შესაძლებლობა');
  assert.deepStrictEqual(sponsoredMessage(listing, 'en').data,
    { type: 'opportunity', section: 'camps', targetId: 'x' });
});

test('the minimum age is the same as in the app', () => {
  const dart = readFileSync(join(__dirname, '../lib/sponsored.dart'), 'utf8');
  assert.strictEqual(Number(dart.match(/kSponsoredAlertsMinAge = (\d+)/)[1]), MIN_AGE);
});
