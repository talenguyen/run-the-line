---
name: project-loop
description: Drive all tasks to done. Compute the ready set, pick the next task by dependency order, delegate to run-task then inspect, update status on merge, repeat. Use after the task list is approved.
---

## Guardrails

- Never run tasks in parallel — one at a time, even when the graph permits it.
- Never run tasks inline — always spawn a sub-agent per task.
- Never skip inspect after run-task.
- Never proceed without updating the ledger.
- Keep only the ledger in your context. Do not carry task details between iterations.

## 1. Sync stale statuses

Scan all tasks with `status: in-review`. For each, check its PR/branch:

- If merged: set `status: done`.
- If closed without merge: set `status: todo` and note why.

## 2. Compute the ready set

A task is ready when `status: todo` AND every `depends_on` has `status: done`. Print both sets:

```text
Ready:   {A, B}
Blocked: {C (needs A, B), D (needs C)}
```

If ready is empty and nothing is `in-progress` or `in-review`, all tasks are done. Stop.

## 3. Pick the next task

Pick one task from the ready set. If multiple are ready, pick any — run them one at a time, not in parallel.

## 4. Run the task

Spawn a sub-agent for the task. Seed it with only:
- The task file (`docs/tasks/<id>-<slug>.md`)
- The skill file (`../run-task/SKILL.md` for feature tasks, `../refactor/SKILL.md` for refactor tasks)
- The code the task touches

Wait for the sub-agent to finish. Read its output. Update the ledger.

## 5. Inspect and merge

Spawn a sub-agent for inspection. Seed it with only:
- The task file
- The diff (branch or PR URL)
- The skill file (`../inspect/SKILL.md`)

Wait for the sub-agent to finish. Read its output. If approved, merge. Update the ledger.

If the inspection created refactor tasks, add them to the ready set with `depends_on: [<merged-task>]`.

## 6. Repeat

Return to step 1.

## Ledger

Maintain a status table, updated after every change:

```text
A  done       feat/rate-limit-core         PR #1 merged
B  in-review  feat/rate-limit-store        PR #2 open
C  todo       —                            waiting on B
```

## When review is the bottleneck

Do not add parallel tasks. Instead: split large tasks further, check whether upstream stations are leaking defects into review, or flag the task as needing R&D before the line.

## Done when

- Every task has `status: done`. Paste the final ledger.
- The ready set is empty and nothing is `in-progress` or `in-review`.
- The ledger was updated after every status change. Show the git log of ledger updates.
