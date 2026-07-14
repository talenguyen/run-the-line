You are fixing a skill file to pass behavioral assertions.

## Skill to fix
skills/work-order/SKILL.md

## Current static score
85/85

## Failing behavioral assertions
  [wo-2] Work order has all required sections
       Reason: check failed
  [wo-4] At least 3 acceptance criteria, each maps to a business rule
       Reason: check failed
  [wo-5] Edge cases cover concurrency, boundaries, missing inputs
       Reason: check failed

## Current SKILL.md
```markdown
---
name: work-order
description: Turn a vague ask into a verifiable work order with business rules, acceptance criteria, edge cases, and off-limits. Stop for human approval before any design or code. Use at the start of every feature or change.
---

## Guardrails

- Keep the work order shorter than the code would be. It defines what correct looks like, not how to build it.
- Every business rule must have a matching acceptance criterion. Every edge case must be a planned test or a noted inspection check.

## Procedure

1. **State the ask** in 1–2 sentences. Send it back to the human. Do not continue until the human replies with explicit confirmation. A correction alone is not confirmation — restate with the correction applied and ask again. Paste the confirmed ask into the Ask section.
2. **Declare goals and non-goals.** What this feature does and does not do. Non-goals prevent scope creep.
3. **Write business rules.** One testable, observable behavior per line. No implementation details.
4. **Write acceptance criteria.** At least 3 checkboxes. Each references the business rule number it maps to. A stranger must be able to verify each box.
5. **List edge cases** grouped under Concurrency, Boundaries, and Missing inputs.
6. **Declare off-limits.** State what the agent must not touch: existing auth, new dependencies, multi-node coordination. Make each off-limit concrete enough to review against.
7. **State assumptions.** For anything not clarified, write a labeled, low-risk assumption and move on. Do not ask the human about it.
8. **Self-review.** Before presenting, re-read the work order and ask: "What would make this correct-looking but wrong?" Fix what you find.

## Elicitation rules

- Ask the human only when the answer changes: public behavior, a security boundary, data handling, a failure mode, or existing behavior that must stay unchanged.
- Ask one question at a time. Propose a recommended answer.
- Search the codebase for facts. Only ask the human about decisions.
- Stay on *what* and *why*. Stop if you reach for data structures or function names.

## Output format

```markdown
# Work Order: <title>

## Ask
<confirmed ask, 1–2 sentences>

## Goals / Non-goals
- Goal: <what this feature does>
- Non-goal: <what this feature explicitly does NOT do>
- ...

## Business rules
1. <testable rule — observable behavior>
2. ...

## Acceptance criteria
- [ ] <outcome a stranger could verify> → Rule #N
- [ ] ...

## Edge cases
### Concurrency
- <...>
### Boundaries
- <...>
### Missing inputs
- <...>

## Off-limits
- <...>

## Assumptions (labeled, low-risk)
- <...>
```

## Done when

- Human has confirmed the ask is correct. The confirmed ask appears in the Ask section. Paste the human's confirmation below it.
- Goals and non-goals are stated. Non-goals prevent scope creep.
- At least 3 acceptance criteria. Each references a specific business rule number. Every business rule has a matching acceptance criterion. Count them and show they match.
- Edge cases cover concurrency, boundaries, and missing inputs.
- Off-limits are concrete enough to review against.
- Assumptions are labeled and low-risk.
- Human has approved the work order. Paste their approval.

## Stop for approval — work order

Present the work order and stop. Do not continue:

> "N rules, M acceptance criteria, P edge cases. Approve, or what should change?"

After approval, proceed to `skills/plan-parts/SKILL.md`.
```

## Instructions
1. Read the current SKILL.md above.
2. For each failing assertion, make the MINIMAL change to fix it.
3. Keep the skill concise — prefer deleting over adding.
4. Do NOT wrap output in markdown code blocks. Do NOT add any explanation.
5. Output ONLY the corrected SKILL.md text, starting from the YAML frontmatter (---).
