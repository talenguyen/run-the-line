---
name: make-tasks
description: Create one task artifact per part (GitHub issue or docs/tasks/*.md file) with work order, dependencies, and status. Stop for human approval (Gate 2). Use after the implementation plan is confirmed.
---

## Determine mode

Ask: "GitHub issues or local `docs/tasks/` directory?"

## Path A — GitHub issues

For each part, create an issue:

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

Before presenting:
- [ ] Every `depends_on` id references an existing task.
- [ ] The dependency graph matches the plan and has no cycles.
- [ ] Parts with empty `depends_on` start at `status: todo`.

## Gate 2 — stop for approval

Present the task list and stop:

> "Created N tasks. Ready: {list}. Blocked: {list}. Approve?"

After approval, proceed to `skills/project-loop/SKILL.md`.
