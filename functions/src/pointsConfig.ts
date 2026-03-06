import {Timestamp} from "firebase-admin/firestore";

export interface PointsRule {
    minMinutes: number;
    points: number;
}

export interface PointsConfig {
    version: number;
    unit: string;
    rules: PointsRule[];
}

export const POINTS_CONFIG: PointsConfig = {
  version: 1,
  unit: "minutes",
  rules: [
    {minMinutes: 15, points: 2},
    {minMinutes: 30, points: 5},
    {minMinutes: 60, points: 12},
    {minMinutes: 90, points: 18},
    {minMinutes: 120, points: 26},
    {minMinutes: 150, points: 36},
    {minMinutes: 180, points: 45},
  ],
};

/**
 * Calculates points awarded based on activity duration.
 * Points are determined by duration tiers defined in POINTS_CONFIG.
 * @param {number} minutes - Activity duration in minutes
 * @return {number} Points awarded (0 if below minimum threshold)
 */
export function computePoints(minutes: number): number {
  const sortedrules = [
    ...POINTS_CONFIG.rules,
  ].sort((a, b) => b.minMinutes - a.minMinutes);

  const applicableRule = sortedrules.find((rule) => minutes >= rule.minMinutes);
  return applicableRule?.points ?? 0;
}

/**
 * Calculates the duration in minutes between two timestamps.
 * @param {Timestamp} startTime - The start timestamp
 * @param {Timestamp} endTime - The end timestamp
 * @return {number} Duration in minutes
 */
export function computeDurationMinutes(
  startTime: Timestamp,
  endTime: Timestamp
): number {
  const startMillis = startTime.toMillis();
  const endMillis = endTime.toMillis();

  const durationMillis = endMillis - startMillis;
  const durationMinutes = Math.floor(durationMillis / (1000 * 60));

  return durationMinutes;
}
