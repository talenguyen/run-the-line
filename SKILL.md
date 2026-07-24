---
name: run-the-line
description: A structured pipeline for AI coding agents — go from a vague ask to merged code through six stations with quality gates at every step. Start at setup-line. Use for feature work, bug fixes, and code changes.
---

# Run the Line

A six-station pipeline that takes you from a vague feature ask → merged code with quality gates at every step.

## Pipeline

### Main line (run in order)

| # | Skill | What it does |
|---|-------|-------------|
| 1 | `setup-line` | Set up the repo: isolation, pre-commit gates, agent defs, agent rules. Run once per repo. |
| 2 | `work-order` | Vague ask → verifiable work order. Human approves before any code. |
| 3 | `plan-parts` | Split into testable parts, draw the dependency graph. |
| 4 | `make-tasks` | Create task artifacts. Human approves the task list. |
| 5 | `project-loop` | Loop: pick ready task → run-task → inspect → cleanup → repeat. |
| 5 | `run-task` | One task, TDD: failing test → implement → gates → commit. |
| 5 | `inspect` | Review diff against work order. Merge when green. |
| 6 | `field-return` | Defect escaped: classify the station, add upstream check, log it. |

### Cross-cutting (use as needed)

| Skill | Use when |
|-------|----------|
| `delegate` | Spawning sub-agents — isolation, contract, supervision, cleanup |
| `refactor` | Improving code structure without changing behavior |
| `systematic-debugging` | Test failure, crash, or bug — root cause before any fix |

## Rules

1. Tests first — write a failing test before implementation.
2. Never bypass hooks — no `--no-verify`.
3. Never edit gate config or delete/weaken a test to pass.
4. Stop for human approval at two checkpoints: work order, task list.
5. Isolate before unattended runs.
6. Read code before editing.
7. Show evidence — paste command output.

## Start here

Load `setup-line` to begin. Each skill chains to the next by name — the agent resolves the next skill from available skills.

Proceed to `setup-line`.
