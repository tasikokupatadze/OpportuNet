'use strict';
const { randomUUID } = require('node:crypto');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue, FieldPath, Timestamp } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated, onDocumentDeleted } = require('firebase-functions/v2/firestore');
const { defineString } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const { sourceNotification, stableNotificationId, messageFor,
  deviceCandidate, leaseState, groupByLang } = require('./notification-logic');
const { SECTIONS, tbilisiDay, reminderDaysFor, titleOf, reminderMessage, deliverToTokens } =
  require('./reminder-logic');

initializeApp();
const db = getFirestore();
const APP_URL = defineString('APP_URL', { default: '',
  description: 'HTTPS URL of the hosted Flutter web app. Optional; enables web click routing.' });
const region = 'europe-west1';

// One account must not be able to ring every phone over and over. Its later
// posts that day still appear in the community, just without an alert.
const MAX_POST_ALERTS_PER_DAY = 5;

async function createNotification(type, snapshot) {
  if (!snapshot) return;
  const notification = sourceNotification(type, snapshot.id, snapshot.data());
  if (!notification) {
    logger.warn('Skipped notification: source has no valid author or type.', { type });
    return;
  }
  const ref = db.collection('notifications').doc(stableNotificationId(type, snapshot.id));
  const authorRef = db.collection('_notificationDelivery').doc(`author_${notification.actorId}`);
  const day = tbilisiDay(new Date());
  await db.runTransaction(async (transaction) => {
    // Retried source events must not create duplicates.
    if ((await transaction.get(ref)).exists) return;
    if (type === 'post') {
      const author = (await transaction.get(authorRef)).data();
      const today = author?.day === day ? author.posts : 0;
      if (today >= MAX_POST_ALERTS_PER_DAY) return;
      transaction.set(authorRef, { day, posts: today + 1 });
    }
    transaction.set(ref, { ...notification, createdAt: FieldValue.serverTimestamp() });
  });
}

exports.notifyNewPost = onDocumentCreated({
  document: 'posts/{postId}', region, retry: true,
}, (event) => createNotification('post', event.data));

// Deleting a Firestore document leaves its subcollections in place.
exports.deletePostComments = onDocumentDeleted({
  document: 'posts/{postId}', region, retry: true, timeoutSeconds: 540,
}, async (event) => {
  const post = event.data.ref;
  let cursor;
  for (;;) {
    const page = await db.runTransaction(async (transaction) => {
      const parent = await transaction.get(post);
      let query = post.collection('comments').orderBy(FieldPath.documentId()).limit(200);
      if (cursor) query = query.startAfter(cursor);
      const comments = await transaction.get(query);
      for (const comment of comments.docs) {
        // A delayed delete event must preserve comments on a recreated post.
        if (!parent.exists || comment.createTime < parent.createTime) {
          transaction.delete(comment.ref);
        }
      }
      return comments;
    });
    if (page.size < 200) return;
    cursor = page.docs[page.size - 1];
  }
});

exports.notifyNewCalendarEvent = onDocumentCreated({
  document: 'calendarEvents/{eventId}', region, retry: true,
}, (event) => createNotification('calendar', event.data));

async function removeInvalidDevice(ref, expectedToken) {
  // A concurrent token refresh must not be removed by an older send result.
  await db.runTransaction(async (transaction) => {
    const current = await transaction.get(ref);
    if (current.exists && current.get('token') === expectedToken) transaction.delete(ref);
  });
}

exports.deliverNotificationPush = onDocumentCreated({
  document: 'notifications/{notificationId}', region,
  retry: true, timeoutSeconds: 540, memory: '256MiB', maxInstances: 4,
}, async (event) => {
  if (!event.data) return;
  const id = event.params.notificationId;
  const notification = event.data.data();
  // Validates the payload and APP_URL before taking the delivery lease.
  messageFor(id, notification, APP_URL.value());
  const stateRef = db.collection('_notificationDelivery').doc(id);
  const owner = randomUUID();
  const now = Date.now();
  const state = await db.runTransaction(async (transaction) => {
    const current = await transaction.get(stateRef);
    const data = current.data() || {};
    const status = leaseState(data, now);
    if (status === 'done') return null;
    if (status === 'busy') throw new Error('Delivery is already running; retry later.');
    transaction.set(stateRef, {
      owner,
      leaseUntil: Timestamp.fromMillis(now + 10 * 60 * 1000),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    return {
      cursor: typeof data.cursor === 'string' ? data.cursor : null,
      pending: Array.isArray(data.retryTokens) ? data.retryTokens : null,
    };
  });
  if (!state) return;

  try {
    // People who blocked the author must not get their name in an alert.
    const blockers = new Set();
    if (notification.type === 'post') {
      const blocks = await db.collectionGroup('blockedUsers')
        .where('uid', '==', notification.actorId).get();
      for (const block of blocks.docs) blockers.add(block.ref.parent.parent.id);
    }
    let cursor = state.cursor;
    let pending = state.pending;
    let complete = false;
    while (Date.now() - now < 8 * 60 * 1000) {
      let query = db.collectionGroup('notificationDevices')
        .orderBy(FieldPath.documentId()).limit(500);
      if (cursor) query = query.startAfter(db.doc(cursor));
      const page = await query.get();
      if (page.empty) {
        complete = true;
        break;
      }
      const unique = new Map();
      for (const doc of page.docs) {
        const candidate = deviceCandidate(doc.ref.path, doc.data(), notification.actorId);
        if (candidate && !blockers.has(candidate.uid)) {
          const entry = unique.get(candidate.token);
          if (entry) entry.refs.push(doc.ref);
          else unique.set(candidate.token, { ...candidate, refs: [doc.ref] });
        }
      }
      // One send per language: Georgian devices get the Georgian texts.
      const failed = [];
      for (const [lang, candidates] of groupByLang([...unique.values()])) {
        const byToken = new Map(candidates.map((device) => [device.token, device]));
        const { retry, undeliverable } = await deliverToTokens([...byToken.keys()], pending,
          (tokens) => getMessaging().sendEachForMulticast({
            ...messageFor(id, notification, APP_URL.value(), lang), tokens,
          }),
          (token) => Promise.all(byToken.get(token).refs
            .map((ref) => removeInvalidDevice(ref, token))));
        failed.push(...retry);
        if (undeliverable) {
          logger.error('Some pushes were refused and will not be retried.',
            { id, lang, count: undeliverable });
        }
      }
      if (failed.length) {
        // Remember who is left, so the retry skips devices that already got it.
        await stateRef.set({ retryTokens: failed, updatedAt: FieldValue.serverTimestamp() },
          { merge: true });
        // Never log FCM tokens or the full error payload.
        logger.warn('Some pushes failed; only those devices will be retried.',
          { count: failed.length });
        throw new Error('Some push sends failed; retry those devices.');
      }
      pending = null;
      cursor = page.docs[page.docs.length - 1].ref.path;
      await stateRef.set({ cursor, retryTokens: FieldValue.delete(),
        updatedAt: FieldValue.serverTimestamp() }, { merge: true });
      if (page.size < 500) {
        complete = true;
        break;
      }
    }
    if (!complete) throw new Error('Delivery paused at its time budget; continue from checkpoint.');
    await stateRef.set({ done: true, completedAt: FieldValue.serverTimestamp(),
      leaseUntil: Timestamp.fromMillis(0), owner: FieldValue.delete() }, { merge: true });
  } catch (error) {
    await db.runTransaction(async (transaction) => {
      const current = await transaction.get(stateRef);
      if (current.get('owner') === owner) {
        transaction.set(stateRef, { leaseUntil: Timestamp.fromMillis(0),
          owner: FieldValue.delete() }, { merge: true });
      }
    });
    throw error;
  }
});

// ---------------------------------------------------------------------------
// Deadline reminders for saved opportunities.
// Every day at 10:00 Tbilisi time, users get a push 7 days and 1 day before
// the deadline of each opportunity they saved in the app. Push-only: these are
// personal, while the notifications collection is readable by every user.
const { onSchedule } = require('firebase-functions/v2/scheduler');

async function sendReminder(uid, item, lang, pending) {
  const devices = await db.collection('users').doc(uid)
    .collection('notificationDevices').get();
  const byToken = new Map();
  for (const device of devices.docs) {
    const token = device.get('token');
    if (typeof token === 'string' && token.trim()) byToken.set(token, device.ref);
  }
  return deliverToTokens([...byToken.keys()], pending,
    tokens => getMessaging().sendEachForMulticast({
      ...reminderMessage(item.section, item.id, item.title, item.days, lang), tokens,
    }),
    token => removeInvalidDevice(byToken.get(token), token));
}

exports.sendDeadlineReminders = onSchedule({
  schedule: 'every day 10:00', timeZone: 'Asia/Tbilisi', region,
  timeoutSeconds: 540, memory: '256MiB', retryCount: 1,
}, async (event) => {
  const now = new Date(event.scheduleTime);
  // Opportunities whose deadline is exactly 7 or 1 days away, by "section/id".
  const due = new Map();
  for (const section of SECTIONS) {
    const snap = await db.collection(section).get();
    for (const doc of snap.docs) {
      const days = reminderDaysFor(doc.data(), now);
      if (days) {
        due.set(`${section}/${doc.id}`,
          { section, id: doc.id, days, title: titleOf(doc.data()) });
      }
    }
  }
  if (!due.size) return;

  // shortcut: reads every saved item once a day, fine for a few thousand
  // saves. Beyond that, add a collection-group index on `key` and query it.
  let reminders = 0;
  let pushes = 0;
  let incomplete = 0;
  let refused = 0;
  let cursor = null;
  for (;;) {
    let query = db.collectionGroup('savedOpportunities')
      .orderBy(FieldPath.documentId()).limit(500);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    for (const saved of page.docs) {
      const item = due.get(saved.get('key'));
      const userRef = saved.ref.parent.parent;
      if (!item || !userRef || userRef.parent.id !== 'users') continue;
      if (saved.get('lastReminderDays') === item.days) continue;
      const previous = saved.get('reminderRetry');
      const pending = previous?.days === item.days ? previous.tokens : null;
      const { delivered, retry, undeliverable } =
        await sendReminder(userRef.id, item, saved.get('lang'), pending);
      pushes += delivered;
      refused += undeliverable;
      // Recorded on the bookmark as it is now: a user who unsaved and saved it
      // again mid-send still keeps the devices left to retry.
      const record = retry.length
        ? { reminderRetry: { days: item.days, tokens: retry } }
        : { lastReminderDays: item.days, reminderRetry: FieldValue.delete() };
      const recorded = await db.runTransaction(async (transaction) => {
        const current = await transaction.get(saved.ref);
        // Unsaved meanwhile: nothing to record.
        if (!current.exists || current.get('key') !== saved.get('key')) return false;
        transaction.update(saved.ref, record);
        return true;
      });
      if (recorded && retry.length) incomplete++;
      else if (recorded) reminders++;
    }
    if (page.size < 500) break;
    cursor = page.docs[page.docs.length - 1];
  }
  logger.info('Deadline reminder delivery finished.', { due: due.size, reminders, pushes, incomplete });
  if (refused) logger.error('Some reminders were refused and will not be retried.', { count: refused });
  if (incomplete) throw new Error('Some deadline reminders need a retry.');
});

// ---------------------------------------------------------------------------
// New opportunities, once a day at 18:00 Tbilisi time: one push per student
// about the listings published since yesterday's, matched to the interests on
// their profile. Push-only, like the reminders, because it is personal.
const { newListing, listingsFor, digestMessage } = require('./opportunity-digest');

exports.sendNewOpportunities = onSchedule({
  schedule: 'every day 18:00', timeZone: 'Asia/Tbilisi', region,
  timeoutSeconds: 540, memory: '256MiB', retryCount: 1,
}, async (event) => {
  const now = new Date(event.scheduleTime);
  // shortcut: a listing is new for exactly one run, so a day whose run and
  // retry both fail is skipped; store the last run's time if that ever matters.
  const listings = [];
  for (const section of SECTIONS) {
    const snap = await db.collection(section).get();
    for (const doc of snap.docs) {
      const listing = newListing(section, doc.id, doc.data(), now);
      if (listing) listings.push(listing);
    }
  }
  if (!listings.length) return;

  // Where a run that crashed stopped, so its retry does not push twice.
  const stateRef = db.collection('_notificationDelivery').doc('newOpportunities');
  const run = now.toISOString();
  const state = (await stateRef.get()).data();
  if (state?.run === run && state.done) return;
  let cursor = state?.run === run ? state.cursor : null;
  let pushes = 0;
  let failed = 0;
  for (;;) {
    let query = db.collectionGroup('notificationDevices')
      .orderBy(FieldPath.documentId()).limit(500);
    if (cursor) query = query.startAfter(db.doc(cursor));
    const page = await query.get();
    const devices = page.docs.map((doc) => ({
      ref: doc.ref, ...deviceCandidate(doc.ref.path, doc.data(), null),
    })).filter((device) => device.token);
    const interests = new Map(await Promise.all(
      [...new Set(devices.map((device) => device.uid))].map(async (uid) =>
        [uid, (await db.collection('users').doc(uid).get()).get('interests')])));

    // Students who get the same text share one send.
    const groups = new Map();
    for (const device of devices) {
      const wanted = interests.get(device.uid);
      const matches = listingsFor(listings, device.uid, wanted);
      if (!matches.length) continue;
      const personal = Array.isArray(wanted) && wanted.length > 0;
      const message = digestMessage(matches, personal, device.lang);
      const key = JSON.stringify(message);
      if (!groups.has(key)) groups.set(key, { message, byToken: new Map() });
      groups.get(key).byToken.set(device.token, device.ref);
    }
    for (const { message, byToken } of groups.values()) {
      const send = (tokens) => getMessaging().sendEachForMulticast({ ...message, tokens });
      const removeInvalid = (token) => removeInvalidDevice(byToken.get(token), token);
      const tokens = [...byToken.keys()];
      const first = await deliverToTokens(tokens, null, send, removeInvalid);
      const second = await deliverToTokens(tokens, first.retry, send, removeInvalid);
      pushes += first.delivered + second.delivered;
      failed += second.retry.length + first.undeliverable + second.undeliverable;
    }
    if (page.size < 500) break;
    cursor = page.docs[page.docs.length - 1].ref.path;
    await stateRef.set({ run, cursor });
  }
  await stateRef.set({ run, done: true });
  logger.info('New opportunity delivery finished.', { listings: listings.length, pushes });
  if (failed) logger.error('Some new opportunity pushes were not delivered.', { count: failed });
});

// ---------------------------------------------------------------------------
// Sponsored alert, once a day at 16:00 Tbilisi time: at most one promoted
// listing, only to students aged 16 or over who turned these alerts on and
// whose age and interests it suits.
const { sponsoredListing, nextSponsored, wantsSponsored, sponsoredMessage } =
  require('./sponsored-alert');

exports.sendSponsoredAlert = onSchedule({
  schedule: 'every day 16:00', timeZone: 'Asia/Tbilisi', region,
  timeoutSeconds: 540, memory: '256MiB', retryCount: 1,
}, async (event) => {
  const now = new Date(event.scheduleTime);
  const today = tbilisiDay(now);
  const run = now.toISOString();
  const delivery = db.collection('_notificationDelivery');
  // Where a run that crashed stopped, so its retry does not push twice.
  const stateRef = delivery.doc('sponsoredAlert');
  const saved = (await stateRef.get()).data();
  const resumed = saved?.run === run ? saved : null;
  if (resumed?.done) return;

  const listings = [];
  for (const section of SECTIONS) {
    const snap = await db.collection(section).get();
    for (const doc of snap.docs) {
      const listing = sponsoredListing(section, doc.id, doc.data(), now);
      if (listing) listings.push(listing);
    }
  }
  const keyOf = ({ section, id }) => `${section}_${id}`;
  let listing;
  if (resumed) {
    listing = listings.find((item) => keyOf(item) === resumed.key);
  } else {
    const lastSent = new Map(await Promise.all(listings.map(async (item) =>
      [keyOf(item), (await delivery.doc(`sponsored_${keyOf(item)}`).get()).get('day')])));
    listing = nextSponsored(listings, lastSent, today);
  }
  if (!listing) return;
  const key = keyOf(listing);
  let cursor = resumed?.cursor ?? null;
  let pushes = resumed?.pushes ?? 0;
  await stateRef.set({ run, key, cursor, pushes });
  await delivery.doc(`sponsored_${key}`).set({ day: today });

  let failed = 0;
  for (;;) {
    let query = db.collection('users').where('sponsoredAlerts', '==', true)
      .orderBy(FieldPath.documentId()).limit(200);
    if (cursor) query = query.startAfter(db.doc(cursor));
    const page = await query.get();
    const students = page.docs.filter((doc) => wantsSponsored(listing, doc.id, doc.data()));
    const devices = (await Promise.all(students.map(async (doc) =>
      (await doc.ref.collection('notificationDevices').get()).docs))).flat()
      .map((doc) => ({ ref: doc.ref, ...deviceCandidate(doc.ref.path, doc.data(), null) }))
      .filter((device) => device.token);
    for (const [lang, group] of groupByLang(devices)) {
      const byToken = new Map(group.map((device) => [device.token, device.ref]));
      const send = (tokens) => getMessaging().sendEachForMulticast({
        ...sponsoredMessage(listing, lang), tokens,
      });
      const removeInvalid = (token) => removeInvalidDevice(byToken.get(token), token);
      const tokens = [...byToken.keys()];
      const first = await deliverToTokens(tokens, null, send, removeInvalid);
      const second = await deliverToTokens(tokens, first.retry, send, removeInvalid);
      pushes += first.delivered + second.delivered;
      failed += second.retry.length + first.undeliverable + second.undeliverable;
    }
    if (page.size < 200) break;
    cursor = page.docs[page.docs.length - 1].ref.path;
    await stateRef.set({ run, key, cursor, pushes });
  }
  // Shown to organizers next to the listing's views and saves.
  await db.collection('opportunityStats').doc(key).set({
    section: listing.section, opportunityId: listing.id,
    days: { [today]: { alert: pushes } },
  }, { merge: true });
  await stateRef.set({ run, key, done: true });
  logger.info('Sponsored alert finished.', { key, pushes });
  if (failed) logger.error('Some sponsored alerts were not delivered.', { count: failed });
});
