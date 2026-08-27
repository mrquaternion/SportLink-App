import {Timestamp} from "firebase-admin/firestore";

export enum NotificationType {
  ACTIVITY_PARTICIPANT_REMOVAL = "ACTIVITY_PARTICIPANT_REMOVAL",
  ACTIVITY_INVITATION = "ACTIVITY_INVITATION",
  ACTIVITY_FINISHED_CONFIRM_ORGANIZER = "ACTIVITY_FINISHED_CONFIRM_ORGANIZER",
  ACTIVITY_CREATION_FROM_INTEREST = "ACTIVITY_CREATION_FROM_INTEREST"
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
  confirmedParticipantIds?: string[];
  gameOutcome?: GameOutcome;
  finishedStatus: string;
};

export enum GameOutcome {
  winner = "WINNER",
  draw = "DRAW",
  justForFun = "JUST_FOR_FUN",
}

export type Notification = {
  activityId: string | null;
  userId: string;
  type: NotificationType;
  pushDelivered?: boolean;
};

export type User = {
  firstName: string;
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
