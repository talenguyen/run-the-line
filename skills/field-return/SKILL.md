---
name: field-return
description: Handle a defect that escaped to production or review. Classify which upstream station should have caught it, add a concrete check there that fails against the pre-fix code, then route the fix through the normal line. Log every escape. Use when a defect slips past review or reaches production.
---

## Guardrails

- Never skip stabilization to jump to the fix.
- Every upstream check must fail against the pre-fix code before you fix the bug.
- Route every fix through the normal line — no shortcuts.

## 1. Stabilize

Roll back or mitigate the live impact before analyzing. Do not skip this step.

## 2. Classify the escape

Load `skills/systematic-debugging/SKILL.md`. Complete Phase 1-4 to find the root cause before classifying.

| Defect was | Upstream fix |
|---|---|
| Wrong thing built | Add missing rule/AC/edge case to the work order |
| Logic or behavior bug | Add a test that catches it; make it fail against the pre-fix code |
| Lint/type/format/secret failure | Add or tighten the specific hook rule |
| Spec drift or bad judgment call | Add the missed check to the inspect checklist |
| Concurrency or boundary race | Add the edge case as a required test |

## 3. Add the upstream check

Create a concrete artifact (test, rule, hook, AC) at the responsible station. It must fail against the code before the fix — verify this. Do not fix the bug yet; the check comes first.

## 4. Fix the bug

Route the fix through the normal line: add the failing test → implement the fix → run gates → review → merge.

## 5. Log the escape

Append to `docs/field-returns.md`:

```markdown
## <yyyy-mm-dd> — <title>
- Impact: <what broke, severity>
- Station: <1–5>
- Why it escaped: <root cause, one sentence>
- Upstream check: <file/line or rule description>
- Fix: <commit hash or PR link>
```

## Done when

- Impact is stabilized. Paste the rollback or mitigation command and its output.
- The escape is classified to the correct station. Show the classification decision.
- An upstream check exists and fails against the pre-fix code. Paste the failure output.
- The fix is routed through the normal line and merged. Show the merge commit.
- The escape is logged in `docs/field-returns.md`. Show the appended entry.
