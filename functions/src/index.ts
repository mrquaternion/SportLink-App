import {onSchedule} from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";
import {Timestamp} from "firebase-admin/firestore";
import {computePoints, computeDurationMinutes} from "./pointsConfig";
import {onDocumentDeleted} from "firebase-functions/v2/firestore";

admin.initializeApp();
const db = admin.firestore();

type Activity = {
  organizerId: string;
  sport: string;
  date: {
    start: Timestamp;
    end: Timestamp;
  };
  playerIds: string[];
  winners: string[];
  finishedStatus: string;
};

type Notification = {
  activityId: string | null;
};

type User = {
  recentTeammates?: Record<string, number>;
  statistics: UserStatistics[];
  lastSportPlayed: string;
};

type UserStatistics = {
  sport: string;
  totalScore: number;
  totalGames: number;
  won: number;
  lost: number;
  trend: string[];
};

enum ActivityResult {
  win = "WIN",
  lost = "LOST",
  draw = "DRAW"
}


export const detectFinishedActivities = onSchedule(
  {
    schedule: "every 2 minutes",
    timeZone: "America/Toronto",
  },
  async () => {
    const now = Timestamp.now();

    const snapshot = await db
      .collection("activities")
      .where("date.end", "<=", now)
      .where("finishedStatus", "==", "ONGOING")
      .get();

    const batch = db.batch();

    for (const doc of snapshot.docs) {
      const activity = doc.data() as Activity;

      // update activities finished status
      batch.update(doc.ref, {finishedStatus: "PENDING_CONFIRMATION"});

      const notiRef = db.collection("notifications").doc();
      batch.set(notiRef, {
        userId: activity.organizerId,
        type: "ACTIVITY_FINISHED_CONFIRM_ORGANIZER",
        activityId: doc.id,
        status: "unread",
        createdAt: now,
      });
    }

    await batch.commit();
  }
);

export const removeActivityInvitations = onSchedule(
  {
    schedule: "every 2 minutes",
    timeZone: "America/Toronto",
  },
  async () => {
    const now = Timestamp.now();

    const snapshot = await db
      .collection("activities")
      .where("date.start", "<=", now)
      .get();

    const batch = db.batch();

    for (const doc of snapshot.docs) {
      // remove activities invitations
      const invitationsSnapshot = await db
        .collection("notifications")
        .where("activityId", "==", doc.id)
        .where("type", "==", "ACTIVITY_INVITATION")
        .get();

      invitationsSnapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });
    }

    await batch.commit();
  }
);


export const detectConfirmedNotificationsForOrganizer = onSchedule(
  {
    schedule: "every 2 minutes",
    timeZone: "America/Toronto",
  },
  async () => {
    const snapshot = await db
      .collection("notifications")
      .where("status", "==", "confirmed")
      .where("type", "==", "ACTIVITY_FINISHED_CONFIRM_ORGANIZER")
      .get();

    const batch = db.batch();

    const activitySnaps = await Promise.all(
      snapshot.docs.map(async (doc) => {
        const notification = doc.data() as Notification;
        if (!notification.activityId) return null;

        const ref = db.collection("activities").doc(notification.activityId);
        const snap = await ref.get();
        return snap.exists ? {ref, snap} : null;
      })
    );

    for (const item of activitySnaps) {
      if (!item) continue;

      const activity = item.snap.data() as Activity;
      if (activity.finishedStatus !== "IS_PROCESSED") {
        batch.update(item.ref, {finishedStatus: "HAS_BEEN_CONFIRMED"});
      }
    }

    await batch.commit();
  }
);

export const detectActivitiesThatHasBeenConfirmedForOrganizer = onSchedule(
  {
    schedule: "every 2 minutes",
    timeZone: "America/Toronto",
  },
  async () => {
    const snapshot = await db
      .collection("activities")
      .where("finishedStatus", "==", "HAS_BEEN_CONFIRMED")
      .get();

    for (const doc of snapshot.docs) {
      const activity = doc.data() as Activity;
      const allParticipants: string[] = [
        ...activity.playerIds,
        activity.organizerId,
      ];

      const activityDuration = computeDurationMinutes(
        activity.date.start,
        activity.date.end
      );
      const attributedPoints = computePoints(activityDuration);

      for (const uid of allParticipants) {
        const userRef = db
          .collection("users")
          .doc(uid);

        await db.runTransaction(async (tx) => {
          const userSnapshot = await tx.get(userRef);
          if (!userSnapshot.exists) return;

          const user = userSnapshot.data() as User;
          const teammateCounts: Record<string, number> = {
            ...(user.recentTeammates ?? {}),
          };
          const currentTeammates = allParticipants.filter((id) => id !== uid);
          for (const teammateId of currentTeammates) {
            teammateCounts[teammateId] = (teammateCounts[teammateId] ?? 0) + 1;
          }

          const sportIndex = user.statistics.findIndex(
            (stat) => stat.sport === activity.sport
          );

          const updatedStatistics = [...user.statistics];

          // check if user won or lost
          let result: ActivityResult;
          if ((activity.winners ? activity.winners.length : 0) === 0) {
            result = ActivityResult.draw;
          } else {
            if (activity.winners.includes(uid)) {
              result = ActivityResult.win;
            } else {
              result = ActivityResult.lost;
            }
          }

          if (sportIndex !== -1) {
            const currentStat = updatedStatistics[sportIndex];

            let newTrend = currentStat.trend;
            newTrend = [...currentStat.trend, result];

            if ((newTrend ? newTrend.length : 0) > 4) {
              newTrend.shift(); // remove oldest value
            }

            updatedStatistics[sportIndex] = {
              ...currentStat,
              totalScore: currentStat.totalScore + attributedPoints,
              totalGames: currentStat.totalGames + 1,
              won: currentStat.won + (result === ActivityResult.win ? 1 : 0),
              lost: currentStat.lost + (result === ActivityResult.lost ? 1 : 0),
              trend: newTrend,
            };
          } else {
            updatedStatistics.push({
              sport: activity.sport,
              totalScore: attributedPoints,
              totalGames: 1,
              won: result === ActivityResult.win ? 1 : 0,
              lost: result === ActivityResult.lost ? 1 : 0,
              trend: [result],
            });
          }

          tx.update(userRef, {
            statistics: updatedStatistics,
            lastSportPlayed: activity.sport,
            recentTeammates: teammateCounts,
          });
        });
      }

      await doc.ref.update({finishedStatus: "IS_PROCESSED"});
    }
  }
);

export const onActivityDelete = onDocumentDeleted(
  "activities/{activityId}",
  async (event) => {
    const {activityId} = event.params;

    const db = admin.firestore();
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
