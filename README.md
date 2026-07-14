[![skills.sh](https://skills.sh/b/talenguyen/run-the-line)](https://skills.sh/talenguyen/run-the-line)

# Run the Line

**Agent Skills for a structured AI coding pipeline.** Take a vague feature ask → verifiable work order → TDD plan → implementation with gates → review → merge. Six stations, two human approval stops, zero bypassed hooks.

These skills follow the [Agent Skills standard](https://agentskills.io) — each is a self-contained folder with a `SKILL.md` file containing YAML frontmatter and actionable instructions.

## Install

### Via `npx skills add`

```bash
npx skills add talenguyen/run-the-line
```

This clones the repo and registers all 8 skills. The `skills` CLI reads `skills.sh.json` for grouping and presents them as "Pipeline" skills.

### Via install script (full bootstrap)

```bash
bash install.sh /path/to/your-project
```

Installs skills into `.agents/skills/run-the-line/` — all skill directories, `tools/`, a `README.md` user guide, and `docs/tutorial-python.md`. Scaffolds `docs/{specs,plans,tasks}` at the project root and injects rules + project profile blocks into your `AGENTS.md`. On re-install, preserves your filled-in project profile. Never overwrites your own content.

## Skills

### Pipeline (8 skills)

| # | Skill | What it does |
|---|-------|-------------|
| 1 | `setup-line` | Set up isolation, install pre-commit gates (format, lint, type-check, secrets), write agent rules. Run once per repo. |
| 2 | `work-order` | Turn a vague ask into a verifiable work order with business rules, acceptance criteria, edge cases, off-limits. **Stop for approval** — human approves before any code. |
| 3 | `plan-parts` | Split the work order into independently-testable parts, draw the acyclic dependency graph. |
| 4 | `make-tasks` | Create one task artifact per part (GitHub issue or local `docs/tasks/*.md`). **Stop for approval** — human approves the task list. |
| 5 | `run-task` | One task, TDD: write failing test → implement → gates green → commit. Human rejects the plan once before code. |
| 5 | `project-loop` | Loop: pick ready task → `run-task` → `inspect` → merge → repeat until ready set is empty. |
| 5 | `inspect` | Review a task diff against its work order. Check acceptance criteria, judgment calls, diff shape, AI-specific issues. Merge. |
| 6 | `field-return` | Defect escaped to production/review. Classify which station should have caught it, add an upstream check that fails against the pre-fix code. Log every escape. |

Steps 5–7 (run-task, project-loop, inspect) form a loop. `project-loop` is the dispatcher — load it after the task list is approved.

## Cheat sheet

```
                               ┌──────────────┐
Vague ask ──▶  1. setup-line   │  Once per    │
               (repo ready)    │  repo        │
                               └──────────────┘
                                       │
                               ┌───────▼──────┐
               2. work-order   │  Stop for      │
               (WHAT to build) │  approval ✅   │
                               └───────┬──────┘
                                       │
                               ┌───────▼──────┐
               3. plan-parts   │  HOW to      │
               4. make-tasks   │  split       │
                               │  Stop for     │
                               │  approval ✅  │
                               └───────┬──────┘
                                       │
                           ┌───────────▼───────────┐
                           │  5. project-loop      │
                           │  ┌─ run-task (TDD) ─┐ │
                           │  ├─ inspect (review)─┤ │
                           │  └─ merge ──────────┘ │
                           └───────────┬───────────┘
                                       │
                               ┌───────▼──────┐
               6. field-return │  Defect      │
               (escape → fix)  │  escaped     │
                               └──────────────┘
```

## Rules (loaded into your AGENTS.md)

1. **Tests first.** Write a failing test before implementation.
2. **Never bypass hooks.** No `--no-verify`. Fix the code, not the config.
3. **Never edit gate config or delete/weaken a test to pass.** If a config change is needed, stop, propose separately, wait for approval.
4. **Stop for human approval at two checkpoints:** after the work order, and after the task list.
5. **Isolate before unattended runs.** Throwaway branch, no prod credentials, cost ceiling.
6. **Read code before editing.**
7. **Show evidence.** Paste command output. Don't claim a check passed without showing it.

## Tutorial

Follow `docs/tutorial-python.md` — a walkthrough building an expense-tracker CLI from "I want to track my expenses" to merged code, through all six stations.

## Reference files

| File | Loaded by |
|------|-----------|
| `skills/setup-line/reference/perishable-ts.md` | `setup-line` — TypeScript gate configs (Biome, Vitest, gitleaks, pre-commit) |
| `skills/setup-line/reference/perishable-python.md` | `setup-line` — Python gate configs (Ruff, mypy, pytest, gitleaks, pre-commit) |
| `skills/inspect/reference/pr-body.md` | `inspect` — PR body template |

## Validation

```bash
# Self-check the skill line (frontmatter, cross-refs, scaffold, task graph)
bash tools/check-line.sh

# Run the test suite (21 cases)
bash tools/check-line.test.sh
```

## Repo structure

```
run-the-line-skills/
├── skills/              ← each skill is a self-contained directory
│   ├── setup-line/
│   │   ├── SKILL.md        # required: metadata + instructions
│   │   ├── LICENSE.txt     # MIT
│   │   └── reference/
│   │       ├── perishable-ts.md
│   │       └── perishable-python.md
│   ├── work-order/
│   │   ├── SKILL.md
│   │   └── LICENSE.txt
│   ├── plan-parts/
│   ├── make-tasks/
│   ├── run-task/
│   ├── project-loop/
│   ├── inspect/
│   │   ├── SKILL.md
│   │   ├── LICENSE.txt
│   │   └── reference/
│   │       └── pr-body.md
│   └── field-return/
├── AGENTS.md            ← agent constraints + project profile
├── install.sh            ← full bootstrap installer
├── tools/
│   ├── check-line.sh     ← validates internal consistency
│   └── check-line.test.sh ← 18 TDD test cases
├── docs/
│   ├── tutorial-python.md ← full 6-step walkthrough
│   └── field-returns.md   ← Station 5 escape log
├── skills.sh.json        ← skills.sh registry grouping
├── package.json
├── README.md              ← you are here
└── README.skills.md       ← installed as .agents/skills/run-the-line/README.md

## Installed structure

After running `install.sh`, the target project gets:

```
target-project/
├── .agents/
│   └── skills/
│       └── run-the-line/
│           ├── README.md          ← user guide
│           ├── skills/            ← 8 skill directories
│           ├── tools/             ← check-line.sh + tests
│           └── docs/
│               └── tutorial-python.md
├── docs/
│   ├── specs/                     ← scaffold
│   ├── plans/                     ← scaffold
│   ├── tasks/                  ← scaffold (task artifacts land here)
│   └── field-returns.md           ← Station 5 log
└── AGENTS.md                      ← rules block + project profile
```

## License

MIT
