const test = require("node:test");
const assert = require("node:assert/strict");
const { createRecommendation } = require("../lib/recommender.js");

const credentials = { tmdbToken: "tmdb", geminiApiKey: "gemini" };
const originalFetch = globalThis.fetch;

test.afterEach(() => {
  globalThis.fetch = originalFetch;
});

const movie = (id, title, year, original_title = title) => ({
  id, title, original_title, overview: "", release_date: `${year}-01-01`,
});
const suggestion = (title, year, originalTitle = title) => ({
  title, originalTitle, year, fits: true, explanation: `Why ${title}`,
});
const moment = (prompt = "a") => ({ mode: "moment", prompt, locale: "en-US" });

function stubNetwork(geminiReplies, movies) {
  const calls = [];
  globalThis.fetch = async (input, init) => {
    const url = new URL(typeof input === "string" || input instanceof URL ? input : input.url);
    if (url.hostname === "generativelanguage.googleapis.com") {
      const reply = geminiReplies[calls.length];
      calls.push({
        model: url.pathname.match(/models\/([^:]+)/)[1],
        prompt: JSON.parse(init.body).contents[0].parts[0].text,
      });
      if (typeof reply === "number") {
        return Response.json({ error: { code: reply, message: "failed" } }, { status: reply });
      }
      return Response.json({
        candidates: [{
          content: { role: "model", parts: [{ text: JSON.stringify(reply) }] },
          finishReason: "STOP",
        }],
      });
    }
    const id = Number(url.pathname.match(/\/movie\/(\d+)$/)?.[1]);
    if (id) return Response.json(movies.find((item) => item.id === id));
    const query = url.searchParams.get("query");
    if (query === "Fails") return new Response("", { status: 500 });
    return Response.json({
      results: movies.filter((item) => [item.title, item.original_title].includes(query)),
    });
  };
  return calls;
}

test("recommends only suggestions confirmed by TMDB", async () => {
  const calls = stubNetwork(
    [{ suggestions: [suggestion("Invented", 1999), suggestion("Fails", 2000), suggestion("Cure", 1997)] }],
    [movie(7, "Cure", 1997)]
  );
  const result = await createRecommendation(moment("90s japanese horror"), credentials);
  assert.deepEqual(result, { movieId: 7, explanation: "Why Cure" });
  assert.equal(calls.length, 1);
  assert.match(calls[0].prompt, /90s japanese horror/);
});

test("finds a movie by its original title", async () => {
  stubNetwork(
    [{ suggestions: [suggestion("Ringu", 1998, "リング")] }],
    [movie(8, "Ring", 1998, "リング")]
  );
  assert.equal((await createRecommendation(moment(), credentials)).movieId, 8);
});

test("asks for other movies when all break the requested era", async () => {
  const calls = stubNetwork(
    [
      { yearFrom: 1990, yearTo: 1999, suggestions: [suggestion("Dark Water", 2002)] },
      { yearFrom: 1990, yearTo: 1999, suggestions: [suggestion("Cure", 1997)] },
    ],
    [movie(5, "Dark Water", 2002), movie(7, "Cure", 1997)]
  );
  assert.equal((await createRecommendation(moment(), credentials)).movieId, 7);
  assert.equal(calls.length, 2);
  assert.match(calls[1].prompt, /Dark Water \(2002\)/);
});

test("never returns a movie the viewer named as a reference", async () => {
  stubNetwork(
    [{
      mentionedTitles: ["The Invisible Guest", "Contratiempo"],
      suggestions: [suggestion("The Invisible Guest", 2017, "Contratiempo"), suggestion("Mirage", 2018)],
    }],
    [movie(1, "The Invisible Guest", 2017, "Contratiempo"), movie(2, "Mirage", 2018)]
  );
  const result = await createRecommendation(
    moment("quero um filme tipo Um Contratempo"), credentials, { random: () => 0 }
  );
  assert.equal(result.movieId, 2);
});

test("skips rated movies and asks for others when all were rated", async () => {
  const movies = [movie(1, "Seen", 2001), movie(2, "New", 2002)];
  stubNetwork([{ suggestions: [suggestion("Seen", 2001), suggestion("New", 2002)] }], movies);
  const options = { ratedMovieIds: [1], random: () => 0 };
  assert.equal((await createRecommendation(moment(), credentials, options)).movieId, 2);

  const calls = stubNetwork(
    [{ suggestions: [suggestion("Seen", 2001)] }, { suggestions: [suggestion("New", 2002)] }],
    movies
  );
  assert.equal((await createRecommendation(moment(), credentials, options)).movieId, 2);
  assert.match(calls[1].prompt, /Seen \(2001\)/);
});

test("fails instead of returning a movie that ignores the request", async () => {
  const calls = stubNetwork(
    [{ suggestions: [suggestion("Invented", 1999)] }, { suggestions: [] }],
    [movie(9, "Popular", 1999)]
  );
  await assert.rejects(createRecommendation(moment(), credentials), { code: "not-found" });
  assert.equal(calls.length, 2);
});

test("varies the pick only among the three best confirmed suggestions", async () => {
  const titles = ["One", "Two", "Three", "Four"];
  const pick = (random) => {
    stubNetwork(
      [{ suggestions: titles.map((title) => suggestion(title, 2001)) }],
      titles.map((title, index) => movie(index + 1, title, 2001))
    );
    return createRecommendation(moment(), credentials, { random: () => random });
  };
  assert.equal((await pick(0)).movieId, 1);
  assert.equal((await pick(0.99)).movieId, 3);
});

test("blends with both movies and never returns a selected one", async () => {
  const calls = stubNetwork(
    [{ suggestions: [suggestion("First", 2001), suggestion("Third", 2003)] }],
    [movie(1, "First", 2001), movie(2, "Second", 2002), movie(3, "Third", 2003)]
  );
  const result = await createRecommendation(
    { mode: "blend", movieIds: [1, 2], locale: "en-US" }, credentials, { random: () => 0 }
  );
  assert.equal(result.movieId, 3);
  assert.match(calls[0].prompt, /First/);
  assert.match(calls[0].prompt, /Second/);
});

test("alternates models when they are overloaded", async () => {
  const calls = stubNetwork(
    [503, 504, { suggestions: [suggestion("Cure", 1997)] }],
    [movie(7, "Cure", 1997)]
  );
  assert.equal((await createRecommendation(moment(), credentials)).movieId, 7);
  assert.deepEqual(
    calls.map(({ model }) => model),
    ["gemini-3.5-flash-lite", "gemini-3.6-flash", "gemini-3.5-flash-lite"]
  );
});

test("stops using a model whose quota ran out", async () => {
  const calls = stubNetwork(
    [429, 503, { suggestions: [suggestion("Cure", 1997)] }],
    [movie(7, "Cure", 1997)]
  );
  assert.equal((await createRecommendation(moment(), credentials)).movieId, 7);
  assert.deepEqual(
    calls.map(({ model }) => model),
    ["gemini-3.5-flash-lite", "gemini-3.6-flash", "gemini-3.6-flash"]
  );
});

test("does not retry a request that cannot succeed", async () => {
  const calls = stubNetwork([400], []);
  await assert.rejects(createRecommendation(moment(), credentials), { code: "unavailable" });
  assert.equal(calls.length, 1);
});
