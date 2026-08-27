import {onSchedule} from "firebase-functions/v2/scheduler";
import {Timestamp} from "firebase-admin/firestore";
import {computePoints, computeDurationMinutes} from "./pointsConfig";
import {db} from "./firebase";
import {
  Activity,
  ActivityResult,
  GameOutcome,
  Notification,
  NotificationType,
  User,
} from "./types";

/**
 * Returns whether the activity has at least one joined player.
 *
 * @param {Activity} activity Activity to inspect.
 * @return {boolean} True when at least one player joined the activity.
 */
function hasJoinedParticipants(activity: Activity): boolean {
  return (activity.playerIds ?? []).length > 0;
}

/**
 * Returns whether the confirmed attendee list includes a player.
 *
 * @param {Activity} activity Activity to inspect.
 * @return {boolean} True when at least one non-organizer is confirmed.
 */
function hasConfirmedPlayer(activity: Activity): boolean {
  const confirmedParticipants = activity.confirmedParticipantIds;

  if (!confirmedParticipants) {
    return hasJoinedParticipants(activity);
  }

  return confirmedParticipants.some((id) => id !== activity.organizerId);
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

      if (!hasJoinedParticipants(activity)) {
        batch.update(doc.ref, {finishedStatus: "IS_PROCESSED"});
        continue;
      }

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
        const finishedStatus = hasConfirmedPlayer(activity) ?
          "HAS_BEEN_CONFIRMED" :
          "IS_PROCESSED";

        batch.update(item.ref, {finishedStatus});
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
      if (!hasConfirmedPlayer(activity)) {
        await doc.ref.update({finishedStatus: "IS_PROCESSED"});
        continue;
      }

      const allParticipants = Array.from(new Set(
        activity.confirmedParticipantIds ?? [
          ...activity.playerIds,
          activity.organizerId,
        ]
      ));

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

          const gameOutcome = activity.gameOutcome ??
            ((activity.winners ? activity.winners.length : 0) === 0 ?
              GameOutcome.draw : GameOutcome.winner);

          let result: ActivityResult | null = null;
          if (gameOutcome === GameOutcome.draw) {
            result = ActivityResult.draw;
          } else if (gameOutcome === GameOutcome.winner) {
            result = activity.winners.includes(uid) ?
              ActivityResult.win : ActivityResult.lost;
          }

          if (sportIndex !== -1) {
            const currentStat = updatedStatistics[sportIndex];

            const newTrend = [...(currentStat.trend ?? [])];
            if (result !== null) {
              newTrend.push(result);
            }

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
              trend: result === null ? [] : [result],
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
