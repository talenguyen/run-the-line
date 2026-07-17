A defect escaped to production: users report that rate limiting blocks them permanently after the first 429 — the counter never resets after the window expires.

You have access to the codebase. The rate limiter is in src/middleware/rateLimiter.js using a sliding window with in-memory Map store.

Follow the field-return skill: stabilize first, classify which station should have caught this, add an upstream check, route the fix through the normal line, log the escape.
