const {FieldValue} = require("firebase-admin/firestore");

/**
 * Deletes everything a user stored or shared. Safe to run again after a
 * partial failure: each query only finds what is still left.
 * @param {object} db Firestore (Admin SDK).
 * @param {object} bucket The default Storage bucket.
 * @param {string} uid The user to erase.
 */
async function deleteUserData(db, bucket, uid) {
  const find = async (query) => (await query.get()).docs;
  // shortcut: loads all of one user's documents at once, fine for thousands;
  // page the queries if someone ever has more.
  const deleteAll = async (query) =>
    Promise.all((await find(query)).map((doc) => doc.ref.delete()));

  const posts = db.collection("posts");
  // deletePostComments (notification-functions) clears each post's comments.
  await deleteAll(posts.where("userId", "==", uid));

  const comments = await find(
      db.collectionGroup("comments").where("userId", "==", uid));
  for (const comment of comments) {
    await db.runTransaction(async (transaction) => {
      // null for a stray comment that is not under a post.
      const postRef = comment.ref.parent.parent;
      const post = postRef && await transaction.get(postRef);
      const current = await transaction.get(comment.ref);
      if (!current.exists) return;
      transaction.delete(comment.ref);
      if (post && post.exists) {
        transaction.update(post.ref, {commentsCount: FieldValue.increment(-1)});
      }
    });
  }

  const liked = await find(posts.where("likedBy", "array-contains", uid));
  await Promise.all(liked.map((doc) => doc.ref.update({
    likedBy: FieldValue.arrayRemove(uid),
    likes: FieldValue.increment(-1),
  })));
  const saved = await find(posts.where("savedBy", "array-contains", uid));
  await Promise.all(saved.map((doc) => doc.ref.update({
    savedBy: FieldValue.arrayRemove(uid),
  })));

  await deleteAll(db.collection("messages").where("userId", "==", uid));
  await deleteAll(db.collection("opportunityEvents").where("uid", "==", uid));
  await deleteAll(db.collection("reports").where("reporterId", "==", uid));
  await deleteAll(db.collection("reports").where("reportedUserId", "==", uid));
  // Post alerts carry the author's name; calendar alerts do not.
  await deleteAll(db.collection("notifications")
      .where("actorId", "==", uid).where("type", "==", "post"));

  await bucket.file(`profile_images/${uid}.jpg`).delete({ignoreNotFound: true});
  // The profile and its subcollections: devices, reads, saved, blocked.
  await db.recursiveDelete(db.collection("users").doc(uid));
}

module.exports = {deleteUserData};
