---
name: make-tasks
description: Create one task artifact per part (GitHub issue or docs/tasks/*.md file) with work order, dependencies, and status. Stop for human approval before any implementation. Use after the implementation plan is confirmed.
---

## Guardrails

- Never create tasks without verifying the dependency graph is acyclic.
- Never over-declare dependencies — each dep must name a symbol the task actually consumes.
- Never present without finding at least one missing case (reject-first).

## Determine mode

Confirm the mode: GitHub issues or local `docs/tasks/` directory?

## Path A — GitHub issues

Create one issue per part:

- **Title:** `[<id>] <part name>`
- **Labels:** `ready` if the part has no dependencies; `blocked` if it does.
- **Body:** the part's mini work order — business rules, acceptance criteria, edge cases, off-limits. Append `Depends on: #<issue-numbers or "none">`.
- Set status labels as `todo`.

Run `gh issue list --label ready` to verify the ready set.

## Path B — local files

Create `docs/tasks/<id>-<slug>.md` for each part:

```markdown
---
id: <A|B|C|D>
title: <short objective>
depends_on: []
status: todo
branch: feat/<slug>
---

# Work Order: <part name>

## Business rules
1. <testable rule>

## Acceptance criteria
- [ ] <observable outcome>
- [ ] <observable outcome>

## Edge cases
- <...>

## Off-limits
- <...>
```

`status` values: `todo`, `in-progress`, `in-review`, `done`. Do not write `blocked` — derive it from `depends_on`.

## Verify dependencies

Run these checks before presenting:

- [ ] **Acyclicity:** The dependency graph has no cycles.
- [ ] **Every dep exists:** Every `depends_on` id references an existing task.
- [ ] **No over-declared deps:** Remove any dependency the task does not actually consume. Over-declaring kills parallelism for no reason.
- [ ] **Dep coverage — symbol-level:** Identify every symbol, module, type, or function the task's implementation will call. Each must be produced by a task listed in `depends_on`. A symbol with no producer = missing dependency (bug). A dependency that supplies nothing the task uses = over-declared (remove it).
- [ ] Parts with empty `depends_on` start at `status: todo`.

## Reject-first

Check for one missing case before presenting. It can be a missing task, a missing edge case, a missing acceptance criterion, or an unstated dependency. Add it to the task list. If you cannot find anything wrong after an honest search, note "Reject-first: no new case found" and present.

## Done when

- Create one task per part. List all task files or issue numbers.
- Verify the dependency graph has no cycles. Run the check and paste the output.
- Confirm every `depends_on` id references an existing task.
- Remove any over-declared dependency the task does not consume.
- Verify dep coverage at symbol level for each task. Show the mapping.
- Find and add one missing case via reject-first. State what was added.
- Stop for human approval. Paste their approval.

## Stop for approval — task list

Present the task list, the dependency graph, and the reject-first finding. Stop:

> "Created N tasks. Ready: {list}. Blocked: {list}. Reject-first added: {case}. Approve?"

After approval, proceed to `skills/project-loop/SKILL.md`.
