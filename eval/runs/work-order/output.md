# Work Order: API Rate Limiting

## Context
Add rate limiting to the API so users exceeding 100 requests per minute receive HTTP 429 responses.

## Goals / Non-goals
- Goal: Rate limit API endpoints at 100 req/min per user/IP
- Goal: Return HTTP 429 with Retry-After header when limit exceeded
- Non-goal: Do NOT implement per-endpoint rate limits (global only)
- Non-goal: Do NOT persist rate limit state across server restarts

## Business rules
1. Authenticated users are limited to 100 requests per rolling 60-second window
2. Unauthenticated requests are limited to 100 requests per rolling 60-second window per IP
3. When limit is exceeded, return HTTP 429 with a Retry-After header
4. Rate limit state resets on server restart
5. Rate limit headers are included on all responses (X-RateLimit-Limit, X-RateLimit-Remaining, X-RateLimit-Reset)

## Acceptance criteria
- [ ] Sending 101 requests within 60 seconds returns 429 on the 101st
- [ ] Sending 100 requests within 60 seconds all succeed
- [ ] Response includes Retry-After header when 429 is returned
- [ ] Rate limit resets after server restart
- [ ] Two different users each get their own 100-request quota

## Edge cases
- Concurrency: two requests arriving at the exact same millisecond when only 1 quota remains
- Boundary: exactly 100 requests at exactly 60 seconds
- Missing input: requests without auth headers (should fall back to IP-based)
- Clock skew: server clock adjustment during rate limit window

## Off-limits
- Do NOT modify auth middleware (passport.js config)
- Do NOT add new dependencies without approval (use existing redis if available, in-memory otherwise)
- Do NOT change existing response format for non-rate-limited requests

## Assumptions (labeled, low-risk)
- In-memory store is acceptable for now (A1: lost on restart, which is a stated non-goal)
- Sliding window algorithm is preferred (A2: more accurate, slightly more complex)
