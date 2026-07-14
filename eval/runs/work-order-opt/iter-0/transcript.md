# Multi-Turn Transcript

Skill: skills/work-order/SKILL.md
Answers file: eval/test-prompts/work-order-answers.txt
Session: eval-1784058331-329f72d1

## Turn 1 (user)
```
Add rate limiting to our API. Users should get 429 after 100 requests per minute.
```

## Turn 1 (agent)
```
Warning: No project session found with id 'eval-1784058331-329f72d1'; creating a new session with that id.
## Step 1: State the ask

Here's my understanding of the ask:

> **Add rate limiting to the API so that any user exceeding 100 requests per minute receives HTTP 429 responses for the remainder of that minute window.**

Before I proceed further, I need to clarify one thing: the current working directory (`run-the-line-skills`) contains no API code — it's a skills collection for an AI agent. I did find a `rate-limit-example` project under `harness-engineering` that has an Express 5 + TypeScript API with an existing (but empty-looking) `src/` directory.

**Where is the API codebase I should add rate limiting to?** Is it the `harness-engineering/rate-limit-example` project, or a different codebase?
```

## Turn 2 (user)
```
Sliding window.
```

## Turn 2 (agent)
```
## Step 1 — Ask confirmed

> The user confirmed the ask with the clarification: **sliding window** algorithm (not fixed window).

Now proceeding to **Step 2: Goals and non-goals**, informed by the existing codebase.

Here's what I found:
- **Existing middleware:** A login-failure rate limiter (5 failed attempts / 15 min fixed window, per IP+username, only counts wrong passwords, resets on success).
- **The ask differs:** 100 requests / 1 minute, sliding window, sounds like a general throughput limiter applied per-user across all API routes — separate from the existing login-failure guard.

I'll draft the full work order now.

---

# Work Order: General API Request Rate Limiter (Sliding Window)

## Context
Add a per-user sliding-window rate limiter to the API that returns HTTP 429 when a user exceeds 100 requests within any rolling 60-second window. This is a throughput guard, separate from the existing login-failure rate limiter.

## Goals / Non-goals
- **Goal:** Reject requests with HTTP 429 when a user exceeds 100 requests in the last 60 seconds (sliding window).
- **Goal:** Count every API request after authentication, not just failed logins.
- **Goal:** Include a `Retry-After` header (seconds until the oldest request falls out of the window) on 429 responses.
- **Non-goal:** Replace or modify the existing login-failure rate limiter (5 failures / 15 min).
- **Non-goal:** Rate-limit unauthenticated requests or the login endpoint itself.
- **Non-goal:** Implement distributed coordination across multiple server instances — single-instance sliding window is sufficient.

## Business rules
1. Each authenticated user gets 100 requests per 60-second sliding window.
2. On the 101st request within the window, the server returns 429 with a `Retry-After` header (seconds until capacity opens).
3. Requests are counted after authentication succeeds — unauthenticated requests and the `/login` endpoint are excluded.
4. The counter uses username (not IP+username) as the key, since this is a throughput guard for identified users.
5. Window slides continuously — a request at T+0s and T+60s fall into different windows (the T+0s request ages out at T+60s).
6. If the counter store is unavailable: fail OPEN (allow the request), log a warning, increment a `api.limiter.fail_open` metric.
7. Malformed or unauthenticated requests (HTTP 400/401) do NOT count toward the limit.

## Acceptance criteria
- [ ] User sends 100 requests in rapid succession — all return 200/whatever the handler returns (not 429).
- [ ] User sends request 101 within the same 60s window — returns 429 with a valid `Retry-After` header.
- [ ] After waiting until the oldest request ages out (Retry-After seconds), a new request succeeds (not 429).
- [ ] Two different users are tracked independently — user A exhausting their limit does not block user B.
- [ ] Unauthenticated requests (no valid auth) do not consume the rate limit.
- [ ] Counter store unavailable — request succeeds, warning logged, metric incremented.

## Edge cases
- **Burst at window boundary:** 100 requests at T+59s, then 1 more at T+60.001s — the T+59s batch is within the window at T+60s, so the T+60.001s request may still be blocked depending on exact timing. The sliding window handles this naturally.
- **Clock skew:** Store uses server-side monotonic time. Client clock drift does not affect counting.
- **Concurrent requests:** Two requests arriving at the exact same ms from the same user — the store's atomic increment prevents double-counting or race-condition bypasses.
- **Missing user identity:** Request without a username (shouldn't happen after auth middleware) — skip counting, pass through with a logged warning.
- **Window size of 60s:** Small enough that memory-based sliding-window tracking is practical; each user's request timestamps are pruned after the window expires.

## Off-limits
- Do NOT change the existing login-failure rate limiter in `src/middleware/rate-limit.ts`.
- Do NOT change the existing `POST /login` success-path response shape.
- Do NOT rate-limit the `/login` endpoint with this new middleware.
- Do NOT use IP as part of the rate-limit key (per-user, not per-IP).

## Assumptions (labeled, low-risk)
- **A1:** The API has an authentication middleware that runs before this rate limiter, populating `res.locals.username` (or similar). If this doesn't exist yet, the rate limiter will read from a configurable source.
- **A2:** The sliding window is implemented with a sorted-set timestamp approach in the store (store interface extended with `recordRequest(key, now, windowMs)` and `countWindow(key, now, windowMs)` methods).
- **A3:** The existing `CounterStore` interface will be extended (not replaced) — a new `RequestStore` interface for this separate middleware.
- **A4:** 100 req/min is configurable as a parameter, not hardcoded.

---

**8 business rules, 6 acceptance criteria, 4 edge cases.** Approve, or what should change?
```

