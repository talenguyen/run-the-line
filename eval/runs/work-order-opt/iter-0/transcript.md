# Multi-Turn Transcript

Skill: skills/work-order/SKILL.md
Answers file: eval/test-prompts/work-order-answers.txt
Session: eval-1784257121-7f7b1daf

## Turn 1 (user)
```
You are evaluating a skill that creates work orders. The actual API codebase is NOT available — draft the work order from the requirements given. Do not try to locate or read the codebase. Make reasonable assumptions.

Task: Add rate limiting to the Express.js API. Users should get 429 after 100 requests per minute.

Context you can assume:
- The API exists, uses Express.js with passport.js auth middleware
- Rate limit: per-user for authenticated, per-IP fallback for unauthenticated
- Algorithm: sliding window
- Off-limits: don't modify auth middleware (passport.js config), no new dependencies
- In-memory store is acceptable (lost on restart is fine)

Ask one question at a time if you need clarification. When you have enough, produce the full work order and stop for approval.
```

## Turn 1 (agent)
```
Warning: No project session found with id 'eval-1784257121-7f7b1daf'; creating a new session with that id.
Before I draft, I have one clarification question:

**Should rate limiting apply to all routes, or only specific ones?**

My recommended answer: **All routes.** Rate limiting is typically a global concern for API protection, and scoping it to specific routes adds configuration complexity without a clear rationale. If you later need exceptions (e.g., a health-check endpoint), we can add an opt-out list.

Is "all routes" correct, or did you have specific routes in mind?
```

## Turn 2 (user)
```
Yes, that's correct. Please proceed with the full work order.
```

## Turn 2 (agent)
```
Here is the full work order:

---

# Work Order: API Rate Limiting — Sliding Window

## Context
Add per-user (authenticated) and per-IP (unauthenticated) rate limiting to the Express.js API at 100 requests per minute, returning HTTP 429 when exceeded.

## Goals / Non-goals
- Goal: Enforce a 100-request-per-minute sliding-window limit, keyed by `req.user.id` when authenticated and `req.ip` when not.
- Goal: Return 429 with a `Retry-After` header when the limit is exceeded.
- Goal: Include `X-RateLimit-Limit`, `X-RateLimit-Remaining`, and `X-RateLimit-Reset` headers on every response.
- Non-goal: Persistent storage — in-memory store only. Lost on restart is acceptable.
- Non-goal: Per-route customization, admin bypass, or allowlisting.
- Non-goal: Add new npm dependencies.
- Non-goal: Modify passport.js auth middleware configuration.

## Business rules
1. Each authenticated user (`req.user.id`) may make at most 100 requests in any 60-second sliding window.
2. Each unauthenticated IP (`req.ip`) may make at most 100 requests in any 60-second sliding window. Authenticated and unauthenticated limits are independent — an authenticated user sharing an IP with an unauthenticated one does not exhaust the other's quota.
3. When a request exceeds the limit, the API responds with HTTP 429 and a `Retry-After` header set to the number of seconds until the oldest request in the window expires.
4. Every response — pass or 429 — includes `X-RateLimit-Limit` (always 100), `X-RateLimit-Remaining` (requests left in window), and `X-RateLimit-Reset` (Unix timestamp in seconds when the window fully resets).
5. Rate limit counting uses a true sliding window: a request made at T=0:59 expires from the window at T=1:59, not at the top of the next fixed minute.
6. The rate limiter middleware runs after passport.js auth (so `req.user` is populated) and before any route handler.
7. Rate limiting applies to all routes with no exceptions.

## Acceptance criteria
- [ ] Authenticated user sends 100 requests in ≤60 seconds — all 100 succeed (HTTP 2xx). Request 101 within the same window returns 429. *(maps to BR1, BR3)*
- [ ] Unauthenticated IP sends 100 requests in ≤60 seconds — all 100 succeed. Request 101 returns 429. *(maps to BR2, BR3)*
- [ ] 429 response body is JSON and includes `Retry-After` header with a positive integer. *(maps to BR3)*
- [ ] Every response includes `X-RateLimit-Limit: 100`, `X-RateLimit-Remaining` (integer ≥ 0), and `X-RateLimit-Reset` (Unix timestamp). *(maps to BR4)*
- [ ] User sends 50 requests, waits 61 seconds, then sends 100 more — all 150 succeed. The window slides; old requests expire. *(maps to BR5)*
- [ ] Authenticated user and unauthenticated request from the same IP have independent counters. Exhausting the IP limit does not block the authenticated user. *(maps to BR2)*
- [ ] `req.user` present but missing `.id` — middleware falls back to `req.ip` and does not crash. *(maps to BR2, edge case)*

## Edge cases
- **Burst at window boundary:** Sliding window prevents the double-burst that a fixed window would allow (e.g., 100 at T=0:59 and 100 at T=1:00 in the same second). Confirmed by AC-5.
- **`req.user.id` is missing or falsy:** Fall back to `req.ip`. Covered by AC-7.
- **`req.ip` is undefined or malformed:** Coalesce to a single `"unknown"` key. Must not throw.
- **Rapid concurrent requests from same key:** Node.js event loop is single-threaded per process. In-memory Map mutations are safe without locks.
- **Memory growth:** Stale keys (no requests in >60 seconds) accumulate timestamp arrays. Add lazy cleanup on each request — prune empty entries after trimming expired timestamps. Optionally, a 5-minute periodic sweep via `setInterval` in the module.
- **Clock skew:** All headers (`Retry-After`, `X-RateLimit-Reset`) use the server clock, which is the single authoritative clock.
- **Multiple server instances:** Out of scope for this work order. In-memory store per process is the stated non-goal.

## Off-limits
- Do not modify any passport.js configuration, initialization, or strategy files.
- Do not add new npm dependencies.
- Do not add per-route rate limit customization or bypass lists.
- Do not introduce Redis, external stores, or persistent storage.

## Assumptions (labeled, low-risk)
- **A1 — App structure:** The Express `app` object lives in `src/app.js` (or `app.js` at project root). Middleware is registered with `app.use()`. If the actual file differs, we adjust the import path.
- **A2 — User identifier:** `req.user.id` is the canonical user ID set by passport.js. If the field is `req.user._id`, `req.user.sub`, or similar, we use whatever passport sets — confirmed by inspecting the auth setup, not by modifying it.
- **A3 — Client IP:** `req.ip` is already correctly populated (Express's `trust proxy` is configured if behind a reverse proxy). We consume `req.ip` as-is; we do not add or change proxy trust settings.
- **A4 — Test location:** Tests follow existing project conventions (e.g., `__tests__/` co-located, or a top-level `test/` directory). We match whatever convention is already in use.

---

**6 business rules, 7 acceptance criteria, 5 edge cases. Approve, or what should change?**
```

