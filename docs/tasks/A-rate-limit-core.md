---
id: A
title: Rate limit counter core logic
depends_on: []
status: todo
branch: feat/rate-limit-core
---

# Work Order: rate-limit-core

## Business rules
1. Each request increments the rate limit counter by one.
2. The counter is scoped to a rate limit window (e.g., per minute, per hour).
3. The counter resets to zero at the start of each new window.
4. The rate limit check returns `allowed` when the count is below the max and `denied` when at or above the max.

## Acceptance criteria
- [ ] Rate limit counter increments per request within a window
- [ ] Counter resets to zero at window boundary
- [ ] `check()` returns `allowed` when under limit
- [ ] `check()` returns `denied` when at or above limit

## Edge cases
- A request exactly at the window boundary uses the new window's counter (not the old one).
- Concurrent requests arriving simultaneously must not double-count or drop increments.
- Counter must not go below zero or overflow on long-running windows.

## Off-limits
- Do not implement HTTP middleware, response headers, or status codes — that belongs to Part B.
- Do not wire into any framework or router.
- Do not add persistent storage (Redis, DB) — in-memory is acceptable for now.
