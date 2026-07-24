---
name: run-task
description: "Take one ready task through: clean room → test plan → human review → implement test-first → run gates → commit. Each task starts fresh. Use when project-loop hands you a ready task."
---

## Mode

Check `AGENTS.md` project-profile for `Mode:`. Default is `human`.

- **human** — stop and wait for human to review the TDD plan.
- **auto** — self-review the TDD plan against the checklist. Log the result. Proceed unless a safety boundary is hit.

## Prerequisites

Verify `AGENTS.md` exists at the repo root. If not found, stop and output:

> "AGENTS.md not found. The repo has not been prepared for the line. Stop. Tell the user to start with the setup skill (see README.md for the pipeline order), then return here."

Do not proceed until AGENTS.md exists.

## Guardrails

- Never bypass hooks with `--no-verify`.
- Never edit gate config files (`biome.json`, `tsconfig.json`, `.pre-commit-config.yaml`).
- Never delete or weaken a test to pass a check.

## 0. Clean room per task

Load `skills/delegate/SKILL.md#isolation` for isolation rules. You are a sub-agent spawned by project-loop. Work with only the task file, the skill file, and the code the task touches.

- Do not read other tasks, the ledger, or previous task transcripts.
- Stop and report to project-loop if the task burns more than ~200k tokens: the task is too vague or too big. Split it.
- When done, report the result (commit hash, branch, status) and exit. Do not pick the next task.

## 1. Confirm readiness

Read the task file. Verify `status: todo` and every `depends_on` is `done`. If not, report which dependencies are missing and stop.

## 2. Read context

Read the files the task touches. Understand existing patterns. Do not edit yet.

## 3. Produce TDD plan

Write a checklist of test → behavior pairs covering every business rule, acceptance criterion, and edge case from the task's work order.

Stop. Present the plan. Do not write a line of code.

## 4. Review the plan

### auto mode

Run the self-review checklist. Log the result. Fix any issue found, then proceed to implementation.

Self-review checklist:
- [ ] Every business rule from the task's work order has a matching test→behavior pair.
- [ ] Every acceptance criterion has a matching test.
- [ ] Every edge case has a matching test.
- [ ] No test crosses an off-limits constraint from the work order.
- [ ] Reject-first: find at least one missing test case. If none found after honest search, note it.
- [ ] No security boundary, auth, or data-handling test reveals a gap the work order didn't capture. If one does, stop and route back to work-order.

After self-review passes, proceed to implementation.

### human mode

Wait for the human to review. Two outcomes:
- Human requests changes → revise the plan, present again.
- Human approves → proceed to implementation.

## 5. Implement test-first

1. Set `status: in-progress`.
2. Create branch `task/<id>-<slug>`.
3. Write one failing test. Run it. Paste the red output.
4. Write the minimum code to turn it green. Run it. Paste the green output.
5. Repeat for every test in the plan.
6. If implementation diverges from the task's work order, stop. Update the work order to match before continuing.
7. If any test requires crossing an off-limits constraint from the work order, stop and surface it to the human.

### When to route back

| Situation | Action |
|---|---|
| Test reveals a missing business rule or edge case | Stop. Return to work-order. Add the rule. Re-plan if needed. |
| Implementation needs a different design than planned | Stop. Update plan-parts. Update affected task files. |
| Spec is wrong — the feature should work differently | Stop. Surface to human. Update work-order together. |
| Simple parameter change (threshold, limit, timeout) | Update the constant and the task file. Continue. |
| Logic bug found during implementation | Fix it in the TDD cycle. Do not change the work order. |
| Stuck on a failing test or gate — root cause unclear | Stop. Load `skills/systematic-debugging/SKILL.md`. Complete Phase 1 before touching code. |

## 6. Self-evaluate

Before running gates, rate your work on 5 axes. Score 1–5 each. Cite specific evidence.

| Axis | Question | Evidence | Score |
|---|---|---|---|
| **Accuracy** | Are the facts, claims, and outputs correct? No hallucinations? | Test output, lint output, type-check output | 1–5 |
| **Completeness** | Did it cover every business rule, AC, and edge case? | Count rules vs. tests written | 1–5 |
| **Clarity** | Is the code readable? Are names descriptive? | Spot-check function and variable names | 1–5 |
| **Actionability** | Can someone else merge and deploy this without asking questions? | Diff stat, commit message, test coverage | 1–5 |
| **Conciseness** | Is the diff as small as possible? No dead code, no over-engineering? | `git diff --stat` line count | 1–5 |

Every score below 5 must cite the gap. "Everything is a 5" is not an evaluation — find at least one improvement.

If any axis scores 2 or below, fix it before proceeding to gates.

## 7. Run gates

Run the pre-commit gates. On failure: read the error, fix the exact issue, re-run. Paste the output.

- Never `--no-verify`.
- Never edit gate config files.
- Never delete or weaken a test.

## 8. Commit and hand off

Commit with the task id in the message. Set `status: in-review`. Push the branch.

Handoff format:

```
branch: <branch-name>
commit: <commit-hash>
status: in-review
files-changed: <count>
checks-run: <list of checks + results>
risks: <any remaining risks or blockers>
```

## Verification before claiming done

Before claiming completion, run the test command now and capture the full output. Show the command, exit code, and key output as evidence.

Never use these words in a completion claim — they signal unverified assertions:
- "should"
- "probably"
- "seems to"
- "looks like"
- "I think"

If you find yourself writing one of these, stop — you are guessing. Run the command and paste the output instead.

## Done when

- Every acceptance criterion has a passing test. Show the command, exit code, and relevant output.
- Gates passed. Show the command and exit code.
- Diff is small and focused.
- Status is `in-review`, branch pushed.
- No unverified words appear in your completion claim. Evidence replaces speculation.
