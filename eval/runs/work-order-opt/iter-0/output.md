Here's what I'll build:

> Rate-limiting middleware (in-memory sliding window). Authenticated requests are keyed by `req.user.id` from passport.js; unauthenticated fall back to `req.ip`. Window: 100 requests per rolling 60 seconds. Exceeded → HTTP 429 with a JSON body and a `Retry-After` header. Applied after passport.js in the Express middleware stack. No new dependencies, no changes to auth config.

**One clarification before I draft:** Should the middleware apply to *all* routes, or should any endpoints be excluded (health checks, metrics, etc.)?
