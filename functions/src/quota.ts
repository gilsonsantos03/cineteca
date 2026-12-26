const DAY_MS = 24 * 60 * 60_000;
export const MAX_DAILY_RECOMMENDATIONS = 10;
export const MAX_DAILY_ATTEMPTS = 30;

export type QuotaState = {
  dayStartedAt: number;
  dailyCount: number;
  dailyAttempts: number;
};

export type Reservation =
  | { status: "reserved"; state: QuotaState }
  | { status: "dailyLimit"; retryAt: number };

export function reserveCall(stored: Partial<QuotaState> | undefined, now: number): Reservation {
  const isSameDay = stored?.dayStartedAt !== undefined && now - stored.dayStartedAt < DAY_MS;
  const dayStartedAt = isSameDay ? stored.dayStartedAt ?? now : now;
  const dailyCount = isSameDay ? stored.dailyCount ?? 0 : 0;
  const dailyAttempts = isSameDay ? stored.dailyAttempts ?? 0 : 0;

  if (dailyCount >= MAX_DAILY_RECOMMENDATIONS || dailyAttempts >= MAX_DAILY_ATTEMPTS) {
    return { status: "dailyLimit", retryAt: dayStartedAt + DAY_MS };
  }
  return {
    status: "reserved",
    state: { dayStartedAt, dailyCount: dailyCount + 1, dailyAttempts: dailyAttempts + 1 },
  };
}

export function refundedDailyCount(
  stored: Partial<QuotaState> | undefined,
  dayStartedAt: number
): number | undefined {
  if (stored?.dayStartedAt !== dayStartedAt || !stored.dailyCount) return undefined;
  return stored.dailyCount - 1;
}
