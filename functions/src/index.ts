import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import type { DocumentReference } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { refundedDailyCount, reserveCall } from "./quota.js";
import {
  isAnonymousAuthToken,
  parseRequest,
  subjectForUid,
} from "./recommendation.js";
import { createRecommendation } from "./recommender.js";

initializeApp();

const db = getFirestore();
const tmdbToken = defineSecret("TMDB_READ_ACCESS_TOKEN");
const geminiApiKey = defineSecret("GEMINI_API_KEY");

async function reserveQuota(ref: DocumentReference): Promise<number> {
  return await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const reservation = reserveCall(snapshot.data(), Date.now());
    if (reservation.status === "dailyLimit") {
      throw new HttpsError("resource-exhausted", "Daily recommendation limit reached.", {
        retryAt: reservation.retryAt,
      });
    }
    transaction.set(ref, { ...reservation.state, updatedAt: FieldValue.serverTimestamp() });
    return reservation.state.dayStartedAt;
  });
}

async function refundQuota(ref: DocumentReference, dayStartedAt: number): Promise<void> {
  try {
    await db.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(ref);
      const dailyCount = refundedDailyCount(snapshot.data(), dayStartedAt);
      if (dailyCount !== undefined) transaction.update(ref, { dailyCount });
    });
  } catch (error) {
    logger.error("Could not refund a failed recommendation", {
      reason: error instanceof Error ? error.message : String(error),
    });
  }
}

async function fetchRatedMovieIds(uid: string): Promise<number[]> {
  const snapshot = await db.collection("users").doc(uid).collection("activities")
    .orderBy("rating")
    .select()
    .get();
  return snapshot.docs.map((document) => Number(document.id));
}

export const recommendMovie = onCall({
  region: "us-central1",
  // Temporary development configuration. Re-enable before production.
  enforceAppCheck: false,
  secrets: [tmdbToken, geminiApiKey],
  timeoutSeconds: 60,
  memory: "256MiB",
}, async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "A Firebase Auth identity is required.");
  }

  const parsedRequest = parseRequest(request.data);
  const uid = request.auth.uid;
  if (isAnonymousAuthToken(request.auth.token)) {
    throw new HttpsError("unauthenticated", "A registered account is required.");
  }

  const quotaRef = db.collection("movieRecommendationRateLimits").doc(subjectForUid(uid));
  const dayStartedAt = await reserveQuota(quotaRef);
  try {
    return await createRecommendation(parsedRequest, {
      tmdbToken: tmdbToken.value(),
      geminiApiKey: geminiApiKey.value(),
    }, { ratedMovieIds: await fetchRatedMovieIds(uid) });
  } catch (error) {
    await refundQuota(quotaRef, dayStartedAt);
    throw error;
  }
});
