# Transcript

Model: claude-sonnet-4-20250514
Skill: skills/work-order/SKILL.md

## User
Add rate limiting to our API. Users should get 429 after 100 requests per minute.

## Agent
Let me restate the ask to confirm: You want to add rate limiting to the API so that users who exceed 100 requests per minute receive HTTP 429 (Too Many Requests) responses. Is that correct?

> Human: yes

Good. Let me search the codebase for existing middleware and rate limit patterns before asking further questions.

I found that the app uses Express.js with no existing rate limiting middleware.

A few clarifying questions — I'll ask one at a time:

1. Should the rate limit be per-user (authenticated) or per-IP address? I recommend per-IP for unauthenticated endpoints and per-user for authenticated ones, with a fallback to per-IP.

> Human: per-user for authenticated, per-IP for unauthenticated

2. Should the rate limit window be a sliding window (more accurate) or fixed window (simpler)? I recommend sliding window for accuracy.

> Human: sliding window

I have enough to draft the work order. Here it is:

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

10 rules, 5 acceptance criteria, 4 edge cases. Approve, or what should change?
