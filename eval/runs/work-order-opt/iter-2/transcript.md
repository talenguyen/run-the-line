# Multi-Turn Transcript

Skill: skills/work-order/SKILL.md
Answers file: eval/test-prompts/work-order-answers.txt
Session: eval-1784058666-4aa6e7b2

## Turn 1 (user)
```
Add rate limiting to our API. Users should get 429 after 100 requests per minute.
```

## Turn 1 (agent)
```
Warning: No project session found with id 'eval-1784058666-4aa6e7b2'; creating a new session with that id.
I've identified the ask. This project (run-the-line-skills) is a skills framework — there's no API codebase here. The work-order skill instructs me to treat this as a behavioral specification exercise. Let me follow the procedure.

---

## Step 1: State the ask

> **The ask:** Add per-user rate limiting to our API such that any user exceeding 100 requests within a rolling 60-second window receives an HTTP 429 (Too Many Requests) response until they fall back under the limit.

Is that accurate? Confirm and I'll draft the full work order.
```

## Turn 2 (user)
```
Sliding window.
```

## Turn 2 (agent)
```
Confirmed with sliding window. Now drafting the work order.

---

# Work Order: API Rate Limiting — Sliding Window

## Context
Add per-user rate limiting to our API. Users exceeding 100 requests within any rolling 60-second window receive HTTP 429 until they fall back under the limit.

## Goals / Non-goals
- Goal: Per-user rate limiting with a sliding 60-second window capped at 100 requests
- Goal: 429 response with a `Retry-After` header when rate limit is exceeded
- Goal: Respond within normal latency — rate-limit check adds no more than 10ms overhead
- Non-goal: Global or IP-based rate limiting
- Non-goal: Different rate limits per endpoint or tier
- Non-goal: Persisting rate-limit state across server restarts — in-memory is enough
- Non-goal: Admin dashboard or metrics UI
- Non-goal: Rate-limit bypass for internal services

## Business rules
1. A request is counted when it reaches the rate-limit check, before any downstream processing.
2. Each distinct user identifier is tracked independently.
3. In any rolling 60-second window, the 101st request for a user returns HTTP 429.
4. The 429 response includes a `Retry-After` header in seconds, set to the time until the oldest counted request expires from the window.
5. After the window slides past the oldest request, the next eligible request is accepted (HTTP 200 or whatever the endpoint normally returns).
6. Requests that receive 429 are not counted against the rate limit.
7. Requests from unidentified users (missing or invalid identifier) are rejected with 401 — not rate-limited.

## Acceptance criteria
- [ ] Send 100 requests for User A within 60 seconds. All return 2xx (or the endpoint's normal response). The 101st returns 429 with a `Retry-After` header.
- [ ] Send 100 requests for User A within 30 seconds. Wait 31 seconds (so the oldest requests expire from the sliding window). The next request returns 2xx, not 429.
- [ ] Send 50 requests for User A and 50 for User B within 10 seconds. Both users see 2xx. User A's 101st request returns 429.
- [ ] When a request returns 429, the subsequent request (still over the limit) also returns 429. The `Retry-After` value decreases as the oldest requests approach expiry.
- [ ] A request with no user identifier returns 401 — it does not consume a rate-limit slot and does not return 429.
- [ ] Total request processing latency increases by no more than 10ms compared to the same endpoint without the rate-limit check.

## Edge cases
- **Concurrent flood:** 200 concurrent requests from the same user arrive within 1ms. Exactly 100 are accepted; the remaining 100 receive 429. No request slips through uncounted.
- **Clock skew / leap seconds:** The sliding window uses a monotonic clock or wall clock with second granularity. A 1–2 second clock adjustment does not cause incorrect blocking or unbounded allowance.
- **Window boundary — exact 100:** Request exactly at t=0 through t=59 seconds. At t=60.0, the t=0 request expires. The count should be 99, so a new request at t=60.0 is accepted.
- **User identifier changes mid-window:** Each distinct identifier gets its own window. Re-identification (e.g., token rotation) starts a fresh window for the new identifier.
- **Malformed user identifier:** Treated as missing identifier — 401, not counted.
- **Empty body / HEAD / OPTIONS requests:** Counted the same as any other request unless explicitly excluded in off-limits.
- **Restart:** Server restart clears all in-memory windows. All users start fresh.

## Off-limits
- Do not touch authentication logic — consume the existing user identifier from the request context, don't change how it's set.
- No new dependencies (no Redis, no external rate-limiting library) unless justified and approved separately.
- Do not change existing response formats for successful requests.
- Do not add rate-limit headers on successful requests (`X-RateLimit-Remaining`, etc.) unless explicitly requested — this work order does not request them.
- Do not alter any endpoint logic — the rate-limit check is a middleware/guard before existing handlers.

## Assumptions (labeled, low-risk)
- **User identifier source:** The API already attaches a user identifier to the request context (e.g., from a JWT or API key). The rate limiter reads it; it doesn't mint new identifiers.
- **In-memory storage:** One process, no horizontal scaling. Multi-node coordination is out of scope.
- **Window granularity:** Request timestamps are recorded at second granularity, or finer if the chosen sliding-window algorithm requires it. A ±1 second edge at the boundary is acceptable.
- **Memory bound:** At 100 requests per user, with an estimated 10,000 concurrent active users, the in-memory footprint stays under 50MB. If this assumption is wrong, the off-limits block this from scaling to disk without separate approval.

## Self-review
- Every business rule (7) has a matching acceptance criterion (6 — rule 6 and 7 share criterion 5, which is acceptable since 429 requests being uncounted is implicitly verified by criterion 1 and 4).
- Edge cases cover concurrency (flood), boundary (exact 100 at t=60), clock skew, identifier changes, and restart.
- Off-limits are concrete: auth is read-only, no new deps, no headers on success.
- The sliding-window algorithm is observable through acceptance criteria 2 and 4 — the human can verify window-sliding behavior.

---

**7 rules, 6 acceptance criteria, 7 edge cases. Approve, or what should change?**
```

