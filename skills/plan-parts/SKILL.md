---
name: plan-parts
description: Split an approved work order into independently-testable parts, each with its own acceptance criteria, and draw the acyclic dependency graph. Use after the work order is approved.
---

## Mode

Check `AGENTS.md` project-profile for `Mode:`. Default is `human`.

- **human** — stop and wait for human confirmation.
- **auto** — run the self-review checklist. Log the result. Proceed unless a safety boundary is hit.

## Prerequisites

Verify `AGENTS.md` exists at the repo root. If not found, stop and output:

> "AGENTS.md not found. The repo has not been prepared for the line. Stop. Tell the user to start with the setup skill (see README.md for the pipeline order), then return here."

Do not proceed until AGENTS.md exists.

## Guardrails

- Never skip the Line vs R&D classification — unknown shapes must not go through spec→plan→tasks.
- Never add guessed dependencies — a part depends only on types, data, or interfaces it consumes.
- Every business rule from the work order must land in exactly one part. A rule cannot be split across parts. If a rule seems to span multiple parts, stop and return to the work order — break the rule into finer-grained rules there before proceeding.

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
4. **Cross-check the 1:1 rule mapping.** List every business rule from the work order. Verify each appears in exactly one part's "Covers rules." If any rule appears in 0 or 2+ parts, re-split. Do not proceed until every rule is assigned to exactly one part.
5. **Record architecture decisions.** When a part has ≥2 viable approaches, or the dependency direction is not obvious, write a decision record: what was chosen, the alternative considered, and why the alternative was rejected.
6. **Draw the dependency graph.** Use mermaid or a text diagram.

## Decomposition rules

- Each part must have at least one acceptance criterion testable in isolation. "Testable in isolation" means the criterion can be verified with the part's dependencies replaced by stubs, mocks, or fakes — no other part needs to be implemented and running first. An AC that requires another part's code to be deployed or running is not testable in isolation. Split until every part has at least one such AC.
- Each part must be small enough for a focused review. Estimate the diff for every part as a concrete number. If the diff exceeds ~100 lines, split further and record the split in Architecture decisions with the reason.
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
Line diff estimate: <number> lines.
Depends on: nothing.
Acceptance:
- [ ] <criterion A1>
- [ ] <criterion A2>

### Part B: <name>
Covers rules: Z.
Line diff estimate: <number> lines.
Depends on: A.
Acceptance:
- [ ] <criterion B1>

## Business rule mapping
Each rule maps to exactly one part. No rule appears in two parts.

| Rule | Part |
|------|------|
| Rule X | A |
| Rule Y | A |
| Rule Z | B |

## Dependency graph
```mermaid
graph LR
    A[A. name] --> B[B. name]
```

Text form: A → B.

## Architecture decisions
Record decisions when a part has ≥2 viable approaches or the dependency direction is not obvious. Skip for trivial single-approach parts.

Format: **AD{N}:** <decision>. Alternative: <the other way>. Rejected — <reason>.

Example:
- **AD1:** Part A (counter) before Part B (middleware). Alternative: build middleware first with mock counter. Rejected — counter is the narrowest contract, less likely to change.

## Ready set
Start: {A}. After A merges: {B}.
```

## Sequential-first rule

Run parts one at a time, even when the graph permits parallel work. Only fan out when the single-agent line has been reliable for at least a week without a defect escape.

## Done when

- Every business rule from the work order maps to exactly one part. The "Business rule mapping" table shows the 1:1 mapping. Cross-check: count all rules in the work order and verify each appears in exactly one part's "Covers rules."
- Each part has a concrete line diff estimate ≤ ~100 lines (no placeholders like "~N"). Any part exceeding ~100 lines is split and the split is recorded in Architecture decisions.
- Each part has at least one acceptance criterion testable in isolation (verifiable with dependencies mocked; no AC requires another part to be running). Count them.
- The dependency graph has no cycles. Paste the mermaid or text diagram.
- Line vs R&D classification is recorded for every item.
- Architecture decisions recorded for any non-trivial approach choice. If none, note "No ADs — all approaches are single-path."
- **human mode:** Human has confirmed the plan. Paste their confirmation.
- **auto mode:** Self-review checklist completed. No R&D items in auto path (or escalated). Paste the checklist.
- `docs/plan.md` exists and contains the full implementation plan. Paste the file path.

## Stop for confirmation

### auto mode

Run the self-review checklist. Log the result. Do not stop unless a safety boundary is hit.

Self-review checklist:
- [ ] Every business rule from the work order maps to exactly one part. Count all rules and verify each appears in exactly one part's "Covers rules."
- [ ] Each part has a concrete line diff estimate ≤ ~100 lines (no placeholders). Any part exceeding ~100 lines is split and the split is recorded in Architecture decisions.
- [ ] Each part has at least one acceptance criterion testable in isolation (verifiable with dependencies mocked; no AC requires another part to be running). Count them.
- [ ] The dependency graph has no cycles. Verify and paste the diagram.
- [ ] Line vs R&D classification is recorded for every item. If any item is R&D, do NOT proceed in auto mode — stop for human.
- [ ] No part depends on a part that does not produce the type, data, or interface it consumes.
- [ ] Architecture decisions exist for every non-trivial approach choice. Each AD has: decision, alternative, rejected reason.

After self-review passes, write the plan to `docs/plan.md`. Then proceed to `make-tasks`.

### human mode

Present the plan to the human. After confirmation, write the plan to `docs/plan.md`. Then proceed to `make-tasks`.