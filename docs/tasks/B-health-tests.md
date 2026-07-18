---
id: B
title: Health check tests
depends_on: [A]
status: todo
branch: feat/health-tests
---

# Work Order: Health Check Tests

## Business rules
All rules from Part A — verified via tests.

## Acceptance criteria
- [ ] Test verifies 200 response with valid JSON body
- [ ] Test verifies uptime is a positive integer
- [ ] Test verifies no auth header required
- [ ] Test verifies response time under 100ms

## Edge cases
- Test uptime=0 on fresh server start
- Test concurrent requests return consistent uptime

## Off-limits
- Do not modify route implementation
