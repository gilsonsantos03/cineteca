// Runs the real recommendation flow without deploying it. Build first, then:
//   node scripts/try-recommendation.mjs "a quiet movie for a rainy day"
//   node scripts/try-recommendation.mjs --blend 194 13
// Requires TMDB_READ_ACCESS_TOKEN and GEMINI_API_KEY in the environment.
import { parseRequest } from "../lib/recommendation.js";
import { createRecommendation } from "../lib/recommender.js";

const { TMDB_READ_ACCESS_TOKEN: tmdbToken, GEMINI_API_KEY: geminiApiKey } = process.env;
if (!tmdbToken || !geminiApiKey) {
  console.error("Set TMDB_READ_ACCESS_TOKEN and GEMINI_API_KEY first.");
  process.exit(1);
}

const args = process.argv.slice(2);
const locale = "pt-BR";
const request = parseRequest(args[0] === "--blend"
  ? { mode: "blend", movieIds: args.slice(1).map(Number), locale }
  : { mode: "moment", prompt: args.join(" "), locale });

const startedAt = Date.now();
const { movieId, explanation } = await createRecommendation(request, { tmdbToken, geminiApiKey });
const response = await fetch(`https://api.themoviedb.org/3/movie/${movieId}?language=${locale}`, {
  headers: { Authorization: `Bearer ${tmdbToken}` },
});
const movie = await response.json();
console.log(`\n${movie.title} (${movie.release_date?.slice(0, 4)}) [${Date.now() - startedAt} ms]\n${explanation}`);
