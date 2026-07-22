# Skill Optimization Methodology

Inspired by [karpathy/autoresearch](https://github.com/karpathy/autoresearch) and [OpenAI's Agent Improvement Loop](https://developers.openai.com/cookbook/examples/agents_sdk/agent_improvement_loop) — systematic experiment loop to maximize skill quality.

## Core Principle

One metric. One change per experiment. Keep what works, discard what doesn't. Never stop.

## The Metrics

### Static score (skill file quality)

```bash
zsh eval/score.sh
```

Read the `TOTAL (auto)` line. Measures intra-skill quality (actionability, structure), cross-skill coherence (chain continuity, term consistency), and execution reliability (checkpoints, evidence). Target: 85/85.

Baseline: **63/85** → Current: **85/85** (14 experiments).

### Behavioral score (agent output quality)

```bash
zsh eval/grade.sh <skill> <run-dir>
zsh eval/aggregate-grade.sh <skill> <run-dir>
```

Runs an agent with the skill, then grades the output against assertions in `eval/assertions/<skill>.json`. Two grader types:
- **auto**: shell commands (grep, test, awk) — fast, deterministic
- **llm**: pi grades the output against a rubric — automatic via `llm-grader.py`

Combined score in `behavioral-results.json`. Target: 100%.

## Experiment Loops

### Static loop (human edits SKILL.md)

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

### Behavioral loop — human mode (human edits, script grades + verifies)

```bash
zsh eval/optimize-loop.sh <skill>
```

1. Runs agent with skill + test prompt (`pi-runner.sh`)
2. Grades output: auto checks + LLM grader via pi (`grade.sh` → `llm-grader.py`)
3. Aggregates results (`aggregate-grade.sh`)
4. Shows failing assertions. **Human edits SKILL.md. Press Enter.**
5. Verifies static score didn't regress (`score.sh`)
6. Re-runs behavioral eval, compares score
7. Score ↑ → commit. Score ↓ → revert.
8. Repeats until all assertions pass or max iterations.

### Behavioral loop — auto mode (pi edits, fully autonomous)

```bash
zsh eval/optimize-loop.sh <skill> --auto
```

Same as human mode, but step 4 replaces the human: `skill-fixer.py --via-pi` sends failing assertions + current SKILL.md to pi, which returns a corrected version. No human in the loop.

Auto mode still stops if:
- Static score regresses
- Skill fixer produces empty output
- No improvement for 3 consecutive iterations
- Safety boundary hit (edits R&D items, auth, data handling)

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

### Eval Toolchain

| Tool | What it does |
|------|-------------|
| `score.sh` | Static analysis of SKILL.md files — 17 criteria, 85 auto points |
| `grade.sh` | Behavioral grading — auto checks + calls `llm-grader.py` for LLM assertions |
| `llm-grader.py` | Calls pi to grade LLM assertions against transcript + output. Zero API key. |
| `aggregate-grade.sh` | Combines auto + LLM grades into `behavioral-results.json` |
| `skill-fixer.py` | Sends failing assertions + SKILL.md to pi, returns corrected version |
| `pi-runner.sh` | Runs pi with a skill file as system prompt, captures transcript + output |
| `optimize-loop.sh` | Full closed loop: run → grade → fix → verify → commit → repeat |
| `experiments.tsv` | Log of all static-score experiments with deltas |

## Never edit these files

- `eval/RUBRIC.md` — the rubric is the ground truth
- `eval/score.sh` — the static scoring script is the judge
- `eval/assertions/*.json` — the behavioral assertions are the ground truth
- `AGENTS.md` — the rules are upstream of the skills

Only edit files under `skills/*/SKILL.md`.

### Stop conditions

The loop stops ONLY when:
- All FAILs are resolved and score reads ~85/85
- OR human interrupts you
- OR you've tried 3+ ideas for a FAIL and none worked (flag to human, move to next)

Never stop to ask "should I continue?".

## Priority Order

Static score is maxed (85/85). Current priority: behavioral assertions.

Run `zsh eval/optimize-loop.sh <skill>` to see failing behavioral assertions for a skill.
Run `zsh eval/optimize-loop.sh <skill> --auto` for fully autonomous improvement.

### Historical static experiments (all completed)

| Priority | Experiment | Skill | Failing Check | Result |
|----------|-----------|-------|---------------|--------|
| 1-16 | All 14 experiments | all skills | A1-A6, B1-B3, C1-C3 | 63→85 ✅ |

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
