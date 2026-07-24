[![skills.sh](https://skills.sh/b/talenguyen/run-the-line)](https://skills.sh/talenguyen/run-the-line)

# Run the Line

**A structured pipeline for AI coding agents.** Take a vague feature ask → verifiable work order → TDD plan → implementation with gates → review → merge. Six stations, two human approval stops, zero bypassed hooks.

These skills follow the [Agent Skills standard](https://agentskills.io) — each is a self-contained folder with a `SKILL.md` file containing YAML frontmatter and actionable instructions.

## Install

### Via `npx skills add`

```bash
npx skills add talenguyen/run-the-line
```

This clones the repo and registers all skills. The `skills` CLI reads `skills.sh.json` for grouping.

### Via install script (full bootstrap)

```bash
bash install.sh /path/to/your-project
```

Installs skills into `.agents/skills/run-the-line/` — all skill directories, `tools/`, this `README.md`, and `docs/tutorial-python.md`. Copies `.pi/agents/` definitions for sub-agent delegation. Scaffolds `docs/{specs,plans,tasks}` and injects rules + project profile into `AGENTS.md`.

## Pipeline

### Main line (run in order)

| # | Skill | What it does |
|---|-------|-------------|
| 1 | `setup-line` | Set up isolation, install pre-commit gates, bootstrap agent defs. Run once per repo. |
| 2 | `work-order` | Vague ask → verifiable work order. **Stop for approval.** |
| 3 | `plan-parts` | Split into testable parts, draw dependency graph. |
| 4 | `make-tasks` | Create task artifacts. **Stop for approval.** |
| 5 | `project-loop` | Loop: pick ready task → run-task → inspect → cleanup → repeat. |
| 5 | `run-task` | One task, TDD: failing test → implement → gates → commit. |
| 5 | `inspect` | Review diff against work order, merge when green. |
| 6 | `field-return` | Defect escaped: classify station, add upstream check, log it. |

### Cross-cutting (use as needed)

| Skill | Use when |
|-------|----------|
| `delegate` | Spawning sub-agents — isolation, contract, supervision, cleanup |
| `refactor` | Improving code structure without changing behavior |
| `systematic-debugging` | Test failure, crash, or bug — root cause before any fix |

## Cheat sheet

```
                               ┌──────────────┐
Vague ask ──▶  1. setup-line   │  Once per    │
               (repo ready)    │  repo        │
                               └──────────────┘
                                       │
                               ┌───────▼──────┐
               2. work-order   │  Stop for      │
               (WHAT to build) │  approval ✅   │
                               └───────┬──────┘
                                       │
                               ┌───────▼──────┐
               3. plan-parts   │  HOW to      │
               4. make-tasks   │  split       │
                               │  Stop for     │
                               │  approval ✅  │
                               └───────┬──────┘
                                       │
                           ┌───────────▼───────────┐
                           │  5. project-loop      │
                           │  ┌─ run-task (TDD) ─┐ │
                           │  ├─ inspect (review)─┤ │
                           │  └─ merge ──────────┘ │
                           └───────────┬───────────┘
                                       │
                               ┌───────▼──────┐
               6. field-return │  Defect      │
               (escape → fix)  │  escaped     │
                               └──────────────┘
```

## Rules

1. **Tests first.** Write a failing test before implementation.
2. **Never bypass hooks.** No `--no-verify`. Fix the code, not the config.
3. **Never edit gate config or delete/weaken a test to pass.**
4. **Stop for human approval at two checkpoints:** work order, task list.
5. **Isolate before unattended runs.** Throwaway branch, no prod credentials.
6. **Read code before editing.**
7. **Show evidence.** Paste command output.

---

# Running the Line
## A shipping engineer's guide to agentic coding

> **The whole idea in one line:** Your output is no longer the code. It's the line that produces the code — and a good line kills every defect at the station that made it, before it can travel downstream and get expensive.

---

## Read this first

If you only take three things from this guide, take these:

1. The bottleneck is moving from writing code to defining correctness and verifying output.
2. The highest-leverage change is not "better prompting." It's adding quality gates before code reaches review or production.
3. Start with one real repo and one small task. You do not need a grand rollout to get value.

This guide is organized in four moves: the shift, the five stations, one concrete walkthrough, and a first-week rollout.

---

## 1. The jump already happened

For thirty years the hard part of software was *production*: turning a clear idea into correct syntax. That part is much cheaper now. In many everyday tasks, an agent writes the function faster than you can describe it cleanly.

So the bottleneck didn't slowly drift. It jumped — once, hard — from *making* the code to *being sure the code is right and was the right thing to make at all.* Generation got cheaper. Verification, judgment, and direction matter more.

This breaks the two reflexes most engineers still run on:

- **Babysitting** — prompt, watch, correct, prompt again. You've just made yourself a slower autocomplete.
- **Vibe merging** — prompt, glance, ship. Fast until a defect you never inspected surfaces in production three weeks later.

Both fail for the same reason: they treat the agent's output as the thing to manage. The thing to manage is the *line the output travels down.*

---

## 2. You run the line, you don't make the part

| Term | Meaning here |
|------|--------------|
| **Work Order** | The written spec that defines "correct" before anything is built |
| **The Part** | The implementation, tested against the work order |
| **Andon Cord** | A stop-the-line quality gate; in software, this is usually hooks and automated checks |
| **Inspection** | Final human review before shipping |
| **Field Returns** | Production failures that should feed back into upstream checks |

A factory manager does not hand-weld each chassis. They design the line, put a quality check at every station, and then watch the gauges. If welds start failing, they don't grab a torch — they fix the welding station so the next thousand welds come out right.

That is your job now.

> **A defect gets more expensive at every station it survives. So each station must catch its own defects — and never pass one downstream.**

| Where the same class of bug gets caught | What it costs you |
|------------------------------------------|-------------------|
| In the spec, before any code | a sentence rewritten |
| By a test, as the agent writes it | the agent fixes itself, 30 seconds, no human |
| By a pre-commit hook | 8 seconds, agent reads the error and retries |
| In PR review | your afternoon, a round-trip, context reload |
| In production | three weeks later, an incident, a customer, your weekend |

Every technique in this guide exists for one reason only: **move the catch as far left on that table as possible.**

---

## 3. The five stations

```text
  WORK ORDER  →   THE PART   →  ANDON CORD  →  INSPECTION  →  FIELD
   (spec)         (tests)        (hooks)        (PR review)    (prod)
   catches:       catches:       catches:       catches:       catches:
   "wrong         logic &        lint, types,   spec drift,    everything
    thing"        behavior       secrets,       judgment       you missed
                  defects        formatting     calls
```

### Station 1 — The Work Order (spec)

Catches the single most expensive defect: **building the wrong thing correctly.**

```markdown
## Task: [what]
### Business rules
1. [testable rule]
### Acceptance criteria
- [ ] [observable outcome]
### Edge cases
- [the thing that breaks at 2am]
### Off-limits
- [the constraint the agent must not cross]
```

### Station 2 — The Part (TDD + the plan)

Make the agent produce a test plan from your business rules and stop — before it writes a line of implementation. This is your cheapest, highest-value intervention in the entire flow.

```text
You:    here are the business rules. Produce a TDD plan as a checklist.
        Do NOT implement yet.
Agent:  [checklist of test → behavior pairs]
You:    [read it in 60 seconds — this is the leverage point]
        "missing the concurrent-refresh case. add it. then implement."
```

### Station 3 — The Andon Cord (pre-commit hooks)

Lint, format, type-check, secret-scan. They catch cheap, mechanical defects in seconds. **Any check you expect the agent to self-correct must fail hard, not warn softly.** Agents walk past warnings.

Do the **ratchet**: baseline existing violations, gate only net-new code, tighten one rule per week.

### Station 4 — Inspection (PR review)

Not "read everything." It's narrow: *does this match the work order, and are the judgment calls sound?* If you're reading 400 lines line-by-line, an upstream station is leaking.

### Station 5 — Field Returns (production)

When a defect reaches production, the response isn't "fix the bug" — it's **"which upstream station should have caught this?"** Add the check so that class of defect dies at its station forever.

---

## 4. Find your leak

Don't build all five stations at once. Find the one leaking the most expensive defects *this week* and fix that station first.

| If your agent's PRs keep... | The leak is at... | Build this first |
|------------------------------|-------------------|------------------|
| solving a different problem than you meant | Work Order | acceptance-criteria checklists |
| being logically wrong but plausible-looking | The Part | TDD plan-approval gate |
| breaking lint/types/style, leaking secrets | Andon Cord | pre-commit hooks (ratcheted) |
| forcing you into hours of line-by-line review | Inspection (upstream leak) | tighten Stations 1–3 |
| surprising you in production | Field → upstream | add the missing test/rule |

---

## 5. One part down the line

A real task — JWT auth — traveling the line:

**Station 1 — Work Order.** You write: access token 15 min, refresh token single-use and rotates, reused refresh token revokes everything. *Caught: you almost wrote "refresh token valid 7 days" with no rotation — a session-hijack hole.*

**Station 2 — The Part.** Agent produces ten test→behavior pairs. You skim, reject once: "add concurrent-refresh." *Caught: the concurrency race — 60 seconds.*

**Station 3 — Andon Cord.** Type-checker fails: token compared as wrong type. Agent reads error, fixes it, re-runs green. *No human involved.*

**Station 4 — Inspection.** You check four acceptance boxes and one judgment call. Merge.

**Station 5 — Field.** Nothing. Which is the point.

---

## 6. The honest section

- **The line is for parts, not for R&D.** Greenfield architecture, "I don't know what I want yet" — hand-weld those in real-time, then put the well-defined implementation on the line.
- **Parallel agents usually move the bottleneck onto you, not off you.** Three PRs land at once on one human. Run sequential unless tasks share no files and a single-agent line is boringly reliable.
- **The work order is always yours.** You cannot automate deciding what's worth building and what "correct" means.
- **Station zero: isolate before you automate.** Agent runs sandboxed, least-privilege, no direct prod access, CI budget cap.

---

## 7. Your real first week

```text
Day 1 — Pick a live repo with working tests. Write a 5-line agent rules file.
Day 2 — Install pre-commit hooks: linter (net-new only), gitleaks.
Day 3 — Take one small task. Write acceptance criteria (3 boxes).
        Hand off: "produce a TDD plan, don't implement yet."
Day 4 — Reject the first plan once. Approve. Let the agent implement + gate + open PR.
Day 5 — Review against your 3 boxes. Merge. Write down the one leak.
```

Done when: you handed off a task, stepped away, and came back to a PR that passed its own gates and matched its own spec.

---

## Reference card

```text
THE LAW:  a defect costs more at every station it survives.
          build each station to kill its own defects.

STATIONS (left = cheap to catch, expensive if missed):
  1 Work Order    spec + acceptance criteria   catches "wrong thing"
  2 The Part      TDD plan → approve → tests    catches bad logic
  3 Andon Cord    pre-commit hooks, fail hard   catches mechanics
  4 Inspection    review spec-fit + judgment    catches drift
  5 Field         monitoring → feed back upstream

HANDOFF:  "Read the rules. Here's the spec. Produce a TDD plan.
           Do NOT implement yet."
          → reject once → "approved, implement test-first,
            run hooks, open a PR."

WHEN IT LEAKS:      push the catch left. don't compensate with heroics.
WHEN NOT TO:        R&D, unknown design, work that shares files across agents.
PARALLEL AGENTS:    not until a single-agent line has been boringly reliable
                    for a week.
ALWAYS YOURS:       the work order. what to build and what 'correct' means.
```

---

## Tutorial

Follow `docs/tutorial-python.md` — a walkthrough building an expense-tracker CLI from "I want to track my expenses" to merged code, through all six stations.

## Reference files

| File | Loaded by |
|------|-----------|
| `skills/setup-line/reference/perishable-ts.md` | `setup-line` — TypeScript gate configs |
| `skills/setup-line/reference/perishable-python.md` | `setup-line` — Python gate configs |
| `skills/inspect/reference/pr-body.md` | `inspect` — PR body template |

## Validation

```bash
bash tools/check-line.sh       # Self-check skill line
bash tools/check-line.test.sh   # Test suite
```

## Repo structure

```
├── skills/              ← each skill is a self-contained directory
│   ├── setup-line/      ├── work-order/     ├── plan-parts/
│   ├── make-tasks/      ├── run-task/       ├── project-loop/
│   ├── inspect/         ├── field-return/   └── refactor/
├── SKILL.md             ← entry point meta-skill
├── AGENTS.md            ← agent constraints + project profile
├── install.sh           ← full bootstrap installer
├── tools/               ← check-line.sh + tests
├── docs/                ← tutorial, task templates, field-returns log
├── skills.sh.json       ← skills.sh registry grouping
├── package.json
└── README.md            ← you are here
```

## License

MIT
