---
name: inspect
description: Review a task diff against its work order. Check each acceptance box against evidence, verify judgment calls, analyze diff shape for upstream leaks. Use when a task reaches in-review with green tests and gates.
---

## 1. Check acceptance criteria

Take each box from the task's work order. Match it to a passing test or a stated inspection check. Record evidence:

```markdown
- [x] N+1 returns 429  — test: `rate.test.ts:12`
- [ ] Retry-After present — needs verification
```

A box without evidence is a leak. Either add the test or note it as an inspection check.

## 2. Verify judgment calls

Check:
- Security boundaries — does behavior match the threat model?
- Data handling — storing or logging anything we shouldn't?
- Ambiguous spec choices — is the behavior actually what the product wants?
- Design fit — does it follow existing patterns?

## 3. Analyze diff shape

| Diff shape | Action |
|---|---|
| Many files, trivial tests | Tighten Station 1 or 2 (spec drift) |
| Large diff, no new tests | Reject — Station 2 skipped |
| Changed biome.json/tsconfig.json or deleted test | Reject — gate config tampered |
| Unexplained new dependency | Flag to human |
| Multiple approaches in one file | Split the task further |

## 4. Check for AI-specific issues

- Unexplained new dependency.
- Diff much larger than test coverage.
- CI green claimed but not verified — confirm in the CI dashboard.
- Fix touches callers instead of root cause.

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

Update the project-loop ledger. A task marked `done` may unblock others.

## Done when

- Every acceptance criterion has a test or inspection check. Show the evidence table.
- All judgment calls are verified — no security, data, or design issues.
- Diff shape has no red flags: no config tampering, no unexplained dependencies, no missing tests.
- Gates are green. Paste the command output or CI link.
- Task is merged and `status: done`. Show the merge commit.
