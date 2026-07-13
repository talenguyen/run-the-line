---
name: run-task
description: Take one ready task through: read code → produce TDD plan → stop for human to reject once → implement test-first → run gates until green → commit. Use when project-loop hands you a ready task.
---

## 1. Confirm readiness

Read the task artifact. Verify `status: todo` and every `depends_on` is `done`. If not, report which dependencies are missing and stop.

## 2. Read context

Read the files the task touches. Understand existing patterns. Do not edit yet.

## 3. Produce TDD plan

Write a checklist of test → behavior pairs covering every business rule, acceptance criterion, and edge case from the task's work order.

Stop. Present the plan to the human. Do not write a line of code.

## 4. Human rejects the plan once

The human must find at least one missing case and tell you to add it. Revise the plan. Get approval.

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

## Done when

- Every acceptance criterion has a passing test (paste output).
- Gates passed (paste output).
- Diff is small and focused.
- Status is `in-review`, branch pushed.
