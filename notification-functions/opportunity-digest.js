'use strict';
const { tbilisiDay, daysBetween, deadlineOf, titleOf } = require('./reminder-logic');

// The daily "new opportunities" push. Pure helpers; index.js does the I/O.

const DAY_MS = 24 * 60 * 60 * 1000;

// Both copied from home_feed.dart (kFilterSubjects and _subjectsOf);
// opportunity-digest.test.js fails if they drift apart.
const FILTER_SUBJECTS = [
  'maths', 'physics', 'chemistry', 'biology', 'robotics', 'informatics',
  'programming', 'astrophysics', 'linguistics', 'english', 'economics', 'other',
];
const SUBJECT_ALIASES = {
  'math': 'maths',
  'mathematics': 'maths',
  'math olympiad': 'maths',
  'physics olympiad': 'physics',
  'chemistry olympiad': 'chemistry',
  'biology olympiad': 'biology',
  'computer science': 'informatics',
  'informatics olympiad': 'informatics',
  'robotics olympiad': 'robotics',
  'astronomy': 'astrophysics',
};

function subjectsOf(data) {
  const subjects = new Set();
  for (const field of ['subjects', 'subject', 'field']) {
    for (const entry of [data[field]].flat()) {
      if (typeof entry !== 'string') continue;
      for (const part of entry.split(',')) {
        const name = part.trim().toLowerCase();
        if (name) subjects.add(SUBJECT_ALIASES[name] ?? name);
      }
    }
  }
  return [...subjects];
}

/** The listing as the digest needs it, or null when it is not new or is closed. */
function newListing(section, id, data, now) {
  const created = data.createdAt?.toDate?.().getTime();
  if (!(created > now.getTime() - DAY_MS && created <= now.getTime())) return null;
  const deadline = deadlineOf(data);
  if (deadline && daysBetween(tbilisiDay(now), tbilisiDay(deadline)) < 0) return null;
  return { section, id, title: titleOf(data), subjects: subjectsOf(data),
    createdBy: data.createdBy };
}

/** Listings for one student. Ones with no subject suit everybody. */
function listingsFor(listings, uid, interests) {
  const wanted = Array.isArray(interests) ? interests : [];
  return listings.filter(({ subjects, createdBy }) => createdBy !== uid &&
    (!wanted.length || !subjects.length || subjects.some((subject) =>
      wanted.includes(subject) ||
      (wanted.includes('other') && !FILTER_SUBJECTS.includes(subject)))));
}

function digestMessage(listings, personal, lang) {
  const ka = lang === 'ka';
  const count = listings.length;
  const titles = listings.map(({ title }) => title).filter(Boolean).slice(0, 2);
  const more = count - titles.length;
  let title;
  if (count === 1) title = ka ? 'ახალი შესაძლებლობა' : 'New opportunity';
  else if (ka) title = `${count} ახალი შესაძლებლობა${personal ? ' თქვენთვის' : ''}`;
  else title = `${count} new opportunities${personal ? ' for you' : ''}`;
  let body = titles.join(', ');
  if (!body) body = ka ? 'ნახეთ, რა დაემატა დღეს.' : 'See what was added today.';
  else if (more) body += ka ? ` და კიდევ ${more}` : ` and ${more} more`;
  return {
    notification: { title, body },
    // Opened by openAppNotification in notifications_screen.dart.
    data: count === 1
      ? { type: 'opportunity', section: listings[0].section, targetId: listings[0].id }
      : { type: 'opportunities', targetId: 'new' },
    android: { priority: 'high', notification: { tag: 'new_opportunities', sound: 'default' } },
    apns: { payload: { aps: { sound: 'default' } } },
    webpush: { notification: { tag: 'new_opportunities', renotify: false } },
  };
}

module.exports = { FILTER_SUBJECTS, SUBJECT_ALIASES, subjectsOf, newListing,
  listingsFor, digestMessage };
