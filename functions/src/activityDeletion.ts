import {onDocumentDeleted} from "firebase-functions/v2/firestore";
import {db} from "./firebase";

export const onActivityDelete = onDocumentDeleted(
  "activities/{activityId}",
  async (event) => {
    const {activityId} = event.params;

    const messagesRef = db
      .collection("activities")
      .doc(activityId)
      .collection("messages");

    await deleteCollection(messagesRef, 10);

    console.log(`Deleted subcollections for activity ${activityId}`);
  }
);

/**
 * Deletes every subcollection of activities, in this case messages.
 * @param {CollectionReference} collectionRef - The reference's collection
 * @param {number} batchSize - Size of the activities batch
 */
async function deleteCollection(
  collectionRef: FirebaseFirestore.CollectionReference,
  batchSize: number
) {
  const query = collectionRef.limit(batchSize);

  // eslint-disable-next-line no-constant-condition
  while (true) {
    const snapshot = await query.get();

    if (snapshot.size === 0) break;

    const batch = collectionRef.firestore.batch();
    snapshot.docs.forEach((doc) => batch.delete(doc.ref));

    await batch.commit();
  }
}
