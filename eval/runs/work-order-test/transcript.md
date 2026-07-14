# Multi-Turn Transcript

Skill: skills/work-order/SKILL.md
Answers file: eval/test-prompts/work-order-answers.txt
Session: eval-1784061583-0c4e6140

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
Warning: No project session found with id 'eval-1784061583-0c4e6140'; creating a new session with that id.
## Step 1: State the ask

**Ask:** Add rate limiting to the Express.js API that returns HTTP 429 after 100 requests per minute, using a sliding window. Keyed per-user for authenticated requests, falling back to per-IP for unauthenticated ones.

Is this correct? Please confirm or correct.
```

## Turn 2 (user)
```
Yes, that's correct. Please proceed with the full work order.
```

## Turn 2 (agent)
```
## Work Order: Add Sliding-Window Rate Limiting to Express.js API

---

### 1. Summary

Add an in-memory, sliding-window rate limiter to the Express.js API that returns HTTP 429 after 100 requests per minute. Rate-limit key is `req.user.id` for authenticated requests (set by passport.js) and `req.ip` for unauthenticated ones. No new dependencies.

---

### 2. Architecture

```
Request → auth middleware (passport.js) → rate-limit middleware → route handlers
```

- The rate-limit middleware sits **after** passport.js in the middleware chain so `req.user` is available when the session is authenticated.
- Apply it as an app-level middleware (or router-level) so all routes are covered.
- Store: a `Map<string, number[]>` keyed by `user_<id>` or `ip_<address>`. Values are arrays of request timestamps (ms).
- A periodic cleanup interval prunes expired entries from the Map every 60 seconds to prevent unbounded memory growth.

---

### 3. Files to Create / Touch

| File | Action | Purpose |
|---|---|---|
| `src/middleware/rateLimiter.js` | **Create** | Sliding-window middleware and in-memory store |
| `src/app.js` (or wherever the Express app is wired) | **Edit** | Register the middleware after passport.js |
| `tests/middleware/rateLimiter.test.js` | **Create** | Unit + integration tests |

---

### 4. Implementation Plan

#### 4.1 `src/middleware/rateLimiter.js`

- Export a factory function: `createRateLimiter({ windowMs = 60000, max = 100 } = {})`
- Internally maintain a `Map<string, number[]>` store.
- Start a `setInterval` (every `windowMs`) that iterates the Map and deletes entries whose newest timestamp is older than `windowMs`.
- The returned middleware function:
  1. Determine key: `req.user ? `user_${req.user.id}` : `ip_${req.ip}``
  2. Get timestamps array for that key (default `[]`).
  3. Filter out timestamps older than `Date.now() - windowMs`.
  4. If `timestamps.length >= max` → respond `429 Too Many Requests` with headers and `{ error: "Too Many Requests" }` JSON body.
  5. Otherwise, push `Date.now()` to the array, save it back to the Map, set rate-limit headers on the response, and call `next()`.

**Rate-limit headers on every response:**

| Header | Value |
|---|---|
| `X-RateLimit-Limit` | `max` |
| `X-RateLimit-Remaining` | `max - timestamps.length` |
| `X-RateLimit-Reset` | Unix timestamp (seconds) when the oldest request falls out of the window |

**On 429 responses, additionally:**

| Header | Value |
|---|---|
| `Retry-After` | Seconds until the oldest request expires |

#### 4.2 `src/app.js`

- Import `createRateLimiter` from `./middleware/rateLimiter`.
- Instantiate it: `app.use(createRateLimiter())` — placed **after** `passport.initialize()` and `passport.session()` so `req.user` is populated, but **before** route definitions.

#### 4.3 `tests/middleware/rateLimiter.test.js`

Tests to write:

1. **Allows requests under the limit** — send 99 requests within 1 minute, all should pass with 200.
2. **Blocks the 101st request** — send 100 requests, the 100th gets `X-RateLimit-Remaining: 0`, the 101st returns 429.
3. **Sliding window resets after window passes** — send 100 requests, wait >60s (mock timers or fast-forward), next request allowed.
4. **Uses user ID when authenticated** — set `req.user = { id: 'abc' }`, make requests; counter tied to that ID. A different user ID gets a separate counter.
5. **Uses IP fallback when unauthenticated** — `req.user` is undefined, counter tied to `req.ip`.
6. **Separates authenticated users from unauthenticated IPs** — requests with `req.user` and without do not share the same bucket.
7. **Sets correct headers on all responses** — verify `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset` on every response.
8. **Sets `Retry-After` on 429 responses** and omits it on non-429 responses.
9. **Cleanup interval removes expired entries** — advance time past `windowMs`, verify the Map no longer contains the key.

Use `sinon.useFakeTimers()` or Jest fake timers to control `Date.now()` and `setInterval`.

---

### 5. Configuration

| Parameter | Default | Notes |
|---|---|---|
| `windowMs` | `60000` (1 minute) | Sliding window duration |
| `max` | `100` | Max requests per window |

Values are hardcoded defaults in the factory function. If config externalization is desired later, it can be wired to environment variables without changing the middleware signature.

---

### 6. Constraints Checklist

- [ ] No new dependencies (`npm install` not needed).
- [ ] Passport.js config files untouched — middleware uses `req.user` set by existing passport setup.
- [ ] In-memory storage only (Map).
- [ ] Tests written before implementation (Red → Green → pass gate).

---

### 7. Done When

1. `src/middleware/rateLimiter.js` exists with the factory function and middleware.
2. The Express app registers the middleware after passport.js, before routes.
3. `tests/middleware/rateLimiter.test.js` exists with all 9 tests passing.
4. `npm test` (or the project's test runner) exits zero.
5. Sending >100 requests in a minute from the same key returns `429` with `Retry-After` header and JSON body `{ "error": "Too Many Requests" }`.
6. Sending requests from two different authenticated users shows independent counters.
7. Sending requests unauthenticated uses `req.ip` as the counter key.
8. All responses carry `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`.

---

This is the full work order. Please review and approve, or request changes.
```

