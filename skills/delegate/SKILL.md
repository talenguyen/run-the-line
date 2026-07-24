---
name: delegate
description: Delegate work to sub-agents with isolation, contract, supervision, and cleanup. Use when spawning a sub-agent for implementation, review, scouting, or research. Use together with the agent definition in .pi/agents/. Do not run work inline when a safe sub-agent launcher exists.
---

## Guardrails

- Delegate. Small or easy is not a reason to keep work in the parent.
- Never fire-and-forget. Every sub-agent must be supervised to completion or timeout.
- Never trust child claims without verification. Child output is evidence, not proof.
- Never leave dangling resources. Clean up after every lane.
- Never let two launchers control the same lane.
- Never let children run Git, create worktrees, or mutate VCS — unless the agent definition explicitly authorizes it.

## When to delegate vs keep

Delegate everything. Keep work in the parent only with a strong reason.

Keep these parent-only tasks:

- Frame, decompose, and synthesize work.
- Own the plan and tracker.
- Integrate, disposition, and accept results.
- Manage approval gates with the user.
- Clean up workspaces and runtime state.
- Execute atomic no-judgment steps.

Record why if you skip delegation.

## Assignment contract

Build a contract for every sub-agent. Load `references/assignment-contract.md` for the template. Fill every field:

1. **Role** — implementer, reviewer, or scout
2. **Mode** — reader or writer
3. **Objective** — one concrete outcome
4. **Authorized cwd** — exact working directory
5. **Scope + requirements** — owned files, behaviors, acceptance
6. **Non-goals + prohibited areas** — explicit exclusions
7. **Permissions** — least privilege; no secrets, production, or destructive acts
8. **Validation** — required checks; report exact results
9. **Timeout + stop condition** — deadline and completion signal
10. **Handoff format** — files changed, findings, checks, risks, blockers

Send only task-relevant context. Never send secrets, tokens, `.env`, or private transcripts.

## Roles

Pick one role from `references/role-profiles.md`:

- **Implementer** — writer. Implement one bounded task. Follow `run-task/SKILL.md`.
- **Reviewer** — reader with limited bash. Inspect the diff against the work order. Follow `inspect/SKILL.md`.
- **Scout** — reader. Scan the codebase for symbols and answers. Do not modify files.

## Isolation

Apply these rules before launching any sub-agent:

- Give readers read-only access. Use a shared checkout only if no concurrent writer can change the view. Otherwise isolate or snapshot.
- Run writers sequentially in one checkout after the prior lane is stopped and dispositioned. Run concurrent writers only in isolated worktrees with non-overlapping ownership.
- Do not mutate an active writer cwd from parent or siblings.
- Record before launch: baseline revision, cwd path, branch (if any), owner, existing dirty/untracked files, dependencies, join point.

## Supervision

Apply for every sub-agent:

1. **Fresh child** for new or independent judgment. Reuse only for same-assignment follow-up.
2. **Confirm start.** Monitor to one of: completed, failed, timed out, or blocked.
3. **Never fire-and-forget.** Every async lane must have a timeout and a known join point.
4. **Repeated identical failure** → change the approach. Do not blind-retry.
5. **States tracked:** starting → running → idle → failed | timedout | stopped | blocked.

## Verify

Verify every sub-agent output before integration. Child claims are evidence, not proof.

1. Inspect the handoff. Check every claim against the diff.
2. Review the full lane diff against baseline, including untracked files.
3. Re-run relevant checks in the parent. Paste the output.
4. Integrate only after verification passes.
5. Keep the lane until join and acceptance checks pass.

## Cleanup

Clean up after every lane and at workflow end. Do not skip cleanup.

1. Stop or cancel live children.
2. Integrate, retain, or mark disposable workflow-owned work.
3. Remove only safe resources: workflow-created, terminal, fully handled, not dirty, not conflicted, not user-owned, no pending join.
4. Clean launcher runtime state after review. Preserve evidence until then.
5. Do not leave dangling worktrees, branches, processes, or sockets.
6. Retain and report everything unsafe or unknown. State the reason.

## Done when

- Every sub-agent was launched with an assignment contract. Show the contract for each.
- No sub-agent was fired and forgotten. Show the terminal state or timeout record for each.
- Every child output was verified before integration. Show the re-run check results.
- All safe resources were cleaned up. List what was removed and what was retained with reasons.
- No dangling worktrees, branches, or processes remain. Show the verification command output.

Proceed to `project-loop`.
