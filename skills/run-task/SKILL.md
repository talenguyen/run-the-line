---
name: run-task
description: Take one ready task through: clean room → test plan → human review → implement test-first → run gates → commit. Each task starts fresh. Use when project-loop hands you a ready task.
---

## Guardrails

- Never bypass hooks with `--no-verify`.
- Never edit gate config files (`biome.json`, `tsconfig.json`, `.pre-commit-config.yaml`).
- Never delete or weaken a test to pass a check.

## 0. Clean room per task

Each task is a clean room. Do not carry previous task transcripts forward.

- **Best:** dispatch one sub-agent per task, seeded with only that task file + its spec/plan + the code it touches. Controller keeps a one-line ledger (id → status → branch).
- **Fallback:** compact between tasks — drop all working details, keep the ledger, re-read the next task's files fresh.
- If a single task burns more than ~200k tokens or the session turns sluggish, stop — the task is too vague or too big. Split it.

After one task completes, proceed to the next ready task without pausing to ask "should I continue?" Only stop when: blocked, ambiguous, gate failure you cannot fix, or all tasks are done.

## 1. Confirm readiness

Read the task file. Verify `status: todo` and every `depends_on` is `done`. If not, report which dependencies are missing and stop.

## 2. Read context

Read the files the task touches. Understand existing patterns. Do not edit yet.

## 3. Produce TDD plan

Write a checklist of test → behavior pairs covering every business rule, acceptance criterion, and edge case from the task's work order.

Stop. Present the plan. Do not write a line of code.

## 4. Human reviews the plan

Wait for the human to review. Two outcomes:
- Human requests changes → revise the plan, present again.
- Human approves → proceed to implementation.

## 5. Implement test-first

1. Set `status: in-progress`.
2. Create branch `task/<id>-<slug>`.
3. Write one failing test. Run it. Paste the red output.
4. Write the minimum code to turn it green. Run it. Paste the green output.
5. Repeat for every test in the plan.
6. If any test requires crossing an off-limits constraint from the work order, stop and surface it to the human.

## 6. Run gates

Run the pre-commit gates. On failure: read the error, fix the exact issue, re-run. Paste the output.

- Never `--no-verify`.
- Never edit gate config files.
- Never delete or weaken a test.

## 7. Commit and hand off

Commit with the task id in the message. Set `status: in-review`. Push the branch.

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
