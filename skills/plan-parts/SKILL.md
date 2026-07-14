---
name: plan-parts
description: Split an approved work order into independently-testable parts, each with its own acceptance criteria, and draw the acyclic dependency graph. Use after the work order is approved.
---

## Guardrails

- Never skip the Line vs R&D classification — unknown shapes must not go through spec→plan→tasks.
- Never add guessed dependencies — a part depends only on types, data, or interfaces it consumes.
- Every business rule from the work order must land in exactly one part.

## Line or R&D? — decide first

Classify the feature before designing:

- **Line part (well-defined):** the shape is clear, inputs/outputs are known. Proceed below to split into parts.
- **Exploratory (unknown shape):** you cannot predict what the solution looks like. Do NOT force it through spec→plan→tasks. Work it turn-by-turn with the human (conductor mode — ask one question, try one small experiment, report back). Once the shape is known, write it up as a spec section and then put it on the line.

Record which items are Line vs R&D in the plan under "Line vs R&D."

## Procedure

1. **Read the approved work order.** Every business rule and acceptance criterion must land in exactly one part.
2. **Identify seams.** Split at natural boundaries: pure logic vs. persistence vs. wiring vs. admin paths vs. endpoints.
3. **Draft each part:**
   - Short name and one-line purpose.
   - Which business rules from the work order it covers.
   - Its own acceptance criteria — a subset of the feature's criteria.
   - Its dependencies — list other parts whose types, data, or interface it consumes.
4. **Draw the dependency graph.** Use mermaid or a text diagram.

## Decomposition rules

- Each part must have at least one acceptance criterion testable in isolation. Split until every part does.
- Each part must be small enough for a focused review. If the diff would exceed ~100 lines, split further.
- A part depends on another only when it consumes that part's types, data, or interface. Do not add guessed dependencies.
- If a business rule from the work order cannot be placed in any part, the work order is incomplete. Stop and report the missing rule to the human.

## Output format

```markdown
# Implementation Plan: <feature>

## Line vs R&D
- Line: <parts that go through spec→plan→tasks>
- R&D: <items to work conductor-mode, then write spec>

## Parts

### Part A: <name>
Covers rules: X, Y.
Depends on: nothing.
Acceptance:
- [ ] <criterion A1>
- [ ] <criterion A2>

### Part B: <name>
Covers rules: Z.
Depends on: A.
Acceptance:
- [ ] <criterion B1>

## Dependency graph
```mermaid
graph LR
    A[A. name] --> B[B. name]
```

Text form: A → B.

## Ready set
Start: {A}. After A merges: {B}.
```

## Sequential-first rule

Run parts one at a time, even when the graph permits parallel work. Only fan out when the single-agent line has been reliable for at least a week without a defect escape.

## Done when

- Every business rule from the work order maps to exactly one part. Show the mapping.
- Each part has at least one acceptance criterion testable in isolation. Count them.
- The dependency graph has no cycles. Paste the mermaid or text diagram.
- Line vs R&D classification is recorded for every item.
- Human has confirmed the plan. Paste their confirmation.

## Stop for confirmation

Present the plan to the human. After confirmation, proceed to `skills/make-tasks/SKILL.md`.
