const test = require("node:test");
const assert = require("node:assert/strict");
const {
  findSuggestedMovie,
  isAnonymousAuthToken,
  isWithinYears,
  parseRequest,
  parseSuggestions,
  parseYearRange,
  subjectForUid,
} = require("../lib/recommendation.js");

test("accepts and trims a valid moment prompt", () => {
  assert.deepEqual(
    parseRequest({ mode: "moment", prompt: "  cozy mystery  ", locale: "pt-BR" }),
    { mode: "moment", prompt: "cozy mystery", locale: "pt-BR" }
  );
});

test("falls back to the supported default locale", () => {
  assert.deepEqual(
    parseRequest({ mode: "moment", prompt: "a", locale: "pt_BR" }),
    { mode: "moment", prompt: "a", locale: "en-US" }
  );
  assert.deepEqual(
    parseRequest({ mode: "moment", prompt: "a", locale: "x".repeat(33) }),
    { mode: "moment", prompt: "a", locale: "en-US" }
  );
});

test("rejects an empty or oversized moment prompt", () => {
  assert.throws(() => parseRequest({ mode: "moment", prompt: "  " }));
  assert.throws(() => parseRequest({ mode: "moment", prompt: "x".repeat(501) }));
});

test("accepts two positive, distinct movie IDs", () => {
  assert.deepEqual(
    parseRequest({ mode: "blend", movieIds: [11, 22] }),
    { mode: "blend", movieIds: [11, 22], locale: "en-US" }
  );
});

test("rejects malformed movie ID pairs and unknown fields", () => {
  assert.throws(() => parseRequest({ mode: "blend", movieIds: [11, 11] }));
  assert.throws(() => parseRequest({ mode: "blend", movieIds: [0, 22] }));
  assert.throws(() => parseRequest({ mode: "blend", movieIds: [11, "22"] }));
  assert.throws(() => parseRequest({ mode: "moment", prompt: "film", uid: "spoof" }));
});

test("hashes auth UIDs before using them as rate-limit document IDs", () => {
  assert.equal(subjectForUid("user-1").length, 64);
  assert.notEqual(subjectForUid("user-1"), subjectForUid("user-2"));
});

test("drops malformed suggestions", () => {
  const valid = { title: "Amélie", originalTitle: "Le Fabuleux", year: 2001, explanation: "Whimsical." };
  assert.deepEqual(
    parseSuggestions({
      suggestions: [
        { ...valid, check: "ok", fits: true },
        { title: "Rejected", year: 2001, fits: false, explanation: "x" },
        { title: " ", year: 2001, fits: true, explanation: "x" },
        { title: "No year", fits: true, explanation: "x" },
        { title: "Too long", year: 2001, fits: true, explanation: "x".repeat(501) },
        null,
      ],
    }),
    [valid]
  );
  assert.deepEqual(parseSuggestions({}), []);
});

test("reads and applies the requested era", () => {
  const nineties = parseYearRange({ yearFrom: 1990, yearTo: 1999 });
  assert.deepEqual(nineties, { from: 1990, to: 1999 });
  assert.equal(isWithinYears("1997-12-27", nineties), true);
  assert.equal(isWithinYears("2002-01-19", nineties), false);
  assert.equal(isWithinYears("1988-05-14", nineties), false);
  assert.equal(isWithinYears(undefined, nineties), false);
  assert.equal(isWithinYears("1950-01-01", parseYearRange({ yearFrom: null, yearTo: null })), true);
  assert.deepEqual(parseYearRange({ yearFrom: 1999, yearTo: 1990 }), {});
});

test("matches a suggestion by title and year, not by a namesake", () => {
  const remake = { id: 1, title: "Suspiria", original_title: "Suspiria", release_date: "2018-10-11" };
  const original = { id: 2, title: "Suspiria", original_title: "Suspiria", release_date: "1977-02-01" };
  const accented = { id: 3, title: "Amelie", original_title: "Le Fabuleux", release_date: "2001-04-25" };
  const undated = { id: 4, title: "Undated", original_title: "Undated", release_date: "" };
  const ring = { id: 5, title: "Ring", original_title: "リング", release_date: "1998-01-31" };
  const find = (title, year, originalTitle = "") => findSuggestedMovie(
    [remake, original, accented, undated, ring],
    { title, originalTitle, year, explanation: "x" }
  )?.id;

  assert.equal(find("Suspiria", 1977), 2);
  assert.equal(find("Amélie", 2002), 3);
  assert.equal(find("Suspiria", 1990), undefined);
  assert.equal(find("Undated", 2001), undefined);
  assert.equal(find("Unknown", 2001), undefined);
  assert.equal(find("Ringu", 1998), undefined);
  assert.equal(find("Ringu", 1998, "リング"), 5);
});

test("identifies anonymous Firebase Auth tokens", () => {
  assert.equal(
    isAnonymousAuthToken({ firebase: { sign_in_provider: "anonymous" } }),
    true
  );
  assert.equal(
    isAnonymousAuthToken({ firebase: { sign_in_provider: "password" } }),
    false
  );
});
