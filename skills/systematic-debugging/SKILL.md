---
name: systematic-debugging
description: Systematic debugging methodology. Use when encountering ANY bug, test failure, crash, or wrong behavior. Must complete Phase 1 (root cause) before touching code. Use when run-task is stuck on a failing test, when inspect finds a logic bug, or when a defect escapes to production.
---

## Core Principle

```
NO CODE FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST.
Fix root cause, not symptoms.
```

Do not propose fixes until Phase 1 is complete.

## Guardrails

- Never skip phases. Run them in order.
- Never fix without a regression test that fails against the current code.
- Never leave debug code in the repo. Clean up after Phase 5.

## When to use this skill

Use for ANY technical issue:

- Test failures
- App crashes or runtime errors
- Wrong behavior or unexpected output
- Build failures
- Performance regressions
- Gate failures (lint, type-check) with unclear cause

**ESPECIALLY use when:**
- Under time pressure (emergencies make guessing tempting)
- "Just one quick fix" seems obvious
- You have already tried multiple fixes that did not work
- You do not fully understand the issue

## Phase 1: Build a feedback loop

Build a tight loop before investigating. Do not debug without a loop.

Check your loop against these criteria:

| Criterion | Good | Bad |
|---|---|---|
| **Runs unattended** | One command, no manual steps | "Open app → login → click 5 times → see if error" |
| **Fast** | Under 10 seconds | Over 1 minute |
| **Deterministic** | RED every run | Sometimes RED, sometimes GREEN |
| **Asserts the correct symptom** | Exact error message match | "Doesn't crash" |

### Ways to construct a loop — try in this order:

1. **Failing unit test** — best approach. Run one specific test in a loop.
2. **Scripted reproduction** — a shell script that triggers the bug and checks output.
3. **Watch + assert** — re-run the build/tool and grep for the failure.
4. **Log dump loop** — trigger bug, capture logs, search for the error.

### Loop construction checklist:

- [ ] One command reproduces the bug every time.
- [ ] Output clearly shows RED (failure) vs GREEN (pass).
- [ ] No manual steps required between runs.

### When you cannot build a loop

Stop. State clearly: cannot build a loop. Reason: X. Propose:
- Need access to the environment where the bug reproduces.
- Need log files from the failing run.
- Need permission to add temporary instrumentation.

**Do not proceed to Phase 2 without a tight loop.**

## Phase 2: Reproduce and minimize

### Reproduce

Run the feedback loop from Phase 1. Confirm it goes RED — the bug appears.

Checklist:
- [ ] Loop produces the exact failure the user described.
- [ ] Bug is reproducible across multiple runs.
- [ ] Exact symptom captured (error message, stack trace, wrong output).

### Minimize

Remove one element at a time. Re-run the loop after each cut. Keep only what is load-bearing — necessary for the bug to appear.

```
Bug: App crashes when clicking "Save" button on Settings screen

Minimization log:
1. Remove network call → still crashes → network is NOT the cause
2. Remove database write → still crashes → NOT database
3. Remove 9 of 10 data fields → still crashes → data fields NOT the cause
4. Remove ViewModel, call logic directly → still crashes → NOT ViewModel
5. Replace "Save" button with plain text → NO CRASH → BUTTON is trigger

→ Minimal repro: 1 component + 1 button + onClick calling function X
```

Stop when every remaining element is load-bearing — removing any one makes the bug disappear.

## Phase 3: Hypothesize

Generate 3-5 ranked hypotheses before testing any of them.

Each hypothesis must be falsifiable (provable wrong):

> Format: "If X is the cause, then changing Y will make the bug disappear OR changing Z will make it worse."

Example:
```
Bug: API call returns data but UI does not update

Hypothesis #1 (highest): If the state update is swallowed by scope cancellation,
  scope is cancelled, then adding a log before the state emission will
  show it is NOT reached → bug disappears when using a wider scope.

Hypothesis #2: If the API response parser silently returns null,
  then logging the raw response will show null → bug disappears
  when adding a null guard.

Hypothesis #3: If a race condition between two async calls causes
  the state to be overwritten, then adding a delay to one call will
  make the bug consistent → bug disappears when sequencing calls.
```

**Show the ranked list to the user before testing.** They often have domain knowledge that re-ranks instantly. Do not block — if the user is unavailable, rank yourself and proceed.

## Phase 4: Instrument

Probe each hypothesis. Change one variable at a time.

### Tool preference:

1. **Debugger / breakpoint** — best if the environment supports it. Inspect variable values, step through code. One breakpoint beats ten print statements.
2. **Targeted logging** — when a debugger is unavailable. Use a unique prefix tag for easy cleanup later: `[DEBUG-a4f2]`. Log purposefully, not "log everything and grep."
3. **Inline assertions** — add temporary assertions that crash immediately when a condition is violated.
4. **Test isolation** — extract the suspected code into a focused unit test.

### Rules:

- Each probe answers ONE specific question.
- After each probe, evaluate: hypothesis confirmed or eliminated?
- Do not change multiple variables at once.

## Phase 5: Fix and regression test

### Write the regression test before the fix

```text
1. Write test describing the bug → must FAIL with current code (RED).
2. Run test → RED (confirms the bug is captured).
3. Fix the root cause.
4. Run test → GREEN.
5. Re-run the original Phase 1 feedback loop → GREEN.
```

### Only write a regression test if there is a correct seam

Check for a correct seam. A correct seam exercises the real bug pattern at the call site. Skip the regression test if the only available seam is too shallow (unit test for a single caller when the bug needs multiple callers) — a shallow test gives false confidence.

Document the absence if no correct seam exists. Flag it — the architecture prevents locking down this bug.

## Phase 6: Cleanup and post-mortem

### Cleanup (required before declaring done)

- [ ] Original Phase 1 feedback loop no longer reproduces the bug.
- [ ] Regression test passes (or absence of seam is documented).
- [ ] ALL debug logs removed. Verify: search the codebase for your debug prefix.
- [ ] ALL throwaway code removed (test scripts, temporary assertions, debug interceptors).
- [ ] Correct hypothesis recorded in the commit message: `Fix: <bug> — root cause: <hypothesis>`.

### Post-mortem: ask "What would have prevented this bug?"

- Could this bug have been caught by a unit test? → Add the test.
- Could this bug have been caught by a lint rule or type system? → Add the rule.
- Was this bug caused by unclear architecture? → Flag for refactor.
- Was this bug caused by missing validation? → Add the validation.

## Red Flags — STOP and return to Phase 1

If you catch yourself thinking any of these, stop immediately:

- "Quick fix for now, investigate later"
- "Just try changing X and see if it works"
- "Fix multiple things at once to save time"
- "It is probably X, let me fix that"
- "I do not fully understand but this might work"
- "One more fix attempt" (when already tried 2+)

### If 3+ fix attempts have failed

Question the architecture. Stop and flag to the human. The architecture may need to change.

## When to route back

| After debugging | Route to |
|---|---|
| Root cause found, fix committed | Return to `run-task` or `field-return` |
| Bug caused by missing spec | Route to `work-order` to add the missing rule |
| Architecture is the root cause | Flag for `refactor`, create a refactor task |
| Cannot build a feedback loop | Stop for human with the reason |

## Done when

- Phase 1 feedback loop was built and produces RED. Paste the command and output.
- Phase 2 minimal repro exists. Show what elements were removed and what remains.
- Phase 3 hypotheses are ranked. Paste the list.
- Phase 4 correct hypothesis was confirmed. Show the instrument output that confirmed it.
- Phase 5 regression test is written, was RED, is now GREEN. Paste all three outputs.
- Phase 6 cleanup is complete. Paste the grep output showing zero debug artifacts.
- Root cause is documented in the commit message. Paste the commit message.
- Post-mortem question was answered. State what would have prevented this bug.

Proceed to the skill that invoked debugging (`run-task`, `field-return`, or `inspect`).
