# Skill Optimization Methodology

Inspired by [karpathy/autoresearch](https://github.com/karpathy/autoresearch) — systematic experiment loop to maximize skill quality.

## Core Principle

One metric. One change per experiment. Keep what works, discard what doesn't. Never stop.

## The Metric

```bash
zsh eval/score.sh
```

Read the `TOTAL (auto)` line. Higher is better. Target: as close to 85/85 as possible.

Baseline: **63/85** (committed at `e2ff792`).

## The Experiment Loop

```
LOOP:
  1. Read the latest score: zsh eval/score.sh | grep "TOTAL (auto)"
  2. Pick ONE FAIL from the report
  3. Read the relevant SKILL.md file
  4. Make ONE targeted change to fix that FAIL
  5. Run: zsh eval/score.sh
  6. Compare TOTAL score:
     - Score ↑ → git add <changed file> && git commit -m "exp<N>: <what changed> (+<delta>)"
     - Score ↓ or unchanged → git checkout -- <changed file>
  7. Log the result to experiments.tsv
  8. Repeat. DO NOT STOP. DO NOT ASK PERMISSION TO CONTINUE.
```

## Logging Format

Append one row per experiment to `experiments.tsv` (tab-separated):

```
commit	score_before	score_after	delta	skill	what_changed
a1b2c3d	63	68	+5	work-order	Added ## Done when section with 4 verifiable conditions
```

Create the file with header on first run:

```bash
printf "commit\tscore_before\tscore_after\tdelta\tskill\twhat_changed\n" > experiments.tsv
```

## Rules

### Keep / Discard

- **Score increases** → `git add` the changed file, commit with descriptive message, keep going.
- **Score decreases or stays same** → `git checkout -- <file>` to revert. Do NOT commit failures.
- **Score stays same but file is shorter/cleaner** → Keep (simplicity win). Note in description.

### One change at a time

Never fix two FAILs in one experiment. If you touch two skills, you can't know which one caused the score change.

Exception: cross-skill changes that MUST be done together (e.g., renaming a term used in two skills).

### Read before editing

Read the full SKILL.md file before making any change. Understand existing patterns.

### Simplicity first

- If two approaches give the same score, pick the shorter one.
- If you can pass a check by DELETING text instead of adding, do that.
- Every line in "Done when" must be verifiable by a stranger with no context.

### Never edit these files

- `eval/RUBRIC.md` — the rubric is the ground truth
- `eval/score.sh` — the scoring script is the judge
- `AGENTS.md` — the rules are upstream of the skills

Only edit files under `skills/*/SKILL.md`.

### Stop conditions

The loop stops ONLY when:
- All FAILs are resolved and score reads ~85/85
- OR human interrupts you
- OR you've tried 3+ ideas for a FAIL and none worked (flag to human, move to next)

Never stop to ask "should I continue?".

## Priority Order

Run experiments in this order (sorted by expected point gain):

| Priority | Experiment | Skill | Failing Check | Expected Δ |
|----------|-----------|-------|---------------|------------|
| 1 | Add `## Done when` | work-order | A5 | +5 |
| 2 | Add `## Done when` | plan-parts | A5 | +5 |
| 3 | Add `## Done when` | make-tasks | A5 | +5 |
| 4 | Add `## Done when` | project-loop | A5 | +5 |
| 5 | Add `## Done when` | inspect | A5 | +5 |
| 6 | Add `## Done when` | field-return | A5 | +5 |
| 7 | Add `Proceed to skills/work-order/SKILL.md` | setup-line | B1, B2 | +2 |
| 8 | Rename "artifact" in one file | run-task or field-return | B3 | +3 |
| 9 | Add evidence requirement (paste output) | setup-line | C2 | +7 |
| 10 | Add evidence requirement (paste output) | inspect | C2 | +7 |
| 11 | Move Guardrails before Procedure | work-order | A3 | +5 |
| 12 | Improve imperative ratio | inspect | A1 | +5 |
| 13 | Improve imperative ratio | make-tasks | A1 | +5 |
| 14 | Improve imperative ratio | plan-parts | A1 | +5 |
| 15 | Add error recovery guidance | plan-parts | A6 | WARN→PASS |
| 16 | Add Guardrails sections | all skills | A3 | WARN→PASS |

## How to Write a Good "Done when" Section

Each item must:
1. Start with `- ` (bullet)
2. Be verifiable by a stranger with no context
3. Reference observable output, not internal state

Good:
```
## Done when

- Every acceptance criterion has a passing test. Show the command and exit code.
- CI is green on the PR. Link to the CI run.
- Diff is under 100 lines.
- Human has approved the work order.
```

Bad:
```
## Done when

- The feature works correctly.
- Code is clean.
- Tests are written.
```

## How to Write a Good Chain Reference

At the end of the skill, add exactly one of:

```markdown
Proceed to `skills/<next-skill>/SKILL.md`.
```

Or for terminal/delegate skills:

```markdown
Return to `skills/project-loop/SKILL.md`.
```

Or for the orchestrator:

```markdown
Load `skills/run-task/SKILL.md`. Follow its steps.
After task completes, load `skills/inspect/SKILL.md`. Review and merge.
```

## Verification

After each commit, run the full score to confirm improvement:

```bash
zsh eval/score.sh | grep -E "TOTAL|FAIL|PASS"
```

Show the delta in the commit message.
