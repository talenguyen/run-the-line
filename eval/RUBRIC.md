# Skill Evaluation Rubric — 3 Dimensions, 17 Criteria

Based on analysis of what makes agent instructions clear, followable, and logically coherent — both within a single skill and across a pipeline of skills.

Total: 100 points across 3 dimensions.

---

## Dimension A: Intra-skill Quality (40 pts)

How well-written is each individual skill file?

| ID | Criterion | Question | Type | Points |
|----|-----------|----------|------|--------|
| A1 | **Actionability** | What % of sentences are imperative commands (Do X, Run Y, Check Z)? | Auto | 5 |
| A2 | **No noise** | Are there philosophy words, metaphors, or reasoning phrases? | Auto | 5 |
| A3 | **Constraints first** | Does the Guardrails/Constraints section appear before procedure steps? | Auto | 5 |
| A4 | **Entry explicit** | Does the frontmatter description state "Use when..." or "Use after..."? | Auto | 5 |
| A5 | **Exit explicit** | Is there a "Done when" section with verifiable conditions? | Auto | 10 |
| A6 | **Error recovery** | Does the skill say what to do on failure? (gate fail, missing dep, reject) | Auto | 5 |
| A7 | **No weak language** | Count of "consider", "maybe", "perhaps", "enough", "appropriate", "reasonable" — 0 = pass | Auto | 5 |

**Auto-check coverage: 7/7 (40 pts fully automatable)**

---

## Dimension B: Cross-skill Coherence (35 pts)

Do the skills form a logically sound pipeline?

| ID | Criterion | Question | Type | Points |
|----|-----------|----------|------|--------|
| B1 | **Chain continuity** | Does every skill reference the next skill in the pipeline (or declare itself terminal)? | Auto | 10 |
| B2 | **Handoff explicit** | Is the chain reference an explicit "proceed to `skills/X/SKILL.md`" or "Load `skills/X/SKILL.md`"? | Auto | 5 |
| B3 | **Term consistency** | Is the same concept called the same word across all 8 files? (work order ≠ task ≠ part) | Auto | 5 |
| B4 | **No conflicts** | Do any two skills give contradictory instructions for the same situation? | Manual | 10 |
| B5 | **Pipeline coverage** | Do the 8 skills together cover all phases: setup → req → plan → tasks → exec → review → defects → retro? | Manual | 5 |
| B6 | **Entry/Exit alignment** | Does skill A's exit condition match skill B's entry condition? | Manual | — (bonus) |

**Auto-check coverage: 3/6 (20 pts automatable, 15 pts manual)**

---

## Dimension C: Execution Reliability (25 pts)

Will an agent actually execute these instructions correctly?

| ID | Criterion | Question | Type | Points |
|----|-----------|----------|------|--------|
| C1 | **Checkpoint enforcement** | Does the skill have explicit "Stop for human approval" at the right places? (work-order, make-tasks, run-task) | Auto | 10 |
| C2 | **Evidence required** | Does the skill require pasting command output instead of claiming "should pass"? | Auto | 5 |
| C3 | **Gate-failure loop** | Does the skill describe: read error → fix exact issue → re-run → proceed when green? | Auto | 5 |
| C4 | **Verifiability** | Can a stranger read "Done when" and verify completion without context? | Manual | 5 |

**Auto-check coverage: 3/4 (20 pts automatable, 5 pts manual)**

---

## Scoring Summary

| Dimension | Auto | Manual | Total |
|-----------|------|--------|-------|
| A: Intra-skill | 40 | 0 | 40 |
| B: Cross-skill | 20 | 15 | 35 |
| C: Execution | 20 | 5 | 25 |
| **Total** | **80** | **20** | **100** |

80/100 points are fully automated. 20/100 require human judgment.

---

## Expected Pipeline Chain

The scoring script validates against this expected chain:

```
setup-line ──→ work-order ──→ plan-parts ──→ make-tasks ──→ project-loop
                                                                 │
                                                    delegates to: run-task
                                                    delegates to: inspect
                                                                 │
                                              field-return (entry: defect escaped)
                                                   │
                                                   └──→ work-order (route fix through normal line)
```

**Terminal skills:** inspect (after merge, returns to project-loop). field-return (after fix, returns to work-order).
**Orchestrator skills:** project-loop (delegates, doesn't chain linearly).

---

## How to Use

1. Run `./eval/score.sh` to get automated scores.
2. For manual items (B4, B5, B6, C4), read the report and judge.
3. Fix issues flagged as FAIL first.
4. Re-run to verify improvement.

## How to Improve a Low Score

| Low score in | Fix by |
|-------------|--------|
| A1 | Rewrite descriptive sentences as imperative commands |
| A2 | Remove "because", "therefore", metaphors |
| A5 | Add "## Done when" with checkbox-style verifiable conditions |
| B1, B2 | Add "Proceed to `skills/X/SKILL.md`" at the end |
| B4 | Align conflicting instructions; pick one owner for the decision |
| C1 | Add "## Stop for approval" before code-writing steps |
| C2 | Replace "should pass" with "Run X, paste the output" |
| C3 | Add the 4-step gate-failure loop |
