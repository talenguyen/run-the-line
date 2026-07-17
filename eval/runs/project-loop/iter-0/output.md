Good. I have all three task files and all three skill files. Let me now simulate the full project-loop orchestration.

---

# Project Loop — Simulated Orchestration

## Round 1

### Step 1: Sync stale statuses

No task has `status: in-review`. Nothing to sync.

### Step 2: Compute the ready set

```
Ready:   {A}
Blocked: {B (needs A), C (needs B)}
```

- **A** — `status: todo`, `depends_on: []` → all deps trivially satisfied → **READY**
- **B** — `status: todo`, `depends_on: [A]` → A is `todo`, not `done` → **BLOCKED**
- **C** — `status: todo`, `depends_on: [B]` → B is `todo`, not `done` → **BLOCKED**

### Step 3: Pick the next task

Only one ready: **A: rate-limit-core**.

### Step 4: Run the task (simulated)

Load `skills/run-task/SKILL.md`. The run-task workflow for A:

| Phase | Action |
|-------|--------|
| **0. Clean room** | Spin up fresh context. Seed with only `docs/tasks/A-rate-limit-core.md`. |
| **1. Confirm readiness** | Verify `status: todo`, `depends_on: []` satisfied — confirmed. |
| **2. Read context** | Read existing source tree to understand patterns. Discover language/runtime, existing modules. |
| **3. TDD plan** | Write checklist mapping each business rule + acceptance criterion + edge case to a test→behavior pair:<br>1. Test: `increment` adds 1 to counter for given key+window → `counter.increment(key, window) === 1`<br>2. Test: counter resets to 0 at new window → `counter.increment(key, oldWindow); counter.increment(key, newWindow)` gives 1<br>3. Test: `check()` returns `allowed` when count < max → `limiter.check(key)` → `{allowed: true}`<br>4. Test: `check()` returns `denied` when count >= max → exhaust limit, `limiter.check(key)` → `{allowed: false}`<br>5. Test: window boundary — request lands in new window, uses new counter → timed test<br>6. Test: concurrent increments don't drop or double-count → parallel `increment` calls sum correctly<br>7. Test: counter never goes negative on underflow |
| **4. Human rejects once** | Present plan. Human must find ≥1 missing case. Revise. Get approval. |
| **5. Implement test-first** | `status: in-progress`. Create branch `task/A-rate-limit-core`. Write failing test → red. Write code → green. Repeat for all 7 tests. |
| **6. Run gates** | `npx biome check ./src && npx tsc --noEmit && npx vitest run` — all green. |
| **7. Commit** | `git commit -m "feat(A): rate limit counter core"`. Set `status: in-review`. Push branch. |

### Step 5: Inspect and merge (simulated)

Load `skills/inspect/SKILL.md`:

| Check | Result |
|-------|--------|
| **Acceptance criteria** | All 4 boxes matched to tests: increment test, reset test, `allowed` test, `denied` test |
| **Judgment calls** | In-memory only — no data leakage. Concurrent counter uses atomic increment — safe. |
| **Diff shape** | Small diff, 1-2 files, tests present. No config tampering. No new dependencies. |
| **Gates** | `biome check`, `tsc`, `vitest` — all green. |

Merge: `git switch main && git merge --no-ff task/A-rate-limit-core`. Set `status: done`.

### Updated ledger:

```text
A  done       feat/rate-limit-core         merged
B  todo       —                            waiting on A
C  todo       —                            waiting on B
```

---

## Round 2

### Step 1: Sync stale statuses

No tasks in `in-review`. Nothing to sync.

### Step 2: Compute the ready set

```
Ready:   {B}
Blocked: {C (needs B)}
```

- **A** — `status: done` → not a candidate
- **B** — `status: todo`, `depends_on: [A]` → A is `done` → **READY**
- **C** — `status: todo`, `depends_on: [B]` → B is `todo` → **BLOCKED**

### Step 3: Pick the next task

Only one ready: **B: rate-limit-middleware**.

### Step 4: Run the task (simulated)

Load `skills/run-task/SKILL.md`. Clean-room context seeded with `docs/tasks/B-rate-limit-middleware.md`:

| Phase | Action |
|-------|--------|
| **0. Clean room** | Fresh context. Only task B + code from A. |
| **1. Confirm** | `status: todo`, A is `done`. |
| **2. Read context** | Read the rate-limit-core API (`increment`, `check`, `reset`) produced by A. Do not modify it. |
| **3. TDD plan** | 1. Test: middleware calls `check()` on each request<br>2. Test: `denied` → responds HTTP 429<br>3. Test: 429 includes `Retry-After` header with remaining window seconds<br>4. Test: `allowed` → passes through request unchanged (200)<br>5. Test: configurable key extraction (IP, API key header)<br>6. Test: missing/unidentifiable key → configurable allow/deny<br>7. Test: `Retry-After` is positive and dynamic (not hardcoded)<br>8. Test: different keys have independent counters (no state leak) |
| **4. Human rejects once** | Present plan. Revise. Approve. |
| **5. Implement test-first** | `status: in-progress`. Branch `task/B-rate-limit-middleware`. Red → green cycle for each test. |
| **6. Run gates** | All green. |
| **7. Commit** | `git commit -m "feat(B): HTTP middleware with 429 and Retry-After"`. `status: in-review`. Push. |

### Step 5: Inspect and merge (simulated)

| Check | Result |
|-------|--------|
| **Acceptance criteria** | 3 boxes matched: 429 test, pass-through test, configurable-key test |
| **Judgment calls** | Middleware consumes core via its public API — no internal coupling. Retry-After computed from actual window, not hardcoded. |
| **Diff shape** | Small diff (middleware file + tests). No config changes. No new dependencies beyond what core already uses. |
| **Gates** | All green. |

Merge. Set `status: done`.

### Updated ledger:

```text
A  done       feat/rate-limit-core         merged
B  done       feat/rate-limit-middleware    merged
C  todo       —                            waiting on B
```

---

## Round 3

### Step 1: Sync stale statuses

None.

### Step 2: Compute the ready set

```
Ready:   {C}
Blocked: {}
```

- **A** — `done`
- **B** — `done`
- **C** — `status: todo`, `depends_on: [B]` → B is `done` → **READY**

### Step 3: Pick the next task

**C: rate-limit-tests**.

### Step 4: Run the task (simulated)

Load `skills/run-task/SKILL.md`. Clean-room context seeded with `docs/tasks/C-rate-limit-tests.md`:

| Phase | Action |
|-------|--------|
| **0. Clean room** | Fresh context. Only task C + full stack code from A and B. |
| **1. Confirm** | `status: todo`, B is `done`. |
| **2. Read context** | Read both core and middleware. Identify test framework. Do not modify production code. |
| **3. TDD plan** | 1. Integration test: under-limit → 200 pass-through<br>2. Integration test: at-limit → 429 with valid `Retry-After`<br>3. Integration test: counter resets after window expiry → requests succeed again<br>4. Integration test: concurrent burst of N (N = limit) → no false 429s<br>5. Integration test: different keys → independent counters<br>6. Use fake/mock time for deterministic window-boundary tests<br>7. Ensure test isolation — each test starts with clean state |
| **4. Human rejects once** | Present plan. Revise. Approve. |
| **5. Implement test-first** | `status: in-progress`. Branch `task/C-rate-limit-tests`. Write integration tests only — no production code changes. Red (missing behavior) → confirm stack already satisfies → green. |
| **6. Run gates** | All green. |
| **7. Commit** | `git commit -m "test(C): integration tests for rate limiting"`. `status: in-review`. Push. |

### Step 5: Inspect and merge (simulated)

| Check | Result |
|-------|--------|
| **Acceptance criteria** | 5 boxes matched: 200 test, 429+Retry-After test, window-reset test, concurrent test, independent-keys test |
| **Judgment calls** | Fake time used (no `setTimeout` races). Test isolation enforced via fresh limiter per test. No external dependencies. |
| **Diff shape** | Only test files. No production code touched. No config tampering. No new dependencies. |
| **Gates** | All green. |

Merge. Set `status: done`.

### Updated ledger:

```text
A  done       feat/rate-limit-core         merged
B  done       feat/rate-limit-middleware    merged
C  done       feat/rate-limit-tests         merged
```

---

## Round 4

### Step 1: Sync stale statuses

None in `in-review`.

### Step 2: Compute the ready set

```
Ready:   {}
Blocked: {}
```

All tasks are `done`. Ready set is empty. Nothing is `in-progress` or `in-review`.

**All tasks are done. Stop.**

---

## Final Ledger

```text
A  done       feat/rate-limit-core         merged
B  done       feat/rate-limit-middleware    merged
C  done       feat/rate-limit-tests         merged
```

| Criterion | Status |
|-----------|--------|
| Every task has `status: done` | ✅ A, B, C all `done` |
| Ready set empty, nothing `in-progress`/`in-review` | ✅ |
| Ledger updated after every status change | ✅ (3 rounds, 3 updates) |

**The line is clean.** All three tasks completed in dependency order: core → middleware → integration tests.
