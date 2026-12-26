import { createHash } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";

export type RecommendationMode =
  | { mode: "moment"; prompt: string; locale: string }
  | { mode: "blend"; movieIds: [number, number]; locale: string };

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export function parseRequest(data: unknown): RecommendationMode {
  if (!isRecord(data) || typeof data.mode !== "string") {
    throw new HttpsError("invalid-argument", "Invalid recommendation request.");
  }

  const locale = typeof data.locale === "string" && ["en-US", "pt-BR"].includes(data.locale)
    ? data.locale
    : "en-US";

  if (data.mode === "moment") {
    if (Object.keys(data).some((key) => !["mode", "prompt", "locale"].includes(key))) {
      throw new HttpsError("invalid-argument", "Unexpected recommendation fields.");
    }
    if (typeof data.prompt !== "string") {
      throw new HttpsError("invalid-argument", "A prompt is required.");
    }
    const prompt = data.prompt.trim();
    if (!prompt || prompt.length > 500) {
      throw new HttpsError("invalid-argument", "The prompt must contain 1 to 500 characters.");
    }
    return { mode: "moment", prompt, locale };
  }

  if (data.mode === "blend") {
    if (Object.keys(data).some((key) => !["mode", "movieIds", "locale"].includes(key))) {
      throw new HttpsError("invalid-argument", "Unexpected recommendation fields.");
    }
    if (
      !Array.isArray(data.movieIds) ||
      data.movieIds.length !== 2 ||
      !data.movieIds.every((id) => Number.isSafeInteger(id) && id > 0) ||
      data.movieIds[0] === data.movieIds[1]
    ) {
      throw new HttpsError("invalid-argument", "Two distinct valid movie IDs are required.");
    }
    return { mode: "blend", movieIds: [data.movieIds[0], data.movieIds[1]], locale };
  }

  throw new HttpsError("invalid-argument", "Unsupported recommendation mode.");
}

export function subjectForUid(uid: string): string {
  return createHash("sha256").update(uid).digest("hex");
}

export type Suggestion = {
  title: string;
  originalTitle: string;
  year: number;
  explanation: string;
};

const MAX_EXPLANATION_LENGTH = 500;

function isValidExplanation(explanation: string): boolean {
  return explanation.length > 0 && explanation.length <= MAX_EXPLANATION_LENGTH;
}

export type YearRange = { from?: number; to?: number };

export function parseYearRange(data: unknown): YearRange {
  if (!isRecord(data)) return {};
  const readYear = (value: unknown): number | undefined =>
    typeof value === "number" && Number.isInteger(value) && value >= 1870 && value <= 2100
      ? value
      : undefined;
  const from = readYear(data.yearFrom);
  const to = readYear(data.yearTo);
  return from && to && from > to ? {} : { from, to };
}

export function isWithinYears(releaseDate: string | undefined, { from, to }: YearRange): boolean {
  const year = Number(releaseDate?.slice(0, 4));
  return (!from || year >= from) && (!to || year <= to);
}

export function parseMentionedTitles(data: unknown): string[] {
  if (!isRecord(data) || !Array.isArray(data.mentionedTitles)) return [];
  return data.mentionedTitles.filter((title): title is string => typeof title === "string");
}

export function hasAnyTitle(
  movie: { title: string; original_title: string },
  titles: readonly string[]
): boolean {
  const normalized = titles.map(normalizeTitle).filter(Boolean);
  return [movie.title, movie.original_title].some((name) => normalized.includes(normalizeTitle(name)));
}

export function parseSuggestions(data: unknown): Suggestion[] {
  if (!isRecord(data) || !Array.isArray(data.suggestions)) return [];
  return data.suggestions.flatMap((item: unknown) => {
    if (!isRecord(item) || item.fits !== true || typeof item.title !== "string" || typeof item.explanation !== "string") {
      return [];
    }
    const title = item.title.trim();
    const originalTitle = typeof item.originalTitle === "string" ? item.originalTitle.trim() : "";
    const explanation = item.explanation.trim();
    const year = item.year;
    if (!title || typeof year !== "number" || !Number.isSafeInteger(year) || !isValidExplanation(explanation)) {
      return [];
    }
    return [{ title, originalTitle, year, explanation }];
  });
}

export function findSuggestedMovie<
  T extends { title: string; original_title: string; release_date?: string }
>(results: T[], suggestion: Suggestion): T | undefined {
  const matches = results
    .filter((movie) => hasAnyTitle(movie, [suggestion.title, suggestion.originalTitle]))
    .map((movie) => ({
      movie,
      distance: Math.abs(Number(movie.release_date?.slice(0, 4)) - suggestion.year),
    }))
    .filter(({ distance }) => distance <= 1)
    .sort((left, right) => left.distance - right.distance);
  return matches[0]?.movie;
}

function normalizeTitle(title: string): string {
  return title
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .replace(/&/g, "and")
    .replace(/[^\p{L}\p{N}]/gu, "");
}

export function isAnonymousAuthToken(token: Record<string, unknown> | undefined): boolean {
  const firebase = token?.firebase;
  if (!isRecord(firebase)) return false;
  return firebase.sign_in_provider === "anonymous";
}
