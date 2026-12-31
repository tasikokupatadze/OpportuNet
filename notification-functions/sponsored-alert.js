'use strict';
const { tbilisiDay, daysBetween, deadlineOf, titleOf, toDate } = require('./reminder-logic');
const { subjectsOf, listingsFor } = require('./opportunity-digest');

// Alerts about listings an organizer pays to promote (sponsoredUntil, set by
// the team in the Firebase console). Pure helpers; index.js does the I/O.

// The same listing is sent again after this long, so a 30-day campaign gets
// two alerts.
const REPEAT_DAYS = 15;

// Alerts use age and interests for advertising, so they need consent, which a
// child can give from this age in Georgia. Also in lib/sponsored.dart.
const MIN_AGE = 16;

/** The listing as the alert needs it, or null when it is not promoted today. */
function sponsoredListing(section, id, data, now) {
  const today = tbilisiDay(now);
  const until = toDate(data.sponsoredUntil);
  if (!until || daysBetween(today, tbilisiDay(until)) < 0) return null;
  const deadline = deadlineOf(data);
  if (deadline && daysBetween(today, tbilisiDay(deadline)) < 0) return null;
  return { section, id, title: titleOf(data), subjects: subjectsOf(data),
    createdBy: data.createdBy, ages: String(data.ageRequirements ?? data.age ?? '') };
}

/**
 * The one listing to send today: the one that has waited longest. One a day,
 * so that no student gets more, however many campaigns are running.
 * [lastSent] maps "section_id" to the day it was last sent.
 */
function nextSponsored(listings, lastSent, today) {
  const last = ({ section, id }) => lastSent.get(`${section}_${id}`) || '';
  return listings
    .filter((item) => !last(item) || daysBetween(last(item), today) >= REPEAT_DAYS)
    .sort((a, b) => last(a).localeCompare(last(b)) ||
      `${a.section}_${a.id}`.localeCompare(`${b.section}_${b.id}`))[0] || null;
}

/** "14-18" and "16+" are read; school grades and other texts suit every age. */
function ageFits(ages, age) {
  if (/grade|კლას/i.test(ages)) return true;
  const range = ages.match(/(?:^|\bages?|\bbetween)[\s:]*(\d{1,2})\s*(?:-|–|—|to|and)\s*(\d{1,2})(?!\d)/i);
  if (range) return age >= Number(range[1]) && age <= Number(range[2]);
  const from = ages.match(/\b(\d{1,2})\s*\+/);
  return !from || age >= Number(from[1]);
}

/** Whether this student asked for sponsored alerts and [listing] suits them. */
function wantsSponsored(listing, uid, profile) {
  if (profile?.sponsoredAlerts !== true) return false;
  const text = String(profile.age ?? '').trim();
  const age = /^\d{1,2}$/.test(text) ? Number(text) : 0;
  return age >= MIN_AGE && ageFits(listing.ages, age) &&
    listingsFor([listing], uid, profile.interests).length > 0;
}

function sponsoredMessage({ section, id, title }, lang) {
  const ka = lang === 'ka';
  const tag = `sponsored_${section}_${id}`;
  return {
    notification: {
      title: ka ? 'სპონსორირებული შესაძლებლობა' : 'Sponsored opportunity',
      body: title || (ka ? 'შეეხეთ დეტალების სანახავად.' : 'Tap to see the details.'),
    },
    // Opened by openAppNotification in notifications_screen.dart.
    data: { type: 'opportunity', section, targetId: id },
    android: { priority: 'normal', notification: { tag, sound: 'default' } },
    apns: { payload: { aps: { sound: 'default' } } },
    webpush: { notification: { tag, renotify: false } },
  };
}

module.exports = { REPEAT_DAYS, MIN_AGE, sponsoredListing, nextSponsored, ageFits,
  wantsSponsored, sponsoredMessage };
