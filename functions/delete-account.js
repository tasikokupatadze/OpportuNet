// Deletes a student's account and everything that identifies them.
// Every step can run again, and the sign-in account goes last: if a run stops
// halfway, the student can still sign in and press the button again.
const {FieldValue} = require("firebase-admin/firestore");

const PAGE = 200;
const MAX_SIGN_IN_AGE_SECONDS = 5 * 60;

// Listings and events an organizer published stay up for other students;
// only the link to the person is removed.
const ORGANIZER_FIELDS = [
  ["olympiads", "createdBy"],
  ["volunteering", "createdBy"],
  ["exchange", "createdBy"],
  ["camps", "createdBy"],
  ["scholarships", "createdBy"],
  ["calendarEvents", "createdBy"],
  ["opportunitySources", "createdBy"],
  ["pendingOpportunities", "reviewedBy"],
];

/**
 * Whether the user proved who they are in the last few minutes, so a phone
 * left unlocked is not enough to delete an account.
 * @param {object} decoded The verified ID token.
 * @param {number} nowMillis The current time.
 * @return {boolean} True for a recent sign-in.
 */
function signedInRecently(decoded, nowMillis) {
  const age = nowMillis / 1000 - decoded.auth_time;
  return Number.isFinite(age) && age <= MAX_SIGN_IN_AGE_SECONDS;
}

/**
 * Runs [work] on every document of [query]. The work must make a document
 * stop matching the query (delete it or change the field).
 * @param {object} query A Firestore query.
 * @param {Function} work Called with each document snapshot.
 */
async function drain(query, work) {
  for (;;) {
    const page = await query.limit(PAGE).get();
    for (const doc of page.docs) await work(doc);
    if (page.size < PAGE) return;
  }
}

/**
 * Deletes one comment and lowers its post's counter, in one step so a retry
 * never lowers it twice.
 * @param {object} db Firestore.
 * @param {object} comment The comment snapshot.
 */
async function deleteComment(db, comment) {
  // null for a stray comment that is not under a post: one such document
  // must not block every later attempt.
  const post = comment.ref.parent.parent;
  await db.runTransaction(async (transaction) => {
    const [current, parent] = await Promise.all([
      transaction.get(comment.ref),
      post ? transaction.get(post) : null,
    ]);
    if (!current.exists) return;
    transaction.delete(comment.ref);
    if (parent && parent.exists) {
      transaction.update(post, {
        commentsCount: Math.max(0, (parent.get("commentsCount") || 0) - 1),
      });
    }
  });
}

/**
 * Takes the user out of a post's likedBy or savedBy list.
 * @param {object} db Firestore.
 * @param {object} ref The post.
 * @param {string} field likedBy or savedBy.
 * @param {string} uid The user.
 */
async function leavePost(db, ref, field, uid) {
  await db.runTransaction(async (transaction) => {
    const post = await transaction.get(ref);
    if (!post.exists) return;
    const before = post.get(field) || [];
    const after = before.filter((id) => id !== uid);
    if (after.length === before.length) return;
    const patch = {[field]: after};
    if (field === "likedBy") {
      patch.likes = Math.max(0, (post.get("likes") || 0) - 1);
    }
    transaction.update(ref, patch);
  });
}

/**
 * Ignores the error of updating a document that was deleted meanwhile.
 * @param {object} error The Firestore error.
 */
function ignoreDeleted(error) {
  // 5 is NOT_FOUND.
  if (error.code !== 5 && error.code !== "not-found") throw error;
}

/**
 * Deletes the account of [uid].
 * @param {object} services {db, auth, bucket}.
 * @param {string} uid The user to delete.
 */
async function deleteAccountData({db, auth, bucket}, uid) {
  const user = db.collection("users").doc(uid);
  const posts = db.collection("posts");

  // Before anything else: firestore.rules refuse new posts and comments from
  // a profile marked this way (or gone), so none appears behind the cleanup.
  await user.set({deletingAccount: true}, {merge: true});
  // First, so no push arrives while the rest is being deleted.
  await db.recursiveDelete(user.collection("notificationDevices"));

  await drain(posts.where("userId", "==", uid), async (post) => {
    // Removes the comments under it too.
    await db.recursiveDelete(post.ref);
  });
  await drain(db.collectionGroup("comments").where("userId", "==", uid),
      (comment) => deleteComment(db, comment));
  for (const field of ["likedBy", "savedBy"]) {
    await drain(posts.where(field, "array-contains", uid),
        (post) => leavePost(db, post.ref, field, uid));
  }

  // Post alerts carry the author's name, so they go. Calendar alerts stay
  // in other students' inboxes, without the link to the organizer.
  await drain(db.collection("notifications").where("actorId", "==", uid),
      async (notification) => {
        if (notification.get("type") === "calendar") {
          await notification.ref.update({actorId: FieldValue.delete()})
              .catch(ignoreDeleted);
          return;
        }
        await db.collection("_notificationDelivery").doc(notification.id)
            .delete();
        await notification.ref.delete();
      });
  await drain(db.collection("messages").where("userId", "==", uid),
      (message) => message.ref.delete());
  await drain(db.collection("opportunityEvents").where("uid", "==", uid),
      (event) => event.ref.delete());
  // Reports they made or that name them (lib/moderation.dart).
  for (const field of ["reporterId", "reportedUserId"]) {
    await drain(db.collection("reports").where(field, "==", uid),
        (report) => report.ref.delete());
  }
  // Other students' block lists; their own goes with the profile below.
  await drain(db.collectionGroup("blockedUsers").where("uid", "==", uid),
      (block) => block.ref.delete());
  for (const [collection, field] of ORGANIZER_FIELDS) {
    await drain(db.collection(collection).where(field, "==", uid),
        // The organizer may delete a listing while this runs.
        (doc) => doc.ref.update({[field]: FieldValue.delete()})
            .catch(ignoreDeleted));
  }

  await db.collection("aiUsage").doc(`user_${uid}`).delete();
  await db.collection("_notificationDelivery").doc(`author_${uid}`).delete();
  await bucket.file(`profile_images/${uid}.jpg`)
      .delete({ignoreNotFound: true});
  await db.recursiveDelete(user);

  try {
    await auth.deleteUser(uid);
  } catch (error) {
    // An earlier attempt already removed it.
    if (error.code !== "auth/user-not-found") throw error;
  }
}

module.exports = {MAX_SIGN_IN_AGE_SECONDS, signedInRecently, deleteAccountData};
