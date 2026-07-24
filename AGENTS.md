# Agent Guide

Start at `setup-line`. Each skill chains to the next.

## Rules

1. **Every sentence must be an action.** Do X. Never "consider doing X", "you might want to X", or ask rhetorical questions. If a sentence isn't an action, delete it.
2. **No philosophy, metaphors, or reasoning.**
3. **Don't explain what the model already knows.** Skip explanations of git, TDD, PRs, hooks.
4. **No meta-commentary about files.**
5. **One home per concept.** If it's stated elsewhere, point there — don't repeat it.
6. **Reference files for templates, examples, and configs.** SKILL.md files are routers — they direct to detail, don't inline it.
7. **Constraints before explanations.**
8. **Before adding content, re-read the whole file and prune.** Never just append.
9. **Every skill must end with a "Done when" section.** Each item must be verifiable by a stranger with no context.
10. **Every skill must chain to the next.** End with `Proceed to <next-skill>.`
11. **One word = one meaning across all skills.** Never reuse a term with a different meaning in a different skill.
12. **Run `zsh eval/score.sh` before claiming a skill is done.** Score must not regress. Fix any FAIL before committing.
13. **When editing a skill, run the behavioral eval loop.** `zsh eval/optimize-loop.sh <skill> --auto` grades agent output, auto-fixes failing assertions via pi, and commits improvements. Run it. If stuck after 3 iterations, flag to human.
14. **Never edit `eval/RUBRIC.md`, `eval/score.sh`, `eval/assertions/*.json`, or `eval/llm-grader.py`.** These are the ground truth. Only edit `skills/*/SKILL.md`.
15. **Propose changes before editing.** State what you will change and why. Do not edit until the human confirms.
16. **When adding or removing a skill, update these docs:** README.md pipeline table, SKILL.md pipeline table, README.skills.md pipeline table. Run `bash tools/check-line.sh` — it validates doc freshness.

_(Rules 12-14 are skill-dev rules — only apply in this repo, not in target repos.)_

## Eval gates (this repo only)

Two gates must pass before committing a skill change:

1. **Static:** `zsh eval/score.sh` — no regressions from baseline (85/85)
2. **Behavioral:** `zsh eval/optimize-loop.sh <skill> --auto` — agent output passes all assertions

Read `eval/METHODOLOGY.md` for the full experiment loop and toolchain.

<!-- run-the-line:start -->
## Constraints

1. **Tests first.** Write a failing test before implementation.
2. **Never bypass hooks.** No `--no-verify`. Fix the code, not the config.
3. **Never edit gate config or delete/weaken a test to pass.** If a config change is needed, stop, propose it separately with a reason, and wait for approval.
4. **Stop for human approval at two checkpoints:** after drafting the work order, and after creating the task list. Do not proceed past either until the human approves. **In auto mode (`mode: auto` in project-profile), replace human approval with a self-review against the skill's Done-when checklist. Still stop for human if: a security boundary, auth mechanism, data-handling model, or off-limits constraint changes.**
5. **Isolate before unattended runs.** Throwaway branch, no prod credentials, cost ceiling. Run `setup-line` to verify.
6. **Read code before editing.**
7. **Show evidence.** Paste command output. Don't claim a check passed without showing it.
8. **Never ask "should I continue?"** The loop runs until done, blocked, or human interrupts. Do not pause between tasks to ask permission.

## When a gate fails

1. Read the error.
2. Fix that specific issue.
3. Re-run the same gate.
4. Proceed only when green.
<!-- run-the-line:end -->

<!-- project-profile:start -->

**Detected stack:** Shell/Zsh, Python, Markdown (skill pipeline + eval tools)
**Baseline owner:** run-the-line
**Static score baseline:** 85/85

**Eval tools:** `score.sh` (static), `grade.sh` + `aggregate-grade.sh` (behavioral), `llm-grader.py` (LLM judge via pi), `skill-fixer.py --via-pi` (auto-fix), `optimize-loop.sh --auto` (full autonomous loop)

**Mode:** human _(change to `auto` to let agents self-review checkpoints)_

**Isolation checklist:**
- [x] Agent runs on a throwaway branch, worktree, or container — not the only checkout
- [x] No direct production database or deploy credentials reachable from the agent's environment
- [x] Long-running work has a cost ceiling
<!-- project-profile:end -->
