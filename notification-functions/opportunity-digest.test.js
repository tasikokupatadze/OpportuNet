'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { FILTER_SUBJECTS, SUBJECT_ALIASES, newListing, listingsFor, digestMessage } =
  require('./opportunity-digest');

// 2026-11-24 18:00 in Tbilisi (UTC+4).
const now = new Date('2026-11-24T14:00:00Z');
const at = (iso) => ({ toDate: () => new Date(iso) });
const listing = (id, subjects = [], extra = {}) =>
  ({ section: 'camps', id, title: id, subjects, createdBy: 'org', ...extra });

test('only open listings from the last 24 hours are new', () => {
  const isNew = (data) => newListing('camps', 'x', data, now) !== null;
  assert.ok(isNew({ createdAt: at('2026-11-24T14:00:00Z') }));
  assert.ok(isNew({ createdAt: at('2026-11-23T14:00:01Z') }));
  // Exactly 24 hours ago belonged to yesterday's push.
  assert.ok(!isNew({ createdAt: at('2026-11-23T14:00:00Z') }));
  assert.ok(!isNew({ createdAt: at('2026-11-24T14:00:01Z') }));
  assert.ok(!isNew({}));
  const created = at('2026-11-24T10:00:00Z');
  assert.ok(isNew({ createdAt: created, deadline: '2026-11-24' }));
  assert.ok(!isNew({ createdAt: created, deadline: '2026-11-23' }));
});

test('matches interests the way the Home filter does', () => {
  const ids = (uid, interests) => listingsFor([
    listing('maths', ['maths']), listing('geo', ['geography']), listing('any'),
  ], uid, interests).map(({ id }) => id);
  assert.deepStrictEqual(ids('u', ['maths']), ['maths', 'any']);
  assert.deepStrictEqual(ids('u', ['other']), ['geo', 'any']);
  assert.deepStrictEqual(ids('u', []), ['maths', 'geo', 'any']);
  assert.deepStrictEqual(ids('u', undefined), ['maths', 'geo', 'any']);
  assert.deepStrictEqual(ids('org', []), []);
  const { subjects } = newListing('camps', 'x',
    { createdAt: at('2026-11-24T10:00:00Z'), subjects: ['Math, Astronomy'] }, now);
  assert.deepStrictEqual(subjects, ['maths', 'astrophysics']);
});

test('writes one text per count and language', () => {
  const three = [listing('A'), listing('B'), listing('C')];
  assert.deepStrictEqual(digestMessage(three, true, 'en').notification,
    { title: '3 new opportunities for you', body: 'A, B and 1 more' });
  assert.deepStrictEqual(digestMessage(three, false, 'ka').notification,
    { title: '3 ახალი შესაძლებლობა', body: 'A, B და კიდევ 1' });
  assert.deepStrictEqual(digestMessage(three, true, 'en').data,
    { type: 'opportunities', targetId: 'new' });
  const one = digestMessage([listing('BTU')], true, 'en');
  assert.deepStrictEqual(one.notification, { title: 'New opportunity', body: 'BTU' });
  assert.deepStrictEqual(one.data, { type: 'opportunity', section: 'camps', targetId: 'BTU' });
});

test('subjects are the same as in the app', () => {
  const dart = readFileSync(join(__dirname, '../lib/home_feed.dart'), 'utf8');
  const filter = dart.match(/kFilterSubjects = \[([^\]]*)\]/)[1];
  assert.deepStrictEqual([...filter.matchAll(/"([^"]+)"/g)].map((m) => m[1]), FILTER_SUBJECTS);
  const aliases = dart.match(/const aliases = \{([^}]*)\}/)[1];
  assert.deepStrictEqual(Object.fromEntries(
    [...aliases.matchAll(/"([^"]+)": "([^"]+)"/g)].map((m) => [m[1], m[2]])), SUBJECT_ALIASES);
});
