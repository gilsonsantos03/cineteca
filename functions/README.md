# Firebase Functions

`recommendMovie` is a Firebase Callable Function. Gemini suggests movies and
writes the explanations, TMDB confirms each one by title and year, and one of
the three best-fitting confirmed movies is picked at random. If none is confirmed
after a second round, the call fails with `not-found`. A Firebase Auth identity is
required for all calls.

To try the real flow without deploying, set both secrets in the environment,
run `npm run build`, then
`node scripts/try-recommendation.mjs "a quiet movie for a rainy day"`.

## Configuration

- Runtime: Node.js 22
- Model: `gemini-3.5-flash-lite`, alternating with `gemini-3.6-flash` on retries when it is overloaded
- Secrets, configured only in an explicitly authorized Firebase environment: `TMDB_READ_ACCESS_TOKEN`, `GEMINI_API_KEY`
- Function region: `us-central1`
- App Check enforcement: temporarily disabled for development; re-enable before production
- Quota: 10 recommendations per authenticated UID per 24 hours
- A registered Firebase Auth account is required; anonymous Auth identities are rejected.

Each UID gets 10 recommendations per 24 hours, counted from the first call.
Failed calls are refunded, up to 30 attempts in the same window. Past the limit,
the call fails with `resource-exhausted` and `details.retryAt` (epoch
milliseconds). Movies the user has rated are never recommended.

Quota documents (`movieRecommendationRateLimits`) use a SHA-256 digest of the verified UID; client-provided identity fields are
rejected.

The callable requires Firebase Auth. App Check remains configured in the iOS
client, but enforcement is temporarily disabled because the development setup
does not have a paid Apple Developer team for App Attest. Re-enable
`enforceAppCheck` before production. The app's App Check provider uses the
debug provider in DEBUG builds and App Attest/Device Check in releases.

The Firebase project selection, billing, deploy, and secret values are managed
outside the source files and must be configured in the authorized Firebase
environment.

## Local development

1. Install Node 22, npm, and Firebase CLI.
2. From this directory, run `npm install` and `npm test`.
3. Store test-only credentials in Firebase Emulator secrets/configuration, never commit them.
4. Run emulators from the repository root with `firebase emulators:start --only auth,firestore,functions` after configuring local secrets.
5. Point the iOS Firebase Auth, Firestore, and Functions clients to the local emulators in a DEBUG-only development configuration before local callable testing.

The Firebase project selection, billing, deploy, and secret values are managed
outside the source files and must be configured in the authorized Firebase
environment.

