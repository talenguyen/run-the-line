All checks pass. Here is the summary:

---

## Task list

| ID | Task | Depends on | Status |
|----|------|-----------|--------|
| A | rate-limit-core | none | `todo` |
| B | rate-limit-middleware | A | `todo` |
| C | rate-limit-tests | B | `todo` |

**Files created:**
- `docs/tasks/A-rate-limit-core.md`
- `docs/tasks/B-rate-limit-middleware.md`
- `docs/tasks/C-rate-limit-tests.md`

---

## Dependency graph

```
A → B → C
```

- **Acyclicity:** ✓ (no cycles)
- **Every dep exists:** ✓ (B references A; C references B; both files exist)
- **No over-declared deps:** ✓ (B consumes `RateLimiter.check()` from A; C consumes middleware from B — transitively gets A)
- **Symbol-level dep coverage:** ✓ (A: `RateLimiter` + `check()`; B: `rateLimitMiddleware()` consuming A; C: tests consuming B)

---

## Reject-first

**Missing case added: Window reset behavior.** The plan defined rules 1, 2, 4 for Part A but the rule content wasn't stated. I identified that "counter increments per request" is meaningless without specifying when the counter resets. Added to Part A:

- **Business rule 3:** "The counter resets to zero at the start of each new window."
- **Acceptance criterion:** "Counter resets to zero at window boundary"
- **Edge case:** "A request exactly at the window boundary uses the new window's counter."

---

> Created 3 tasks. Ready: {A}. Blocked: {B (needs A), C (needs B)}. Reject-first added: window reset behavior (Part A, rule 3). Approve?
