# Agent Guide

Start at `skills/setup-line/SKILL.md`. Each skill chains to the next.

## Rules

1. **Every sentence must answer "what should I do?"** If it doesn't, delete it.
2. **No philosophy, metaphors, or reasoning.**
3. **Don't explain what the model already knows.** Skip explanations of git, TDD, PRs, hooks.
4. **No meta-commentary about files.**
5. **Actions only.** Do X. Never "consider doing X" or "you might want to X".
6. **One home per concept.** If it's stated elsewhere, point there — don't repeat it.
7. **Reference files for templates, examples, and configs.** SKILL.md files are routers — they direct to detail, don't inline it.
8. **Constraints before explanations.**
9. **Before adding content, re-read the whole file and prune.** Never just append.

<!-- run-the-line:start -->
## Constraints

1. **Tests first.** Write a failing test before implementation.
2. **Never bypass hooks.** No `--no-verify`. Fix the code, not the config.
3. **Never edit gate config or delete/weaken a test to pass.** If a config change is needed, stop, propose it separately with a reason, and wait for approval.
4. **Stop for human approval at two checkpoints:** after drafting the work order, and after creating the task list. Do not proceed past either until the human approves.
5. **Isolate before unattended runs.** Throwaway branch, no prod credentials, cost ceiling. Run `skills/setup-line/SKILL.md` to verify.
6. **Read code before editing.**
7. **Show evidence.** Paste command output. Don't claim a check passed without showing it.

## When a gate fails

1. Read the error.
2. Fix that specific issue.
3. Re-run the same gate.
4. Proceed only when green.
<!-- run-the-line:end -->

<!-- project-profile:start -->
<!-- Run skills/setup-line/SKILL.md to fill this in. -->

**Detected stack:** _unset_
**Baseline owner:** _unset_

**Isolation checklist:**
- [ ] Agent runs on a throwaway branch, worktree, or container — not the only checkout
- [ ] No direct production database or deploy credentials reachable from the agent's environment
- [ ] Long-running work has a cost ceiling
<!-- project-profile:end -->
