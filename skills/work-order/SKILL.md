---
name: work-order
description: Turn a vague ask into a verifiable work order with business rules, acceptance criteria, edge cases, and off-limits. Stop for human approval before any design or code. Use at the start of every feature or change.
---

## Mode

Check `AGENTS.md` project-profile for `Mode:`. Default is `human`.

- **human** — stop and wait for human approval at every checkpoint.
- **auto** — run a gap scan before writing the work order, then self-review at each checkpoint. Only stop for human if: a security boundary, auth mechanism, data-handling model, or off-limits constraint changes.

## Guardrails

- Keep the work order shorter than the code would be. It defines what correct looks like, not how to build it.
- Every business rule must have a matching acceptance criterion. Every edge case must be a planned test or a noted inspection check.
- Use the exact section headers from the Output format template. Do not substitute your own section names.

## Procedure

**Use the exact template from Output format below.** Do not rename, reorder, or omit any section.

1. **State the ask** in 1–2 sentences in the `## Context` section.
   - **human mode:** Send it back to the human. Do not continue until the human replies with explicit confirmation.
   - **auto mode:** Run the gap scan below first. If any gap cannot be resolved from the codebase, present all unresolved gaps to the human as a single batch with proposed answers. Do not write the work order until gaps are resolved.
2. **Declare goals and non-goals** in the `## Goals / Non-goals` section. What this feature does and does not do.
3. **Write business rules** in the `## Business rules` section. One testable, observable behavior per line. No implementation details.
4. **Write acceptance criteria** in the `## Acceptance criteria` section. At least 3 checkboxes using `- [ ]` format. Each maps to a business rule.
5. **List edge cases** in the `## Edge cases` section. Include concurrency, boundary conditions, missing inputs, clock skew.
6. **Declare off-limits** in the `## Off-limits` section. State what the agent must not touch: existing auth, new dependencies.
7. **State assumptions** in the `## Assumptions` section. For anything not clarified, write a labeled, low-risk assumption.
8. **Self-review.** Re-read the work order. Ask: "What would make this correct-looking but wrong?" Fix what you find.

## Gap scan (auto mode only)

Run BEFORE writing the work order. Check every category below against the ask. For each gap:
- **Resolvable from codebase** → fill it, note the source file/line.
- **Not resolvable** → add to the batch with a proposed answer.

After scanning, present all unresolved gaps at once:

> "Found N gaps. Proposed answers below. OK to all, or which need changes?"

Do not write the work order until the human responds.

### Gap categories

| # | Category | Scan question |
|---|----------|---------------|
| G1 | **Platform** | Web, mobile, CLI, desktop, or library? If web: SPA, SSR, or API? |
| G2 | **Tech constraints** | Language, framework, must-use or must-avoid tooling? |
| G3 | **Users & interaction** | Who uses it? Single-user, multi-user, or system-to-system? Real-time or batch? |
| G4 | **Data & persistence** | Storage needed? Database, file, in-memory, external API? Schema known? |
| G5 | **Integration points** | External APIs, services, auth providers? Credentials needed? |
| G6 | **Non-functional** | Performance, scale, concurrency, latency expectations? |
| G7 | **Scope boundaries** | What is explicitly out of scope? What adjacent systems must not be touched? |
| G8 | **Failure modes** | What happens when things go wrong? Degrade, retry, alert, or crash? |

### Elicitation rules

- **human mode:** Ask the human only when the answer changes: public behavior, a security boundary, data handling, a failure mode, or existing behavior that must stay unchanged. Ask one question at a time. Propose a recommended answer.
- **auto mode:** Run the gap scan. Batch all unresolved gaps. Propose an answer for each. Human responds once. After gaps are resolved, proceed without further stops (self-review checkpoints only).
- Stay on *what* and *why*. Stop if you reach for data structures or function names.

## Output format

Use this exact template. Do not rename, reorder, or omit any section:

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

- **human mode:** Human has confirmed the ask is correct. Paste their confirmation.
- **auto mode:** Gap scan completed. All 8 categories checked. Unresolved gaps presented to human and resolved. Paste the gap scan log.
- Goals and non-goals are stated. Non-goals prevent scope creep.
- Every business rule has a matching acceptance criterion. Count them and show they match.
- Edge cases cover concurrency, boundary conditions, and missing inputs.
- Off-limits are concrete enough to review against.
- **human mode:** Human has approved the work order. Paste their approval.
- `docs/work-order.md` exists and contains the full work order. Paste the file path.
- **auto mode:** Self-review checklist completed with no safety-boundary stops. Paste the checklist.
- `docs/work-order.md` exists and contains the full work order. Paste the file path.

## Stop for approval — work order

### auto mode

Run the self-review checklist. Log each item as PASS/FAIL. Fix any FAIL before proceeding.

Do not present the work order for approval. Do not ask "ready to proceed?" or "approve?".

Stop for human only if: a security boundary, auth mechanism, or data-handling model change is proposed.

Self-review checklist:
- [ ] Every business rule maps to at least one acceptance criterion. Count them.
- [ ] Edge cases cover: concurrency, boundary conditions, missing inputs.
- [ ] Off-limits are concrete (file paths, module names, constraint types — not vague categories).
- [ ] Re-read the work order. Ask: "What would make this correct-looking but wrong?" Fix anything found.
- [ ] No security boundary, auth mechanism, or data-handling model change is proposed. If one is, stop for human.

When all items pass: write the work order to `docs/work-order.md`. Then proceed to `plan-parts`.

### human mode

Present the work order and stop. Do not continue:

> "N rules, M acceptance criteria, P edge cases. Approve, or what should change?"

After approval, write the work order to `docs/work-order.md`. Then proceed to `plan-parts`.
