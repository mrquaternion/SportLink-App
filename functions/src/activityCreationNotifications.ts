import * as admin from "firebase-admin";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {db} from "./firebase";
import {
  User,
  Activity,
  Notification,
  NotificationType,
} from "./types";

/**
 * Sends a push notification to every participant of an activity interest.
 * Should only be triggered when an activity has been organized from
 * an activity interest.
 */
export const sendPushNotificationFromInterest = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const notificationSnapshot = event.data;
    if (!notificationSnapshot) return;

    const notification = notificationSnapshot.data() as Notification;
    const isActivityCreationFromInterest =
        notification.type === NotificationType.ACTIVITY_CREATION_FROM_INTEREST;
    if (!isActivityCreationFromInterest) return;

    let bodyName = "Someone";
    if (notification.activityId != null) {
      const activityReference = db
        .collection("activities")
        .doc(notification.activityId);
      const activitySnapshot = await activityReference.get();
      if (activitySnapshot.exists) {
        const activity = activitySnapshot.data() as Activity;
        const organizerReference = db
          .collection("users")
          .doc(activity.organizerId);
        const organizerSnapshot = await organizerReference.get();
        if (organizerSnapshot.exists) {
          const organizer = organizerSnapshot.data() as User;
          bodyName = organizer.firstName;
        }
      }
    }

    const receiverReference = db.collection("users").doc(notification.userId);
    const receiverSnapshot = await receiverReference.get();
    if (!receiverSnapshot.exists) return;

    const receiver = receiverSnapshot.data() as User;
    if (!receiver.fcmToken) {
      console.warn("Skipping push because the receiver has no FCM token", {
        notificationId: event.params.notificationId,
        userId: notification.userId,
      });
      return;
    }

    const title = "Your interest became an activity!";
    const body = `${bodyName} organized an activity you might want to join.`;

    try {
      await admin.messaging().send({
        token: receiver.fcmToken,
        notification: {title, body},
        data: {
          type: "ACTIVITY_CREATION_FROM_INTEREST",
          activityId: notification.activityId ?? "",
          notificationId: event.params.notificationId,
        },
        apns: {
          headers: {
            "apns-priority": "10",
            "apns-push-type": "alert",
          },
          payload: {
            aps: {
              alert: {title, body},
              sound: "default",
              threadId: `activity-${notification.activityId}`,
            },
          },
        },
      });
    } catch (error) {
      console.error("Unable to deliver push notification (activi. creation)", {
        notificationId: event.params.notificationId,
        userId: notification.userId,
        error,
      });
    }
  }
);
