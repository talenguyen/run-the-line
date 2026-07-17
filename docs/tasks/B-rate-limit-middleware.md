---
id: B
title: HTTP middleware returning 429 on rate limit exceeded
depends_on: [A]
status: todo
branch: feat/rate-limit-middleware
---

# Work Order: rate-limit-middleware

## Business rules
1. The middleware calls the rate limiter's `check()` on every incoming request.
2. When `check()` returns `denied`, the middleware responds with HTTP 429 Too Many Requests.
3. The 429 response includes a `Retry-After` header indicating the remaining seconds in the current window.

## Acceptance criteria
- [ ] Middleware returns 429 with `Retry-After` header when limit exceeded
- [ ] Middleware passes through the request unchanged when under the limit
- [ ] Middleware identifies requests by a configurable key (e.g., IP address, API key)

## Edge cases
- A request with a missing or unidentifiable key must still be handled (allow or deny is configurable).
- The `Retry-After` value must be positive and reflect the actual remaining window time, not a hardcoded value.
- Middleware must not leak the rate limiter state across different keys.

## Off-limits
- Do not modify the rate limit core logic from Part A — consume it as-is.
- Do not add authentication, logging frameworks, or observability tooling.
- Do not write integration tests — that belongs to Part C.
