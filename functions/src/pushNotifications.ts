import * as admin from "firebase-admin";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {db} from "./firebase";
import {Notification, NotificationType, User} from "./types";

type PushContent = {
  title: string;
  body: string;
};

type NotificationWithPushState = Notification & {
  pushDelivered?: boolean;
};

/**
 * Maps notification types to push payload text.
 * @param {NotificationType} type - Notification type from Firestore.
 * @return {PushContent | null} Push content for known types.
 */
function getPushContent(type: NotificationType): PushContent | null {
  switch (type) {
  case NotificationType.ACTIVITY_PARTICIPANT_REMOVAL:
    return {
      title: "Removed from activity",
      body: "You were removed from an activity.",
    };
  case NotificationType.ACTIVITY_INVITATION:
    return {
      title: "New activity invitation",
      body: "You received an invitation to join an activity.",
    };
  case NotificationType.ACTIVITY_FINISHED_CONFIRM_ORGANIZER:
    return {
      title: "Confirm activity results",
      body: "Your activity ended. Confirm the result.",
    };
  default:
    return null;
  }
}

export const sendUnreadPushNotifications = onSchedule(
  {
    schedule: "every minute",
    timeZone: "America/Toronto",
  },
  async () => {
    const snapshot = await db
      .collection("notifications")
      .where("status", "==", "unread")
      .get();

    if (snapshot.size === 0) return;

    const notificationsByUser: Record<
      string,
      Array<{
        ref: FirebaseFirestore.DocumentReference;
        title: string;
        body: string;
      }>
    > = {};

    snapshot.docs.forEach((doc) => {
      const notif = doc.data() as NotificationWithPushState;
      if (notif.pushDelivered === true) return;

      const pushContent = getPushContent(notif.type);
      if (!pushContent) return;

      if (!notificationsByUser[notif.userId]) {
        notificationsByUser[notif.userId] = [];
      }
      notificationsByUser[notif.userId].push({
        ref: doc.ref,
        title: pushContent.title,
        body: pushContent.body,
      });
    });

    const userIds = Object.keys(notificationsByUser);
    await Promise.all(userIds.map(async (userId) => {
      const userDoc = await db
        .collection("users")
        .doc(userId)
        .get();

      const user = userDoc.data() as User;
      const deviceToken = user?.fcmToken;
      if (!deviceToken) return;

      const notifications = notificationsByUser[userId];

      await Promise.all(notifications.map(async ({ref, title, body}) => {
        await admin.messaging().send({
          token: deviceToken,
          notification: {title, body},
          apns: {
            payload: {
              aps: {
                alert: {title, body},
                sound: "default",
                badge: notifications.length,
              },
            },
          },
        });

        await ref.update({
          pushDelivered: true,
          pushDeliveredAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }));
    }));
  }
);
