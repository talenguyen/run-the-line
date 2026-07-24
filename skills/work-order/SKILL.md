---
name: work-order
description: Turn a vague ask into a verifiable work order with business rules, acceptance criteria, edge cases, and off-limits. Stop for human approval before any design or code. Use at the start of every feature or change.
---

## Mode

Check `AGENTS.md` project-profile for `Mode:`. Default is `human`.

- **human** — stop and wait for human approval at every checkpoint.
- **auto** — run a gap scan before writing the work order, then self-review at each checkpoint. Only stop for human if: a security boundary, auth mechanism, data-handling model, or off-limits constraint changes.

## Prerequisites

Verify `AGENTS.md` exists at the repo root. If not found, stop and output:

> "AGENTS.md not found. The repo has not been prepared for the line. Stop. Tell the user to start with the setup skill (see README.md for the pipeline order), then return here."

Do not proceed until AGENTS.md exists.

## Guardrails

- Keep the work order shorter than the code would be. It defines what correct looks like, not how to build it.
- Number business rules (BR-1, BR-2, …). Number acceptance criteria (AC-1, AC-2, …). Each AC must reference the BR it verifies.
- Every edge case must be a planned test or a noted inspection check.
- Use the exact section headers from the Output format template. Do not substitute your own section names.

## Procedure

**Use the exact template from Output format below.** Do not rename, reorder, or omit any section.

1. **State the ask back** in 1–2 sentences. Send it to the human.
   **Do nothing else until the human replies with explicit confirmation.**
   This is a hard gate. No clarifying questions. No codebase search. No gap scan. No assumptions. Just the restatement and the wait. If you ask a question or take any other action before the human confirms, you have violated this step.
   - **auto mode:** After stating the ask, continue to step 2.

2. **Search the codebase for factual answers.** Before asking the human anything, inspect the codebase: config files, existing patterns, auth setup, framework settings, existing tests. Never ask about facts you can look up — field names, config values, IP sources, auth field names, file paths. Only ask the human about decisions (tradeoffs, policy, scope). When a fact is unclear even after searching, make a reasonable, low-risk assumption and document it in the Assumptions section.

3. **Fill remaining gaps.** Follow the Elicitation rules below. In auto mode, also run the Gap scan (see Gap scan section).

4. **Declare goals and non-goals** in the `## Goals / Non-goals` section. What this feature does and does not do.

5. **Write business rules** in the `## Business rules` section. One testable, observable behavior per line. Number them BR-1, BR-2, etc. No implementation details. Write at least 3.

6. **Write acceptance criteria** in the `## Acceptance criteria` section. At least 3 checkboxes using `- [ ]` format. Number them AC-1, AC-2, etc. Each must reference the business rule it verifies (e.g., "Verifies BR-2").

7. **List edge cases** in the `## Edge cases` section. Cover all four categories. If a category doesn't apply, write "N/A — \<reason\>":
   - Concurrency (races, duplicate events, parallel operations)
   - Boundary conditions (zero, empty, max-length, overflow)
   - Missing or invalid inputs (null, undefined, wrong type, malformed)
   - Clock skew / time zones

8. **Declare off-limits** in the `## Off-limits` section. State what the agent must not touch: existing auth, new dependencies. Be specific — name files, modules, or constraint types, not vague categories.

9. **State assumptions** in the `## Assumptions` section. For anything not clarified, write a labeled, low-risk assumption.

10. **Self-review.** Re-read the work order. Ask: "What would make this correct-looking but wrong?" Fix what you find.

11. **Stop for approval.** Present the work order to the human. Follow the Stop for approval section below for your mode.

### Elicitation rules (apply only after step 1 confirmation, during steps 2–9)

- **Search the codebase before asking the human.** Ask only about decisions (tradeoffs, policy, scope), not facts (config values, field names, framework settings, existing patterns).
- **human mode:** Ask the human only when the answer changes: public behavior, a security boundary, data handling, a failure mode, or existing behavior that must stay unchanged. Ask one question at a time. Propose a recommended answer.
- **auto mode:** Run the gap scan. Batch all unresolved gaps. Propose an answer for each. Human responds once. After gaps are resolved, proceed without further stops (self-review checkpoints only).
- Stay on *what* and *why*. Stop if you reach for data structures or function names.

## Gap scan (auto mode only)

Run during gap-fill (Procedure step 3). Check every category below against the ask. For each gap:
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

## Output format

Use this exact template. Do not rename, reorder, or omit any section:

```markdown
# Work Order: <title>

## Context
<!-- Restate the ask in 1–2 sentences. Get human confirmation before writing anything else. -->

## Goals / Non-goals
- Goal: <what this feature does>
- Non-goal: <what this feature explicitly does NOT do>
- ...

## Business rules
1. BR-1: <testable rule — observable behavior>
2. BR-2: ...
3. BR-3: ...

## Acceptance criteria
<!-- At least 3. Each must reference the business rule it verifies. -->
- [ ] AC-1: <outcome a stranger could verify> (Verifies BR-<N>)
- [ ] AC-2: ...
- [ ] AC-3: ...

## Edge cases
<!-- Cover all four categories below. Write "N/A — <reason>" if a category doesn't apply. -->
- **Concurrency:** <races, duplicate events, parallel operations>
- **Boundary conditions:** <zero, empty, max-length, overflow>
- **Missing or invalid inputs:** <null, undefined, wrong type, malformed>
- **Clock skew / time zones:** <...>

## Off-limits
- <file paths, module names, constraint types — be specific>

## Assumptions (labeled, low-risk)
- <...>
```

## Done when

- **human mode:** Human has confirmed the ask is correct. Paste their confirmation.
- **auto mode:** Gap scan completed. All 8 categories checked. Unresolved gaps presented to human and resolved. Paste the gap scan log.
- Goals and non-goals are stated. Non-goals prevent scope creep.
- Business rules are numbered (BR-1, BR-2, …) and there are at least 3. Acceptance criteria are numbered (AC-1, AC-2, …), there are at least 3, and each references the business rule it verifies. Count them and show they match.
- Edge cases cover all four categories: concurrency, boundary conditions, missing/invalid inputs, clock skew/time zones.
- Off-limits are concrete enough to review against.
- **human mode:** Human has approved the work order. Paste their approval.
- **auto mode:** Self-review checklist completed with no safety-boundary stops. Paste the checklist.
- `docs/work-order.md` exists and contains the full work order with all 7 sections (Context, Goals/Non-goals, Business rules, Acceptance criteria, Edge cases, Off-limits, Assumptions). Paste the file path.

## Stop for approval — work order

### auto mode

Run the self-review checklist. Log each item as PASS/FAIL. Fix any FAIL before proceeding.

Do not present the work order for approval. Do not ask "ready to proceed?" or "approve?".

Stop for human only if: a security boundary, auth mechanism, or data-handling model change is proposed.

Self-review checklist:
- [ ] Every business rule maps to at least one acceptance criterion. Count them.
- [ ] Edge cases cover: concurrency, boundary conditions, missing inputs, clock skew.
- [ ] Off-limits are concrete (file paths, module names, constraint types — not vague categories).
- [ ] Re-read the work order. Ask: "What would make this correct-looking but wrong?" Fix anything found.
- [ ] No security boundary, auth mechanism, or data-handling model change is proposed. If one is, stop for human.

When all items pass: write the work order to `docs/work-order.md`. Then proceed to `plan-parts`.

### human mode

Present the work order and stop. Do not continue:

> "N rules, M acceptance criteria, P edge cases. Approve, or what should change?"

After approval, write the work order to `docs/work-order.md`. Then proceed to `plan-parts`.