# Implementation Plan: API Rate Limiting

## Line vs R&D
- Line: rate-limit-core, rate-limit-middleware, rate-limit-tests
- R&D: none

## Parts

### Part A: rate-limit-core
Covers rules: BR-1, BR-2, BR-4.
Line diff estimate: ~80 lines.
Depends on: nothing.
Acceptance:
- [ ] Rate limit counter increments per request within window
- [ ] Counter resets at window boundary
- [ ] Over limit returns false for requests exceeding max

### Part B: rate-limit-middleware
Covers rules: BR-3, BR-5.
Line diff estimate: ~60 lines.
Depends on: A.
Acceptance:
- [ ] Middleware returns HTTP 429 when limit exceeded
- [ ] Middleware passes through when under limit

### Part C: rate-limit-tests
Covers rules: BR-1, BR-2, BR-3, BR-4, BR-5.
Line diff estimate: ~100 lines.
Depends on: B.
Acceptance:
- [ ] Integration tests pass for all acceptance criteria

## Dependency graph
```mermaid
graph LR
    A[rate-limit-core] --> B[rate-limit-middleware] --> C[rate-limit-tests]
```

Text form: A → B → C.

## Ready set
Start: {A}. After A merges: {B}. After B merges: {C}.
