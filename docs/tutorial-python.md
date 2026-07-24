# Tutorial: Build a Python CLI with the Line

Walk through the pipeline to build a small Python project from a vague ask to
merged code. Uses local `docs/tasks/` mode (Path B).

**Feature:** expense-tracker — a CLI that adds expenses to a CSV and shows summaries.

---

## Step 1 — setup-line

**Agent loads:** `setup-line`

**What happens:**

Agent checks isolation, creates `AGENTS.md` and gate config:

```
pip install ruff mypy pytest pre-commit
# Create pyproject.toml, mypy.ini, .pre-commit-config.yaml (copy from setup-line/reference/perishable-python.md)
pre-commit install
pre-commit run --all-files
```

Agent creates `AGENTS.md` at the project root:

```markdown
# expense-tracker — Agent Guide
## Stack
Python 3.12, pytest, Ruff, mypy, pre-commit. pip.
**Mode:** auto
## Project context
Read `docs/architecture.md` before writing any code.
## Always
- Write a failing test first, then the implementation.
- Run gates before committing: `ruff check . && ruff format --check . && mypy . && pytest`.
- Paste command output as evidence.
## Never
- `--no-verify`
- Edit pyproject.toml, mypy.ini, or .pre-commit-config.yaml. If needed, stop and propose separately.
- Delete or weaken a test to pass. Fix the code.
- Commit secrets or add a dependency without noting why.
## Gate failure loop
1. Read the error. 2. Fix that specific issue. 3. Re-run the same gate. 4. Proceed when green.
```

**Human confirms:** a clean commit passes hooks. Line exists.

---

## Step 2 — work-order (Gate 1)

**Agent loads:** `work-order`

**Vague ask:** "I want a CLI to track my expenses."

**Agent produces:**

```markdown
# Work Order: Expense Tracker CLI

## Context
Track daily expenses in a CSV file from the command line. Add entries, view
summaries by category, check against a monthly budget.

## Business rules
1. An expense has a date, amount, category, and optional description.
2. Expenses append to a CSV file. Header written automatically on first use.
3. Categories are free-form strings. Summary groups by category.
4. A monthly budget alert warns when spending exceeds a configurable limit.
5. CLI uses subcommands: `add`, `summary`, `budget`.

## Acceptance criteria
- [ ] `expense add 12.50 lunch "sandwich"` appends a row to expenses.csv
- [ ] `expense summary` prints total and per-category breakdown
- [ ] `expense summary --month 2026-07` filters to that month
- [ ] `expense budget 500` sets monthly budget; `expense summary` warns if exceeded
- [ ] First run creates expenses.csv with header if it doesn't exist

## Edge cases
- CSV file missing or empty on first run.
- Negative amounts.
- Category with commas or quotes.
- Multiple runs in the same second (timestamp collision).

## Off-limits
- No database. CSV only.
- No external libraries beyond stdlib (csv, argparse, datetime).
- Do not modify existing CSV data outside the append path.

## Assumptions (labeled, low-risk)
- Date format: YYYY-MM-DD.
- Currency: no symbol handling. Plain floats.
- Single user, local file. No concurrency beyond same-machine.
```

**Agent stops.** Human reads, approves. Gate 1 passed.

---

## Step 3 — plan-parts

**Agent loads:** `plan-parts`

**Agent produces:**

```markdown
# Implementation Plan: Expense Tracker CLI

## Parts

### Part A: CSV storage
Covers rules: 1, 2.
Depends on: nothing.
Acceptance:
- [ ] Writing an expense appends a row to a CSV file
- [ ] First write creates the file with a header
- [ ] Category with commas is quoted correctly

### Part B: Summary calculator
Covers rules: 3, 4 (partial — budget logic).
Depends on: nothing.
Acceptance:
- [ ] Reading a CSV returns expenses grouped by category
- [ ] Monthly filter applies correctly
- [ ] Empty CSV returns zero totals

### Part C: CLI wiring
Covers rules: 5.
Depends on: A, B.
Acceptance:
- [ ] `expense add` calls the CSV writer and succeeds
- [ ] `expense summary` calls the calculator and prints formatted output
- [ ] `expense summary --month 2026-07` passes the filter

### Part D: Budget alert
Covers rules: 4 (alert when exceeded).
Depends on: B.
Acceptance:
- [ ] `expense budget 500` stores the limit
- [ ] `expense summary` warns when monthly total > budget

## Dependency graph
```mermaid
graph LR
    A[A. CSV storage] --> C[C. CLI wiring]
    B[B. Summary calc] --> C
    B --> D[D. Budget alert]
```

Text form: A → C, B → C, B → D. A and B independent. C waits for both. D waits for B.

## Ready set
Start: {A, B}. After both done: {C, D}.

## Parallel candidates
A and B share no files. Sequential first.
```

**Human confirms** the decomposition and dependency edges.

---

## Step 4 — make-tasks (Gate 2)

**Agent loads:** `make-tasks`

**Agent asks:** "GitHub issues or local files?" → **Human: "local files."**

**Agent creates** `docs/tasks/` directory with four files:

```
docs/tasks/A-csv-storage.md
docs/tasks/B-summary-calc.md
docs/tasks/C-cli-wiring.md
docs/tasks/D-budget-alert.md
```

Example — `docs/tasks/A-csv-storage.md`:

```markdown
---
id: A
title: CSV storage
depends_on: []
status: todo
branch: feat/csv-storage
---

# Work Order: CSV storage

## Business rules
1. An expense has date, amount, category, optional description.
2. Expenses append to CSV. Header written on first use.

## Acceptance criteria
- [ ] Writing an expense appends a row
- [ ] First write creates file with header
- [ ] Category with commas is quoted correctly

## Edge cases
- Missing file → created with header.
- Category containing commas.
- Negative amount → stored as-is (validation is CLI's job).

## Off-limits
- No external CSV library. Use stdlib csv module.
- Do not read the file in this part. Only write.
```

**Agent presents the task list:**

> "Created 4 tasks. Ready: {A, B}. Blocked: {C (needs A,B), D (needs B)}. Approve?"

**Human approves.** Gate 2 passed.

---

## Step 5 — project-loop (4 laps)

**Agent loads:** `project-loop`

Project-loop delegates each task to a sub-agent running `run-task`, then inspects the diff
via a sub-agent running `inspect`, verifies gates, merges, and cleans up the branch.

### Lap 1: Task A (CSV storage)

Project-loop spawns `run-task` sub-agent with the task file and assignment contract.

**TDD plan:**
```text
- [ ] write expense to new file → file exists with header + 1 row
- [ ] write expense to existing file → row appended, no duplicate header
- [ ] category with comma → field is quoted
```

**Human rejects once:** "Missing: what happens with a description that contains a newline?"

Agent adds the case. Human approves.

**Implementation (red → green):**

```python
# test_csv_storage.py — first test
def test_write_to_new_file(tmp_path):
    path = tmp_path / "expenses.csv"
    write_expense(path, "2026-07-13", 12.50, "lunch", "sandwich")

    rows = path.read_text().strip().split("\n")
    assert rows[0] == "date,amount,category,description"
    assert "2026-07-13" in rows[1]
```

Agent runs: `pytest` — red. Implements `write_expense` in `expense_tracker/storage.py`. Runs: `pytest` — green. Repeats for all tests.

**Gate run:** `ruff check . && ruff format --check . && mypy . && pytest` — green.

Commits to `feat/csv-storage`. Status → `in-review`.

Project-loop spawns `inspect` sub-agent. Inspector checks AC, reviews diff, confirms
gates green. Verdict: approve. Project-loop merges, deletes branch. Status → `done`.

### Lap 2: Task B (Summary calculator)

Same flow. TDD plan → reject once → implement → gates → inspect → merge → cleanup. A and B are both `done`. C and D unblock.

### Lap 3: Task C (CLI wiring)

Depends on A, B (both done). Ready. Same flow. Merge.

### Lap 4: Task D (Budget alert)

Depends on B (done). Ready. Same flow. Merge.

**Ready set is empty.** Loop exits.

```
Ledger:
A  done  feat/csv-storage    PR #1 merged
B  done  feat/summary-calc   PR #2 merged
C  done  feat/cli-wiring     PR #3 merged
D  done  feat/budget-alert   PR #4 merged
```

---

## Step 6 — field-return (hypothetical)

A user reports: "I set my budget to 500, spent 499.99, and got no warning. But 499.99 + a
coffee puts me over."

Agent loads `field-return`.

**Classify:** Station 2 — no test for floating-point edge near the boundary.

**Upstream fix:** Add a test: `total = 500.01, budget = 500.00 → warned`. Make it fail,
then fix the comparison (`>` to `>=` or use `Decimal`).

**Log:** append to `docs/field-returns.md`.

---

## What was caught at each station

| Station | Example | Caught |
|---|---|---|
| 1 (work order) | "CSV only, no database" | Over-engineering prevented |
| 2 (TDD plan) | Missing newline-in-description case | Bug caught before code written |
| 2 (reject once) | Category-with-commas test wasn't in first plan | Spec gap closed |
| 3 (gates) | Ruff flagged unused import, mypy caught type mismatch | Mechanical defects self-fixed |
| 4 (inspect) | Inspector checked budget-logic judgment call | Design decision verified |
| 5 (field return) | Float comparison near boundary | Upstream test added |
