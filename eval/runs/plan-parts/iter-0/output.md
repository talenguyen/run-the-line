# Implementation Plan: API Rate Limiting

## Line vs R&D
- **Line:** Both parts are well-defined — the shape is clear (Express middleware + in-memory sliding window), inputs/outputs are known, and the algorithm is specified (A2: sliding window). Proceed through spec→plan→tasks.
- **R&D:** None.

## Parts

### Part A: Rate Limiter Engine
In-memory sliding window algorithm. Tracks timestamps per key, decides allow/deny, computes Retry-After seconds. Pure logic — no HTTP, no Express, no request objects.

Covers rules: 1, 2 (counting/tracking portion), 4.
Depends on: nothing.

Acceptance:
- [ ] Recording 100 requests for a key within 60s returns `{ allowed: true }` for all 100
- [ ] Recording the 101st request for the same key within 60s returns `{ allowed: false, retryAfterSeconds: N }`
- [ ] Two different keys each get an independent 100-request quota
- [ ] A new engine instance starts with empty state (reset-on-restart by construction)
- [ ] Expired timestamps are pruned so a key that was blocked recovers after its window slides forward

### Part B: Express Rate Limit Middleware
Wires the engine into Express. Resolves the rate-limit key from the request (user ID for authenticated, IP for unauthenticated), calls the engine, sets `X-RateLimit-*` headers on all responses, and returns HTTP 429 with `Retry-After` when denied.

Covers rules: 1, 2 (key-resolution portion), 3, 5.
Depends on: A (consumes the engine's `record(key, now) => { allowed, retryAfterSeconds }` interface).

Acceptance:
- [ ] Authenticated requests are rate-limited by user ID from `req.user`
- [ ] Unauthenticated requests are rate-limited by `req.ip`
- [ ] Exceeding the limit returns HTTP 429 with a `Retry-After` header in seconds
- [ ] Successful (non-429) responses include `X-RateLimit-Limit`, `X-RateLimit-Remaining`, and `X-RateLimit-Reset` headers
- [ ] Requests missing auth headers fall back to IP-based limiting without error

## Dependency graph

```mermaid
graph LR
    A[A. Rate Limiter Engine] --> B[B. Express Middleware]
```

Text form: A → B.

## Business rule → part mapping

| Rule | Part |
|------|------|
| 1. Authenticated users: 100 req/60s | A (counting), B (key = user ID) |
| 2. Unauthenticated: 100 req/60s per IP | A (counting), B (key = IP) |
| 3. HTTP 429 + Retry-After | B |
| 4. State resets on server restart | A (in-memory store) |
| 5. Rate limit headers on all responses | B |

All 5 rules mapped. No orphan rules.

## Ready set
Start: **A**. After A merges: **B**.

---

**Counts:** 2 parts, 5 acceptance criteria per part, acyclic graph. Awaiting your confirmation.
