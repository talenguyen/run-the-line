# Multi-Turn Transcript

Skill: skills/work-order/SKILL.md
Answers file: eval/test-prompts/work-order-answers.txt
Session: eval-1784204539-ae049843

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
Warning: No project session found with id 'eval-1784204539-ae049843'; creating a new session with that id.
## Step 1: State the ask

**Ask:** Add rate limiting to the Express.js API. Authenticated users get 100 requests per minute (sliding window) keyed by user ID; unauthenticated requests fall back to per-IP. Exceeded limit returns HTTP 429. Must be in-memory, no new dependencies, must not touch passport.js auth config.

Is that correct?
```

## Turn 2 (user)
```
Yes, that's correct. Please proceed with the full work order.
```

## Turn 2 (agent)
```
## Work Order: Add Sliding-Window Rate Limiting to Express.js API

---

### 1. Scope & Constraints

| Item | Detail |
|------|--------|
| Limit | 100 requests per minute per key |
| Window type | Sliding (not fixed-bucket) |
| Authenticated key | `req.user.id` |
| Unauthenticated fallback | `req.ip` |
| Exceeded response | HTTP 429 + `Retry-After` header |
| Storage | In-memory (loss on restart acceptable) |
| Dependencies | None new — vanilla Node.js only |
| Off-limits | Do not touch passport.js config or auth middleware files |

---

### 2. Design

#### 2a. Sliding-window algorithm

```
Store: Map<key, timestamp[]>

on request:
  now = Date.now()
  window = timestamps[key].filter(ts => now - ts < 60_000)
  if window.length >= 100 → reject 429
  else:
    window.push(now)
    timestamps[key] = window
    allow (call next())
```

#### 2b. Key derivation

```
key = req.user?.id ?? req.ip
```

Assumption: passport.js attaches the authenticated user at `req.user` with an `id` property after successful auth. This is standard passport behavior with `serializeUser`/`deserializeUser`.

#### 2c. Middleware placement

```
app.use(passport.initialize())     // ← don't touch
app.use(passport.session())        // ← don't touch
app.use(rateLimiter)               // ← NEW: after auth, before routes
app.use('/api', router)
```

Placing it after passport ensures `req.user` is populated. Unauthenticated requests still pass through — passport just leaves `req.user` undefined, so the fallback to `req.ip` works.

#### 2d. 429 Response format

```
HTTP/1.1 429 Too Many Requests
Retry-After: <seconds until oldest timestamp expires>
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 0
X-RateLimit-Reset: <Unix timestamp of window reset>
Content-Type: application/json

{ "error": "Too many requests. Retry after N seconds." }
```

#### 2e. Memory cleanup

A `setInterval` every 60 seconds walks the Map and removes keys whose timestamps are all stale (> 60s old, or empty array). This prevents unbounded memory growth from one-hit-wonder IPs.

---

### 3. Implementation Tasks

| # | Task | Files | Estimate |
|---|------|-------|----------|
| 1 | Create `src/middleware/rateLimiter.js` | New file | 30 min |
| 2 | Register middleware in app bootstrap (`app.js` or `index.js`) | 1 file, ~3 lines | 5 min |
| 3 | Write unit tests for the rate limiter | New test file | 30 min |
| 4 | Write integration test: 101 rapid requests → 429 | Existing test suite | 20 min |
| 5 | Manual smoke test (curl loop) | — | 10 min |

**Task 1 detail — `src/middleware/rateLimiter.js`:**

```
- Export a factory: function createRateLimiter({ windowMs = 60_000, max = 100 }) → middleware fn
- Internal Map<string, number[]> for timestamps
- Middleware fn: derive key, apply sliding window, pass or reject
- Reject helper: sets 429 + headers + JSON body, does NOT call next()
- setInterval cleanup every 60s
```

**Task 2 detail — registration:**

In the file where `app.use(passport.session())` is called, add one line immediately after:

```
app.use(require('./middleware/rateLimiter')())
```

**Task 3 detail — unit tests:**

- Authenticated user with 100 requests passes, 101st gets 429
- Unauthenticated (no user) uses IP
- Different users/IPs have independent counters
- Window slides: burst of 50, wait 61s, another burst of 50 passes
- Headers present on 429 response
- Cleanup removes stale entries

**Task 4 detail — integration test:**

Use supertest. Send 101 authenticated requests rapidly. Assert:
- First 100 return 2xx (or whatever the route returns)
- 101st returns 429
- Response body has error message
- `Retry-After` header is present

---

### 4. Edge Cases Covered

| Case | Handling |
|------|----------|
| `req.ip` is undefined | Fallback to `'anonymous'` string so it doesn't crash |
| `req.user` exists but has no `.id` | Fallback to IP |
| Server restart | All counters reset to zero (acceptable by spec) |
| Clock changes | `Date.now()` is monotonic within a process; NTP skew not an issue |
| Burst exactly at window boundary | Sliding window handles this — no double-counting across fixed buckets |

---

### 5. Done When

- [ ] A `rateLimiter.js` middleware file exists at `src/middleware/rateLimiter.js`
- [ ] It is registered in the app bootstrap immediately after passport middleware
- [ ] No new npm dependencies appear in `package.json`
- [ ] No passport.js config files were modified
- [ ] `curl -H "Authorization: Bearer <token>" http://localhost:<port>/api/endpoint` 101 times: first 100 succeed, 101st returns `429` with `Retry-After` header
- [ ] Same test without auth token: 429 after 100 from same IP
- [ ] Different user token resets the counter independently
- [ ] Unit tests pass: `npm test -- --testPathPattern rateLimiter`
- [ ] Existing test suite still passes (no regressions)

---

**Awaiting approval before proceeding to implementation.**
```

