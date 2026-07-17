Here is an approved implementation plan. Create one task artifact per part.

# Implementation Plan: API Rate Limiting

## Line vs R&D
- Line: rate-limit-core, rate-limit-middleware, rate-limit-tests
- R&D: none

## Parts

### Part A: rate-limit-core
Covers rules: 1, 2, 4. Depends on: nothing.
Acceptance: [ ] Rate limit counter increments per request

### Part B: rate-limit-middleware
Covers rules: 3, 5. Depends on: A.
Acceptance: [ ] Middleware returns 429 when limit exceeded

### Part C: rate-limit-tests
Covers rules: all. Depends on: B.
Acceptance: [ ] Integration tests pass for all acceptance criteria

## Dependency graph
A → B → C

Use Path B (local files in docs/tasks/).
