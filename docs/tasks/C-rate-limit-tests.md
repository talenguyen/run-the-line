---
id: C
title: Integration tests for rate limiting
depends_on: [B]
status: todo
branch: feat/rate-limit-tests
---

# Work Order: rate-limit-tests

## Business rules
1. All acceptance criteria from Parts A and B must pass under integration test.
2. Tests must exercise the full stack: request → middleware → rate limiter → response.
3. Tests must verify behavior at the window boundary and under concurrent access.

## Acceptance criteria
- [ ] Integration test: under-limit requests pass through with 200
- [ ] Integration test: at-limit request returns 429 with valid `Retry-After`
- [ ] Integration test: counter resets after window expiry and requests succeed again
- [ ] Integration test: concurrent requests stay within the defined limit
- [ ] Integration test: different keys have independent counters

## Edge cases
- A burst of N requests arriving in under 1ms where N equals the limit must not trigger false 429s on request N+1 before the window expires.
- Test clock must be controllable (fake/mock time) to test window boundaries deterministically.
- Test runner must not share rate limiter state with other tests — each test starts clean.

## Off-limits
- Do not modify Parts A or B code — only write tests.
- Do not add test-only exports to production code.
- Do not depend on external services (Redis, network calls) — use in-memory state or stubs.
