import {Timestamp} from "firebase-admin/firestore";

export enum NotificationType {
  ACTIVITY_PARTICIPANT_REMOVAL = "ACTIVITY_PARTICIPANT_REMOVAL",
  ACTIVITY_INVITATION = "ACTIVITY_INVITATION",
  ACTIVITY_FINISHED_CONFIRM_ORGANIZER = "ACTIVITY_FINISHED_CONFIRM_ORGANIZER",
}

export type Activity = {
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

export type Notification = {
  activityId: string | null;
  userId: string;
  type: NotificationType;
  pushDelivered?: boolean;
};

export type User = {
  recentTeammates?: Record<string, number>;
  statistics: UserStatistics[];
  lastSportPlayed: string;
  fcmToken: string | null;
};

export type UserStatistics = {
  sport: string;
  totalScore: number;
  totalGames: number;
  won: number;
  lost: number;
  trend: string[];
};

export enum ActivityResult {
  win = "WIN",
  lost = "LOST",
  draw = "DRAW",
}
