---
name: inspect
description: Review a task diff against its work order. Check each acceptance box against evidence, verify judgment calls, analyze diff shape for upstream leaks. Use when a task reaches in-review with green tests and gates.
---

## Guardrails

- Never merge without confirming green gates in the CI dashboard.
- Reject any diff that tampers with config files or deletes tests.
- Never skip the diff shape analysis — config tampering and unexplained dependencies are automatic rejects.

## 1. Check acceptance criteria

Read each acceptance criterion from the task file. Cross-reference with `docs/work-order.md` for full business-rules context. Verify each criterion against a passing test or inspection check. Record the evidence:

```markdown
- [x] N+1 returns 429  — test: `rate.test.ts:12`
- [ ] Retry-After present — needs verification
```

A box without evidence is a leak. Add the test or note it as an inspection check.

## 2. Review dimensions

Check each dimension against the diff. Flag issues with severity:
- 🔴 **Critical** — must fix before merge.
- 🟡 **Suggestion** — consider, but don't block.

### Security
- Secrets or credentials in code.
  - ❌ `const key = "sk-..."` — hardcoded secret.
  - ✅ `const key = process.env.API_KEY` — from environment.
- Missing authentication or authorization checks.
  - ❌ Endpoint has no auth middleware, no role check.
  - ✅ `if (!req.user) return 403` before sensitive operation.
- SQL injection, XSS, path traversal.
  - ❌ `db.query("SELECT * FROM users WHERE id = '" + id + "'")`
  - ✅ Parameterized query: `db.query('SELECT * FROM users WHERE id = $1', [id])`
- Insecure deserialization or unsafe input handling.
- Sensitive data logged or stored in plaintext.
  - ❌ `console.log('User:', { email, password })`
  - ✅ `console.log('User:', { email })` — redact sensitive fields.

### Correctness
- Missing edge cases (null, empty input, overflow, boundary).
- Race conditions or concurrency gaps.
- Error handling — are failures propagated correctly?
- Type safety — any `any` or unsafe casts without guards?

### Performance
- N+1 queries or unbounded loops in hot paths.
- Missing indexes on new query patterns.
- Unnecessary allocations or resource leaks.

### Maintainability
- Naming clarity — do names describe what they do?
- Single responsibility — does each function/class do one thing?
- Duplication — is the same logic copied instead of shared?
- Test coverage — do tests cover the change and edge cases?

## 3. Analyze diff shape

| Diff shape | Action |
|---|---|
| Many files, trivial tests | Tighten Station 1 or 2 (spec drift) |
| Large diff, no new tests | Reject — Station 2 skipped |
| Changed biome.json/tsconfig.json or deleted test | Reject — gate config tampered |
| Unexplained new dependency | Flag to human |
| Multiple approaches in one file | Split the task further |
| Fix touches callers instead of root cause | Reject — ask for root-cause fix |
| Implementation differs from work order | Request Changes — update work order to match |
| Implementation differs from plan (different dependency, module boundary, or approach than plan-parts) | Request Changes — update plan & ADR to match, or revert code to planned approach |

## 4. Sync documentation

If the implementation changed the design or behavior from the original work order:
- Update the work order file to match the implemented behavior.
- Update the task file if acceptance criteria changed.
- Note the change in the review verdict so the human can verify.

If the implementation diverged from the plan or architecture decisions:
- Update the implementation plan (plan-parts output) to match the actual design.
- Update or add architecture decisions if the approach changed.
- If a new approach was taken without an AD, add one: what was chosen, alternative, why rejected.

If the suggestion is a refactor (naming, duplication, structure), create a refactor task in the task list instead of blocking the merge. Set `depends_on: [<current-task>]`.

Do not approve a diff that contradicts the work order or plan without updating them first. The plan and ADR must reflect the code that is merged — stale docs are a defect.

## 5. Output format

Use this exact template:

```markdown
## Code Review: <task-id> — <title>

### Summary
<1–2 sentences on what changed and overall quality>

### Critical Issues
| # | File | Issue | Dimension |
|---|------|-------|-----------|
| 1 | <file> | <description> | Security |

### Suggestions
| # | File | Suggestion | Dimension |
|---|------|------------|-----------|
| 1 | <file> | <description> | Performance |

### What Looks Good
- <positive observations>

### Plan & ADR Sync
- [ ] Implementation matches plan-parts dependency graph — no divergence.
- [ ] Architecture decisions still reflect the implemented approach — no stale ADs.
- [ ] If diverged: plan updated, ADs updated or added. Note changes:

### AC Verification
- [x] <criterion> — test: <file:line>
- [ ] <criterion> — needs verification

### Verdict
- [ ] Approve — no critical issues, ready to merge.
- [ ] Request Changes — critical issues must be fixed.
- [ ] Needs Discussion — ambiguous spec or design choice.
```

## 6. Route the verdict

| Verdict | What happens next |
|---|---|
| **Approve** | Merge. Set `status: done`. |
| **Request Changes — logic bug** | Route back to run-task. Fix in the TDD cycle on the same branch. |
| **Request Changes — missing spec** | Route back to work-order. Add the missing rule or edge case. Re-plan if scope changed. |
| **Request Changes — wrong design** | Route back to plan-parts. Update the plan. Recreate affected tasks. |
| **Request Changes — spec drift** | Update the work order to match implementation. Then approve. |
| **Needs Discussion** | Pause. Surface the ambiguous spec or design choice to the human. |

## 7. Merge

### GitHub PR

1. Confirm CI is green in the dashboard; do not assume.
2. Read the PR body against `reference/pr-body.md` template.
3. If all boxes checked and judgment calls approved: merge, close the issue, set `status: done`.

### Local branch

1. Run gates: `npx @biomejs/biome check ./src && npx tsc --noEmit && npx vitest run`. Do not skip this.
2. Review the diff against the work order.
3. Merge: `git switch main && git merge --no-ff <branch>`.
4. Set `status: done`.

## After merge

Update the project-loop ledger. When a task reaches `done`, check if it unblocks others and update the ready set.

## Done when

- Every acceptance criterion is matched to a test or inspection check. Show the evidence table.
- All four review dimensions (Security, Correctness, Performance, Maintainability) are checked.
- Critical issues are flagged with file and line references.
- Diff shape analysis found no config tampering, unexplained dependencies, or missing tests.
- **Plan & ADR sync:** Implementation matches plan-parts dependency graph and architecture decisions. If diverged, plan and ADR are updated. Paste the sync check.
- Gates are green. Paste the command output or CI link.
- Verdict is set: Approve, Request Changes, or Needs Discussion.
- If implementation diverged from work order, the work order and task file are updated to match.
