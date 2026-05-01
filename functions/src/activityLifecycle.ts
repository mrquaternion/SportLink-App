import {onSchedule} from "firebase-functions/v2/scheduler";
import {Timestamp} from "firebase-admin/firestore";
import {computePoints, computeDurationMinutes} from "./pointsConfig";
import {db} from "./firebase";
import {
  Activity,
  ActivityResult,
  Notification,
  NotificationType,
  User,
} from "./types";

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

      batch.update(doc.ref, {finishedStatus: "PENDING_CONFIRMATION"});

      const notiRef = db.collection("notifications").doc();
      batch.set(notiRef, {
        userId: activity.organizerId,
        type: NotificationType.ACTIVITY_FINISHED_CONFIRM_ORGANIZER,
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
      const invitationsSnapshot = await db
        .collection("notifications")
        .where("activityId", "==", doc.id)
        .where("type", "==", NotificationType.ACTIVITY_INVITATION)
        .get();

      invitationsSnapshot.docs.forEach((invitationDoc) => {
        batch.delete(invitationDoc.ref);
      });
    }

    await batch.commit();
  }
);

export const removeActivityParticipantRemovalNotifications = onSchedule(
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
      const invitationsSnapshot = await db
        .collection("notifications")
        .where("activityId", "==", doc.id)
        .where("type", "==", NotificationType.ACTIVITY_PARTICIPANT_REMOVAL)
        .get();

      invitationsSnapshot.docs.forEach((invitationDoc) => {
        batch.delete(invitationDoc.ref);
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
      .where(
        "type",
        "==",
        NotificationType.ACTIVITY_FINISHED_CONFIRM_ORGANIZER
      )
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
        const userRef = db.collection("users").doc(uid);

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
              newTrend.shift();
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
