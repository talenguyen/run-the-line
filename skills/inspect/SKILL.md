---
name: inspect
description: Review a task diff against its work order. Check each acceptance box against evidence, verify judgment calls, analyze diff shape for upstream leaks. Use when a task reaches in-review with green tests and gates.
---

## Guardrails

- Never merge without confirming green gates in the CI dashboard.
- Reject any diff that tampers with config files or deletes tests.
- Never skip the diff shape analysis — config tampering and unexplained dependencies are automatic rejects.

## 1. Check acceptance criteria

Read each acceptance criterion from the task's work order. Verify it against a passing test or inspection check. Record the evidence:

```markdown
- [x] N+1 returns 429  — test: `rate.test.ts:12`
- [ ] Retry-After present — needs verification
```

A box without evidence is a leak. Add the test or note it as an inspection check.

## 2. Verify judgment calls

- Verify security boundaries match the threat model.
- Check data handling — reject any storage or logging of sensitive data.
- Resolve ambiguous spec choices against product intent.
- Confirm design follows existing patterns.

## 3. Analyze diff shape

| Diff shape | Action |
|---|---|
| Many files, trivial tests | Tighten Station 1 or 2 (spec drift) |
| Large diff, no new tests | Reject — Station 2 skipped |
| Changed biome.json/tsconfig.json or deleted test | Reject — gate config tampered |
| Unexplained new dependency | Flag to human |
| Multiple approaches in one file | Split the task further |

## 4. Check for AI-specific issues

- Flag any unexplained new dependency.
- Reject diffs much larger than test coverage.
- Verify CI green in the dashboard — do not claim it without checking.
- Reject fixes that touch callers instead of the root cause.

## 5. Merge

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

- Match every acceptance criterion to a test or inspection check. Show the evidence table.
- Verify all judgment calls. Confirm no security, data, or design issues remain.
- Scan the diff shape. Reject config tampering, unexplained dependencies, and missing tests.
- Run gates and paste the command output or CI link showing green.
- Merge the task and set `status: done`. Show the merge commit.
