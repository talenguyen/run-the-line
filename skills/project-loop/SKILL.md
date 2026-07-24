---
name: project-loop
description: Drive all tasks to done. Compute the ready set, pick the next task by dependency order, delegate to run-task then inspect, update status on merge, repeat. Use after the task list is approved.
---

## Setup

Load `skills/delegate/SKILL.md` for the delegation protocol, assignment contract, and cleanup rules.

Verify sub-agent configuration before running:

- **pi:** Confirm `.pi/agents/run-task.md` and `inspect.md` exist.
- **Other platforms:** Use your platform's equivalent task-delegation mechanism.

## Guardrails

- Never run tasks in parallel — one at a time, even when the graph permits it.
- Never run tasks inline — always spawn a sub-agent per task.
- Never skip inspect after run-task.
- Never proceed without updating the ledger.
- Never fire-and-forget a sub-agent. Set a timeout for every lane.
- Never trust child output without verification. Re-run gates before merging.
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

Output: "Loading `skills/run-task/SKILL.md` for task <id>."

Build an assignment contract from `skills/delegate/references/assignment-contract.md`. Fill: role=implementer, mode=writer, objective=<task title>, cwd=<repo root>, scope=<task file + touched code>, timeout=900000 (15 min).

Delegate run-task via a sub-agent. Seed with:
- The assignment contract
- The task file (`docs/tasks/<id>-<slug>.md`)
- The code the task touches

**pi:** `subagent(agent: "run-task", task: "<contract + task file path + context>", agentScope: "both", confirmProjectAgents: false)`

Wait for the sub-agent to finish. Classify the state: idle (success), failed, timed out, or blocked. Read its output (branch, commit hash, status). Update the ledger.

On failure or timeout: inspect the output, change the approach, retry once. Split the task and update `make-tasks` if it fails again.

On blocked state (ambiguous, missing output): retain the run state, report `runId` and last known state, stop for human.

## 5. Inspect and merge

Build an assignment contract from `skills/delegate/references/assignment-contract.md`. Fill: role=reviewer, mode=reader, objective=inspect <task id>, cwd=<repo root>, scope=<task file + branch diff>, timeout=600000 (10 min).

Spawn a sub-agent for inspection. Seed it with:
- The assignment contract
- The task file
- The diff (branch or PR URL)

**pi:** `subagent(agent: "inspect", task: "<contract + task id + branch>", agentScope: "both", confirmProjectAgents: false)`.

Wait for the sub-agent to finish. Read its output (verdict, summary). Re-run gates in the parent before merging. Paste the output. Child verdict is evidence, not proof.

Merge if approved and gates are green. Update the ledger.

Add refactor tasks to the ready set with `depends_on: [<merged-task>]` if the inspection created any.

## 6. Cleanup

Clean up after every merged task:

1. Delete the merged branch. Run `git branch -d <branch>`.
2. Verify no dangling worktrees. Run `git worktree list`. Remove any worktree created for this task.
3. Verify no uncleaned processes. Report any that cannot be cleaned.

## 7. Repeat

Return to step 1.

## Ledger

Maintain a status table, updated after every change:

```text
A  done       feat/rate-limit-core         PR #1 merged
B  in-review  feat/rate-limit-store        PR #2 open
C  todo       —                            waiting on B
```

## When review is the bottleneck

Do not add parallel tasks. Split large tasks further. Check whether upstream stations are leaking defects into review. Flag the task as needing R&D before the line.

## Done when

- Every task has `status: done`. Paste the final ledger.
- The ready set is empty and nothing is `in-progress` or `in-review`.
- The ledger was updated after every status change. Show the git log of ledger updates.
- All merged branches were deleted. Show `git branch --merged` output.
- No dangling worktrees remain. Show `git worktree list` output.
- No sub-agent processes remain. Report any uncleaned resources with reasons.