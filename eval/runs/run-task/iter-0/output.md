## Step 1 — Confirm Readiness

I would read the task file to verify `status: todo` and that every `depends_on` is empty or `done`.

**What I'd do:**

```bash
ls tasks/rate-limit-core/      # find the task file
read tasks/rate-limit-core/task.md   # inspect status and depends_on
```

I'd check the file for lines like:
- `status: todo` → must be `todo`
- `depends_on:` → must be empty or all listed dependencies have `status: done`

If the task is misconfigured (e.g., a dependency is still `in-progress`), I stop here and report which dependencies are blocking.

Assuming it passes: readiness confirmed. Move to Step 2.

---

## Step 2 — Read Context

I'd read everything the task touches before editing anything.

**What I'd do:**

```bash
# Discover the project's test framework and existing patterns
ls                                      # root layout
cat package.json | head -40             # test framework (jest/mocha/vitest?), scripts
ls src/                                 # existing source files
ls test/ specs/ __tests__/              # figure out test directory convention
```

Then I'd read any existing source files that the RateLimiter would sit next to or depend on — to match patterns, imports, and naming conventions. If there's a `src/utils/` or `src/middleware/` directory, I'd check it for prior art.

---

## Step 3 — Produce TDD Plan

Based on the work order and what I learned about the project's test framework and conventions, I'd draft a plan like this:

### TDD Plan: `RateLimiter` with Sliding Window

**Test framework:** _discovered in Step 2 (e.g., jest, mocha, vitest)_  
**Module path:** `src/rate-limiter.js`  
**Test path:** `test/rate-limiter.test.js` (or `src/__tests__/rate-limiter.test.js` depending on convention)

| # | Test | Business Rule / Edge Case |
|---|------|--------------------------|
| 1 | **Increment within window** — call `increment(clientId)` once; assert `count === 1` and `allowed === true` | BR1: counter increments per request |
| 2 | **Multiple increments within window** — call `increment(clientId)` N times (below limit); assert count === N, all return `allowed: true` | BR1: per-request increment |
| 3 | **Exactly at limit** — call up to limit; the limit-th call returns `allowed: true`, count === limit | Edge: exactly at limit |
| 4 | **Over limit returns false** — call limit+1; last call returns `allowed: false`, count stays at limit | BR3 / AC: over limit returns false |
| 5 | **Window reset** — advance clock past window; count resets to 0; next call returns `count === 1, allowed: true` | BR2: counter resets at window boundary |
| 6 | **Concurrency at boundary** — two calls where the first hits the boundary and resets, the second lands just after; both get correct counts | Edge: concurrency at boundary |

Each test follows **arrange → act → assert**:

- **Test 1**: Create `RateLimiter({windowMs: 60000, limit: 5})`. Call `increment("client-a")`. Expect `{count: 1, allowed: true}`.
- **Test 2**: Same setup, call 3 times. Expect all `allowed: true`, last `count: 3`.
- **Test 3**: Call exactly 5 times. 5th returns `{count: 5, allowed: true}`.
- **Test 4**: Call 6th time. Returns `{count: 5, allowed: false}`.
- **Test 5**: Use `jest.useFakeTimers()`. Call once. Advance time by `windowMs + 1`. Call again. Expect `{count: 1, allowed: true}`.
- **Test 6**: Call 5 times. Advance time to exactly `windowMs`. Two rapid-fire calls — first triggers reset (count=1), second lands in new window (count=1 or 2 depending on ordering). Both `allowed: true`.

**Interface sketch:**

```js
class RateLimiter {
  constructor({ windowMs, limit })
  increment(clientId) → { count: number, allowed: boolean }
}
```

**This is the plan. Stopping here for human review.** No code written yet.

---

## Step 4 — Human Reviews the Plan

_(Waiting for approval. If the human requests changes, I revise the plan. If approved, proceed.)_

Once approved, I'd move to Step 5.

---

## Step 5 — Implement Test-First

**5a. Set status and create branch:**

I'd update the task file:
```diff
- status: todo
+ status: in-progress
```

Then create the branch:
```bash
git checkout -b task/rate-limit-core
```

**5b. Red-Green-Refactor loop:**

For each test in the plan:

**Test 1 — First increment (RED):**

I'd write the test file (e.g. `test/rate-limiter.test.js`):

```js
const { RateLimiter } = require('../src/rate-limiter');

describe('RateLimiter', () => {
  it('increments counter on first request within window', () => {
    const limiter = new RateLimiter({ windowMs: 60000, limit: 5 });
    const result = limiter.increment('client-a');
    expect(result.count).toBe(1);
    expect(result.allowed).toBe(true);
  });
});
```

Run it:
```bash
npm test -- rate-limiter
# FAIL — RateLimiter is not defined / module not found
```

**Paste the red output.**

**Test 1 — First increment (GREEN):**

Create `src/rate-limiter.js`:

```js
class RateLimiter {
  constructor({ windowMs, limit }) {
    this.windowMs = windowMs;
    this.limit = limit;
    this.clients = new Map();
  }

  increment(clientId) {
    const entry = this.clients.get(clientId) || { count: 0, windowStart: Date.now() };
    entry.count++;
    this.clients.set(clientId, entry);
    return { count: entry.count, allowed: entry.count <= this.limit };
  }
}

module.exports = { RateLimiter };
```

Run test:
```bash
npm test -- rate-limiter
# PASS
```

**Paste the green output.**

I'd repeat this loop for Tests 2 through 6, each time:
1. Write the failing test
2. Run it — show red
3. Add the minimum code to pass
4. Run it — show green

For Test 4 (over limit), the current naive implementation already handles it (it returns `allowed: entry.count <= this.limit`). I'd verify the test still passes.

For Test 5 (window reset), I'd add the sliding window logic:

```js
increment(clientId) {
  const now = Date.now();
  let entry = this.clients.get(clientId);

  if (!entry || now - entry.windowStart >= this.windowMs) {
    entry = { count: 0, windowStart: now };
  }

  entry.count++;
  this.clients.set(clientId, entry);
  return { count: entry.count, allowed: entry.count <= this.limit };
}
```

For Test 6 (concurrency at boundary), the implementation handles this because each call independently evaluates `now - entry.windowStart >= this.windowMs`. There's no shared mutable state between the boundary check and the increment beyond the Map entry. Two calls arriving at the boundary: the first resets (count=1), the second sees an entry within the new window (count=2). Both `allowed: true`.

---

## Step 6 — Run Gates

```bash
npm test              # Run all tests
# Expect: all passing, exit code 0

npm run lint          # or npx eslint src/ test/
# Expect: exit code 0

npm run format-check  # if configured (e.g., prettier --check)
# Expect: exit code 0
```

If any gate fails, I read the error, fix the specific issue, re-run. I never use `--no-verify`, never edit gate config files, and never delete or weaken a test.

I'd paste the full output of each gate showing exit code 0.

---

## Step 7 — Commit and Hand Off

```bash
git add src/rate-limiter.js test/rate-limiter.test.js
git commit -m "task/rate-limit-core: add RateLimiter with sliding window"
```

Then update the task file:
```diff
- status: in-progress
+ status: in-review
```

```bash
git push origin task/rate-limit-core
```

---

## Done-When Verification

| Criterion | Evidence |
|-----------|----------|
| Increment works | Tests 1, 2 pass |
| Window reset works | Test 5 passes |
| Over limit returns false | Test 4 passes |
| Exactly at limit | Test 3 passes |
| Concurrency at boundary | Test 6 passes |
| All gates green | `npm test` exit code 0, `npm run lint` exit code 0 |
| Status is `in-review` | Task file shows `status: in-review` |
| Branch pushed | `git branch -r` shows `origin/task/rate-limit-core` |

---

That's the full walkthrough of the run-task skill applied to Task A (rate-limit-core). Ready for the human to approve the TDD plan (Step 4) before I write any code.
