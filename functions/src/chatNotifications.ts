import * as admin from "firebase-admin";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {db} from "./firebase";

const MAX_NOTIFICATION_PREVIEW_LENGTH = 180;

type ChatMessage = {
  senderId?: string | {value?: string};
  content?: string;
  imageURL?: string;
};

type ChatActivity = {
  title?: string;
  organizerId?: string;
  playerIds?: string[];
};

type ChatUser = {
  firstName?: string;
  lastName?: string;
  fcmToken?: string;
};

/**
 * Sends a push to every activity member except the message sender.
 */
export const sendChatMessagePushNotification = onDocumentCreated(
  "activities/{activityId}/messages/{messageId}",
  async (event) => {
    const messageSnapshot = event.data;
    if (!messageSnapshot) return;

    const message = messageSnapshot.data() as ChatMessage;
    const senderId = getSenderId(message.senderId);
    if (!senderId) {
      console.warn("Skipping chat push because the sender ID is missing", {
        activityId: event.params.activityId,
        messageId: event.params.messageId,
      });
      return;
    }

    const activityId = event.params.activityId;
    const activitySnapshot = await db
      .collection("activities")
      .doc(activityId)
      .get();

    if (!activitySnapshot.exists) {
      console.warn("Skipping chat push because the activity does not exist", {
        activityId,
        messageId: event.params.messageId,
      });
      return;
    }

    const activity = activitySnapshot.data() as ChatActivity;
    const memberIds = new Set([
      ...(Array.isArray(activity.playerIds) ? activity.playerIds : []),
      ...(activity.organizerId ? [activity.organizerId] : []),
    ]);

    if (!memberIds.has(senderId)) {
      console.warn("Skipping chat push from a non-member sender", {
        activityId,
        messageId: event.params.messageId,
        senderId,
      });
      return;
    }

    memberIds.delete(senderId);
    if (memberIds.size === 0) return;

    const recipientIds = [...memberIds];
    const userReferences = [senderId, ...recipientIds].map((userId) =>
      db.collection("users").doc(userId)
    );
    const userSnapshots = await db.getAll(...userReferences);

    const sender = userSnapshots[0].data() as ChatUser | undefined;
    const senderName = getSenderName(sender);
    const recipientByToken = new Map<string, string>();
    userSnapshots.slice(1).forEach((snapshot, index) => {
      const token = (snapshot.data() as ChatUser | undefined)?.fcmToken?.trim();
      if (token && !recipientByToken.has(token)) {
        recipientByToken.set(token, recipientIds[index]);
      }
    });

    const targets = [...recipientByToken].map(([token, recipientId]) => ({
      token,
      recipientId,
    }));
    if (targets.length === 0) return;

    const title = activity.title?.trim() || "Activity chat";
    const body = `${senderName}: ${getMessagePreview(message)}`;

    const response = await admin.messaging().sendEachForMulticast({
      tokens: targets.map((target) => target.token),
      notification: {title, body},
      data: {
        type: "CHAT_MESSAGE",
        activityId,
        messageId: event.params.messageId,
        senderId,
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
            threadId: `activity-${activityId}`,
          },
        },
      },
    });

    response.responses.forEach((result, index) => {
      if (!result.success) {
        console.error("Unable to deliver a chat push notification", {
          activityId,
          messageId: event.params.messageId,
          recipientId: targets[index].recipientId,
          errorCode: result.error?.code,
        });
      }
    });

    console.log("Chat push notification processing completed", {
      activityId,
      messageId: event.params.messageId,
      successCount: response.successCount,
      failureCount: response.failureCount,
    });
  }
);

/**
 * Normalizes the Swift UserID Codable representation used by chat messages.
 * @param {string | object | undefined} senderId Raw sender ID.
 * @return {string | null} Firestore user document ID.
 */
function getSenderId(senderId: ChatMessage["senderId"]): string | null {
  if (typeof senderId === "string") return senderId.trim() || null;
  if (typeof senderId?.value === "string") {
    return senderId.value.trim() || null;
  }
  return null;
}

/**
 * Builds the sender label shown in the push notification.
 * @param {ChatUser | undefined} user Sender user data.
 * @return {string} Sender display name.
 */
function getSenderName(user: ChatUser | undefined): string {
  const name = [user?.firstName, user?.lastName]
    .filter((part): part is string => Boolean(part?.trim()))
    .map((part) => part.trim())
    .join(" ");

  return name || "Someone";
}

/**
 * Builds a short body preview without exposing an attachment URL.
 * @param {ChatMessage} message Newly-created message.
 * @return {string} Push-safe preview text.
 */
function getMessagePreview(message: ChatMessage): string {
  const content = message.content?.trim();
  if (content) {
    if (content.length <= MAX_NOTIFICATION_PREVIEW_LENGTH) return content;
    return `${content.slice(0, MAX_NOTIFICATION_PREVIEW_LENGTH - 1)}…`;
  }

  if (message.imageURL) return "Sent a photo";
  return "Sent a message";
}
