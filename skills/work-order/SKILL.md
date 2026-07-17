---
name: work-order
description: Turn a vague ask into a verifiable work order with business rules, acceptance criteria, edge cases, and off-limits. Stop for human approval before any design or code. Use at the start of every feature or change.
---

## Guardrails

- Keep the work order shorter than the code would be. It defines what correct looks like, not how to build it.
- Every business rule must have a matching acceptance criterion. Every edge case must be a planned test or a noted inspection check.
- Use the exact section headers from the Output format template. Do not substitute your own section names.

## Procedure

**Output format is mandatory.** Use the exact template from "Output format" below. Do not rename, reorder, or omit any section.

1. **State the ask** in 1–2 sentences in the `## Context` section. Send it back to the human. Do not continue until the human replies with explicit confirmation.
2. **Declare goals and non-goals** in the `## Goals / Non-goals` section. What this feature does and does not do.
3. **Write business rules** in the `## Business rules` section. One testable, observable behavior per line. No implementation details.
4. **Write acceptance criteria** in the `## Acceptance criteria` section. At least 3 checkboxes using `- [ ]` format. Each maps to a business rule.
5. **List edge cases** in the `## Edge cases` section. Include concurrency, boundary conditions, missing inputs, clock skew.
6. **Declare off-limits** in the `## Off-limits` section. State what the agent must not touch: existing auth, new dependencies.
7. **State assumptions** in the `## Assumptions` section. For anything not clarified, write a labeled, low-risk assumption.
8. **Self-review.** Re-read the work order. Ask: "What would make this correct-looking but wrong?" Fix what you find.

## Elicitation rules

- Ask the human only when the answer changes: public behavior, a security boundary, data handling, a failure mode, or existing behavior that must stay unchanged.
- Ask one question at a time. Propose a recommended answer.
- Search the codebase for facts. Only ask the human about decisions.
- Stay on *what* and *why*. Stop if you reach for data structures or function names.

## Output format

ALWAYS use this exact template. Do not rename, reorder, or omit any section:

```markdown
# Work Order: <title>

## Context
<1–2 sentences>

## Goals / Non-goals
- Goal: <what this feature does>
- Non-goal: <what this feature explicitly does NOT do>
- ...

## Business rules
1. <testable rule — observable behavior>
2. ...

## Acceptance criteria
- [ ] <outcome a stranger could verify>
- [ ] ...

## Edge cases
- <...>

## Off-limits
- <...>

## Assumptions (labeled, low-risk)
- <...>
```

## Done when

- Human has confirmed the ask is correct. Paste their confirmation.
- Goals and non-goals are stated. Non-goals prevent scope creep.
- Every business rule has a matching acceptance criterion. Count them and show they match.
- Edge cases cover concurrency, boundary conditions, and missing inputs.
- Off-limits are concrete enough to review against.
- Human has approved the work order. Paste their approval.

## Stop for approval — work order

Present the work order and stop. Do not continue:

> "N rules, M acceptance criteria, P edge cases. Approve, or what should change?"

After approval, proceed to `skills/plan-parts/SKILL.md`.
