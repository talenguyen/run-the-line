# Run the Line

AI coding skills that take you from a vague feature ask → merged code through a six-station pipeline with quality gates at every step.

## How to use

### Start the line

Read `.agents/skills/run-the-line/README.md` for the methodology behind Run the Line.

Ask your agent to load the first skill:

```
Load setup-line
```

Each skill chains to the next — the agent will know which one to load after completing each station.

### Pipeline overview

| # | Skill | What it does |
|---|-------|-------------|
| 1 | `setup-line` | Set up the repo: isolation, pre-commit gates, agent defs, agent rules. Run once. |
| 2 | `work-order` | Vague ask → verifiable work order. **Human approves here (Gate 1).** |
| 3 | `plan-parts` | Split into testable parts, draw the dependency graph. |
| 4 | `make-tasks` | Create task artifacts. **Human approves here (Gate 2).** |
| 5 | `project-loop` | Loop: pick ready task → TDD → review → merge → cleanup → repeat. |
| 5 | `run-task` | One task, TDD: failing test → implement → gates → commit. |
| 5 | `inspect` | Review diff against work order. Merge when green. |
| 6 | `field-return` | Defect escaped: classify the station, add upstream check, log it. |

**Cross-cutting skills:**

| Skill | Use when |
|-------|----------|
| `delegate` | Spawning sub-agents — isolation, contract, supervision, cleanup |
| `refactor` | Improving code structure without changing behavior |
| `systematic-debugging` | Test failure, crash, or bug — root cause before any fix |

### Reference files

| File | Description |
|------|-------------|
| `skills/setup-line/reference/perishable-ts.md` | TypeScript gate configs (Biome, Vitest, gitleaks, pre-commit) |
| `skills/setup-line/reference/perishable-python.md` | Python gate configs (Ruff, mypy, pytest, gitleaks, pre-commit) |
| `skills/inspect/reference/pr-body.md` | PR body template |
| `docs/tutorial-python.md` | Full walkthrough: build a Python CLI through all 6 stations |

### Rules the agent follows

1. Tests first — write a failing test before implementation
2. Never bypass hooks — no `--no-verify`
3. Never edit gate config or delete/weaken a test to pass
4. Stop for human approval at two gates
5. Isolate before unattended runs (throwaway branch, no prod creds)
6. Read code before editing
7. Show evidence — paste command output

### Validate the line

```bash
bash .agents/skills/run-the-line/tools/check-line.sh
```

### Update

```bash
bash .agents/skills/run-the-line/install.sh /path/to/your-project
```

Re-running the installer upgrades the skills and updates the rules in your `AGENTS.md`. Your project profile (detected stack, isolation checklist) is preserved across upgrades.

### Tutorial

Read `.agents/skills/run-the-line/docs/tutorial-python.md` for a step-by-step walkthrough building an expense-tracker CLI from a vague ask to merged code.
