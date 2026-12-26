const test = require("node:test");
const assert = require("node:assert/strict");
const {
  MAX_DAILY_ATTEMPTS,
  MAX_DAILY_RECOMMENDATIONS,
  refundedDailyCount,
  reserveCall,
} = require("../lib/quota.js");

const MINUTE = 60_000;
const DAY = 24 * 60 * MINUTE;
const START = 1_000 * DAY;

function callRepeatedly(times, { refund = false } = {}) {
  let state;
  for (let index = 0; index < times; index += 1) {
    const reservation = reserveCall(state, START + index * 2 * MINUTE);
    assert.equal(reservation.status, "reserved");
    state = reservation.state;
    if (refund) state.dailyCount = refundedDailyCount(state, state.dayStartedAt);
  }
  return state;
}

test("blocks after the daily limit until 24 hours from the first call", () => {
  const state = callRepeatedly(MAX_DAILY_RECOMMENDATIONS);
  assert.deepEqual(
    reserveCall(state, START + DAY - 1),
    { status: "dailyLimit", retryAt: START + DAY }
  );
  const renewed = reserveCall(state, START + DAY);
  assert.equal(renewed.state.dailyCount, 1);
  assert.equal(renewed.state.dayStartedAt, START + DAY);
});

test("does not count failed calls, up to the attempt ceiling", () => {
  const state = callRepeatedly(MAX_DAILY_ATTEMPTS, { refund: true });
  assert.equal(state.dailyCount, 0);
  assert.equal(reserveCall(state, START + 2 * 60 * MINUTE).status, "dailyLimit");
});

test("accepts documents written by the old per-minute limit", () => {
  const { state } = reserveCall({ bucket: START / MINUTE, count: 2 }, START);
  assert.deepEqual(state, { dayStartedAt: START, dailyCount: 1, dailyAttempts: 1 });
});

test("does not refund a call from a previous window", () => {
  assert.equal(refundedDailyCount({ dayStartedAt: START + DAY, dailyCount: 3 }, START), undefined);
});
