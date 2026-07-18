---
id: A
title: Health check route endpoint
depends_on: []
status: todo
branch: feat/health-route
---

# Work Order: Health Check Route

## Business rules
1. GET /health returns HTTP 200 with JSON body { status: "ok", uptime: <seconds> }
2. Server returns 200 even if database is disconnected
3. Endpoint does not require authentication
4. Response time under 10ms

## Acceptance criteria
- [ ] curl /health returns 200 and JSON with status: "ok"
- [ ] JSON contains uptime field as positive integer
- [ ] Endpoint works without auth header
- [ ] No route conflict — errors if /health already exists

## Edge cases
- Server just started (uptime=0) — still returns 200
- Concurrent requests — each returns correct uptime at call time
- Route conflict — if /health exists, error instead of override

## Off-limits
- Do not modify passport.js auth config
- Do not add new dependencies
- Do not modify existing routes
