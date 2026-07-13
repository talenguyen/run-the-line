# Running the Line, in Practice
## A project-level walkthrough (TypeScript reference stack)

> Companion to `running-the-line.md`. That document is the theory: the five
> stations and the cost model. This one is the wiring — how to take a whole
> feature (not one function) from a vague ask to merged code by running each
> part down the same line. Read `running-the-line.md` first; this tutorial
> assumes the station model and does not re-explain it.

---

## What this is, and what it is not

- It **is** a repeatable project loop you set up once and run many times:
  intake → plan → split into tasks → implement each task down the line →
  review/merge → repeat until the feature is done.
- It **is** grounded only in `running-the-line.md`. Where it adds something the
  theory does not spell out — task tracking, dependency ordering, the outer
  loop — that addition is labeled and justified from the same cost logic, not
  from borrowed authority.
- It is **not** a second explanation of the five stations. That is
  `running-the-line.md`; this tutorial links to it by section (§1–§7).
- It is **not** a promise every project runs this cleanly. §4 ("find your
  leak") and §6 ("the honest section") of the theory still hold. This shows the
  intended operation; the honest-limits section near the end says where it
  breaks.

### The one extension this tutorial makes

`running-the-line.md` runs *one part* down the line. A real feature is *many
parts*. The only new idea here:

> A project is many parts. Each part rides the same five-station line. The
> project-level work is just sequencing the parts, tracking their state, and
> never letting an un-reviewed part block a ready one.

No new stations. No new law. The cost model is unchanged: a defect still gets
more expensive at every station it survives, so each part's line must still
catch its own defects before hand-off.

---

## What you'll build & see

One small, self-contained feature carried end to end: **per-API-key rate
limiting** for a TypeScript service. It is deliberately split into four parts so
the project loop has something to sequence:

```text
Part A  core limit rule        pure logic, no dependencies
Part B  counter store          persistence behind an interface, no dependencies
Part C  rate-limit middleware  wires rule + store        depends on A, B
Part D  admin reset endpoint   clears a key's counters   depends on C
```

That graph is the point of a project-level walkthrough: A and B are independent
(candidates to run in parallel — with the caveat in §6 of the theory), C waits
for both, D waits for C. By the end you will have seen each part travel Work
Order → TDD plan → gates → review, tracked as a task, and merged.

The vague before-state:

```text
Add rate limiting so one API key can't hammer us.
```

The concrete after-state: four merged changes, each with a work order a stranger
could verify, a test per business rule, gates that passed on their own, and a
review that checked spec-fit instead of re-reading lint.

---

## How the seven steps map to the five stations

The workflow below is seven operational steps. They are not new stations — they
are how you *drive* the same five stations across many parts.

| Step in this tutorial | Station(s) in `running-the-line.md` |
|---|---|
| 1. Set up the project (rules + gates + isolation) | Station 0 (isolate, §6) + Andon Cord (§3) + agent rules (§7) |
| 2. Intake the requirement | Station 1 — Work Order, at feature level |
| 3. Write the implementation plan | Decompose the feature into parts, each a small Work Order |
| 4. Break the plan into tasks | One part = one task artifact (issue or `.md`) |
| 5. Run the implementation loop | Station 2 (TDD plan gate) → Station 3 (Andon Cord), per part |
| 6. Open a PR / review and merge | Station 4 — Inspection |
| 7. Repeat until done | Outer loop + Station 5 — Field Returns feeding back upstream |

Keep this table in view. Every step below says which station it is really
serving, so you can tell when a step is ceremony and when it is catching a
defect.

---

## Reference stack and the "perishable" convention

`running-the-line.md` is durable because it argues in logic, not tool names.
Tutorials cannot be — they have to show real commands, and commands rot. So this
document splits the two:

- **Prose** stays tool-agnostic. It says *what* a step does and *why* (which
  defect it catches), never a pinned version or an exact sub-command.
- **Reference blocks** hold the perishable specifics — tool names, versions,
  exact commands. Each is labeled and dated. Treat them as an example to
  re-check against current docs, not as gospel.

Reference blocks look like this:

> **Reference block (perishable).** Verified 2026-07-13 on the machine used to
> write this tutorial. Versions and flags drift; re-check before copying.

The single reference stack is **TypeScript**, chosen because the theory's own
Andon Cord example (§3) already uses a JS/TS formatter and a secret scanner. One
concrete stack keeps the examples honest; the principles transfer to any stack.

> **Reference block (perishable).** Verified 2026-07-13.
> Toolchain observed on the authoring machine:
>
> ```text
> node        24.18.0
> npm         11.16.0
> TypeScript  7.0.2   (tsc --version)
> Biome       2.5.3   (formatter + linter + secret-adjacent lint, one binary)
> Vitest      4.1.10  (test runner)
> gitleaks    8.30.1  (secret scanner)
> pre-commit  4.6.0   (local gate runner)
> git         2.50.1
> gh          2.93.0  (GitHub CLI — only used in the "GitHub integration" path)
> ```
>
> These are what happened to be installed, not recommended pins. The theory's
> §3 warning applies: do not hardcode a `rev:` in prose — check each tool's
> current release when you set this up.

### Adapting to another stack (e.g. Python)

Nothing below depends on TypeScript except the reference blocks. To port the
tutorial, swap four roles and keep the prose:

| Role in the line | TypeScript reference | Python equivalent (example) |
|---|---|---|
| Formatter + linter (Andon Cord) | Biome | Ruff |
| Type checker (Andon Cord) | `tsc --noEmit` | mypy / pyright |
| Test runner (The Part) | Vitest | pytest |
| Secret scanner (Andon Cord) | gitleaks | gitleaks (same tool) |
| Gate runner | pre-commit | pre-commit (same tool) |

The stations, the ordering, and the cost logic do not change. Only the reference
blocks do.

---

## Step 1 — Set up the project (once)

You build the line before you hand off any work. Setup has three pieces, in the
order §6 of the theory insists on: **isolate first**, then the **Andon Cord**,
then the **agent rules** that tell the agent how to behave inside both.

### 1a. Station zero — isolate before you automate

The theory is blunt about this (§6, "isolate before you automate"): everything
else assumes the agent cannot do real damage while you are not watching. That is
a gate, not a hope. Before the first hand-off, confirm:

- The agent runs on a working copy it can freely break — a branch, a worktree, a
  container — not your only checkout.
- It has no direct production database or deploy credentials.
- Long-running or looping work has a cost ceiling so a runaway can't rack up
  unbounded jobs or spend.

For a local TypeScript service this is usually a throwaway branch plus the
absence of prod secrets in the environment the agent runs in. If you cannot say
where the agent's blast radius stops, stop and fix that before Step 1b.

### 1b. The Andon Cord — hard-failing gates, ratcheted

The Andon Cord (§3) catches mechanical defects — format, lint, types, secrets —
in seconds, so neither you nor the agent spends a thought on them. Two rules
from the theory decide whether it works:

1. **Any check the agent must self-correct fails hard, not soft.** Agents walk
   past warnings. A warning is a defect with a permission slip.
2. **Ratchet; do not flip everything to error on day one.** On a repo with
   history you would block every commit on pre-existing violations and the team
   would rip the hooks out by lunch. Gate *net-new and modified* code first,
   tighten later.

The practical trick for the ratchet on this stack: the gate runner passes only
the *changed* files to the formatter/linter. Files nobody has touched are not
gated until someone edits them. That is the ratchet, for free, without a
separate baseline file.

> **Reference block (perishable).** Verified 2026-07-13.
> Install the toolchain and a local gate runner:
>
> ```bash
> npm install -D typescript vitest @biomejs/biome
> npx @biomejs/biome init          # writes biome.json
> npm pkg set type=module
> ```
>
> `.pre-commit-config.yaml` — every hook fails hard; the formatter/linter hook
> receives only staged files (the ratchet):
>
> ```yaml
> repos:
>   - repo: local
>     hooks:
>       - id: biome-check
>         name: biome check (format + lint, auto-fix, changed files only)
>         entry: npx @biomejs/biome check --write --no-errors-on-unmatched
>         language: system
>         types_or: [ts, tsx, javascript, jsx, json]
>         pass_filenames: true          # only staged files -> ratchet
>       - id: gitleaks
>         name: gitleaks (secret scan, staged)
>         entry: gitleaks protect --no-banner --staged --redact
>         language: system
>         pass_filenames: false
>       - id: tsc
>         name: tsc (type-check, whole project)
>         entry: npx tsc --noEmit
>         language: system
>         pass_filenames: false
>         files: '\.(ts|tsx)$'
> ```
>
> Activate it, then prove it gates:
>
> ```bash
> pre-commit install
> pre-commit run --all-files
> ```
>
> **Gotcha found while writing this:** the formatter will try to scan
> `node_modules` and error unless you both add a `.gitignore` (with
> `node_modules/`) and tell the formatter to honor it. In `biome.json`:
>
> ```json
> { "vcs": { "enabled": true, "clientKind": "git", "useIgnoreFile": true } }
> ```

One real gate is enough to start. The verified run for this stack: the formatter
flagged an indentation mismatch (its default is tabs) and fixed it automatically;
the type-check passed; the secret scan passed. That is three defect classes the
agent will never spend a token on again.

The **fail-hard boundary is server-side, not local.** A bypass flag skips local
hooks, and an agent can edit hook config (see the agent rules below). Local
hooks are fast feedback; the real enforcement is CI running the same gates where
nothing local can bypass it. If you have CI, run the same format/lint,
type-check, and test gates there too, and require them on the branch before
merge.

### 1c. Agent rules — short, specific, non-inferable

The agent reads one rules file at the start of every session. Keep it short and
put only what the agent cannot infer from the code: the exact commands, the
counterintuitive conventions, and the boundaries. The theory's §7 Day-1 file is
five lines; grow it only when the agent repeats a mistake.

The one rule that protects the whole line: the agent must never dismantle a
station to get a green check.

> **Reference block (perishable).** Verified 2026-07-13.
> `AGENTS.md` at the target repo root (the rate-limit service), kept short:
>
> ```markdown
> # Rate-limit service — Agent Guide
>
> ## Stack
> - TypeScript (ESM), Vitest, Biome, pre-commit. Package manager: npm.
>
> ## Always
> - Write the failing test first, then the implementation (see the task's work order).
> - Run the gates before committing: biome check, tsc --noEmit, vitest run.
> - Show evidence: command output, not prose claims.
>
> ## Never
> - Bypass hooks (no --no-verify).
> - Edit biome.json, tsconfig.json, or .pre-commit-config.yaml, or delete/weaken a
>   test, to make a check pass. If a config change is genuinely needed, stop and
>   propose it as its own change with a reason.
> - Commit secrets, or add a dependency without noting why in the PR.
>
> ## When a gate fails
> 1. Read the exact error. 2. Fix that specific thing. 3. Re-run the same gate.
> 4. Proceed only when green.
> ```

That "Never edit the config or delete a test to pass" line closes the failure
mode the theory names in §3: an agent stuck on a stubborn check will otherwise
"fix" it by loosening `tsconfig`, editing `biome.json`, or deleting the failing
test — optimizing for green by dismantling the station.

**Done with Step 1 when:** you can make a trivial commit and watch the gates run
and block on a real problem. The line exists. Now feed it work.

---

## Step 2 — Intake the requirement (Station 1: the Work Order)

This is the most powerful station and the one everyone skips (§1, §3). It catches
the single most expensive defect: **building the wrong thing correctly.** No
test, hook, or reviewer downstream can catch that — by the time they see it, the
wrong thing is already built.

Intake turns a vague ask into a work order: business rules, acceptance criteria,
edge cases, and off-limits — a checklist a stranger could verify, not a
paragraph of vibes.

Our vague ask was:

```text
Add rate limiting so one API key can't hammer us.
```

That is not verifiable. What does "hammer" mean — how many requests, over what
window? What happens on the limit — reject, queue, log? Which responses count?
Intake answers exactly the questions that change correctness, and states a
conservative assumption for the rest.

The format matches `running-the-line.md` §2 (it is the same shape as the fuller
task-spec template in `harness-engineering-v2.md`):

```markdown
# Work Order: Per-API-key rate limiting

## Context
Public API has no per-caller throttle. One key can exhaust capacity for
everyone. We want a per-key request cap over a rolling window, applied as
middleware, with an admin path to reset a key.

## Business rules
1. A key may make at most N requests per fixed window of W seconds.
2. Request N+1 within the same window is rejected with HTTP 429.
3. A rejected request does not count against future windows beyond its own.
4. Counters are per-key and independent.
5. An admin can reset a single key's counter immediately.

## Acceptance criteria
- [ ] The Nth request in a window succeeds; the N+1th returns 429.
- [ ] After the window elapses, the same key can make requests again.
- [ ] Two different keys do not share a counter.
- [ ] A 429 response carries a Retry-After indicating seconds until reset.
- [ ] POST /admin/limits/:key/reset clears that key's counter and returns 204.

## Edge cases
- Requests arriving concurrently at the window boundary.
- A request with no API key (decide: reject vs. treat as anonymous bucket).
- Clock source must be injectable so tests do not depend on wall-clock time.

## Off-limits
- No distributed/multi-node coordination in this iteration (single process).
- Do not change existing authentication behavior.
- Do not add a new datastore dependency; use the counter store from Part B.

## Assumptions (labeled, low-risk)
- N and W are configuration, defaulting to 100 requests / 60s.
- Anonymous (no-key) requests are rejected 401 by existing auth before this
  middleware runs, so they are out of scope here.
```

### What intake caught, before any code

Writing rule 3 forced the question "does a rejected request itself count?" —
which, left implicit, becomes an intermittent production bug where clients get
locked out longer than intended. Caught while typing a sentence. That is the
station working: the cost of this defect here is one rewritten line; in
production it is a support ticket and a confused customer.

### Ask only what changes correctness

Ask a clarifying question only when the answer changes public behavior, a
security boundary, data handling, a failure mode, or which existing behavior
must stay unchanged. For everything else, write a labeled assumption (see the
last block above) and move on. Intake is a checklist, not an interview.

### The failure mode to avoid

The spec becomes a novel. If the work order is longer than the code would be,
you are hand-welding with extra steps. The work order defines *correct*; it does
not design the solution. Leave the *how* to the agent — that is what Steps 3–5
are for.

**Done with Step 2 when:** every business rule has a matching acceptance
criterion, every edge case is either a planned test or a noted inspection check,
and off-limits are concrete enough to review against.

---

## Step 3 — Write the implementation plan (decompose into parts)

The work order says *what correct is* for the whole feature. The plan says *how
to ship it in pieces small enough to run down the line one at a time.* This is
the project-level extension in action: one feature becomes several parts, each
of which is itself a small work order.

Two rules decide a good decomposition, and both come straight from the cost
model:

1. **Each part has observable correctness of its own.** If you cannot state an
   acceptance criterion for a part in isolation, Station 2 has nothing to test
   and the part cannot ride the line — it can only be vibe-merged. Split
   differently until each part is testable alone.
2. **Each part is independently reviewable.** The payoff of the whole line
   (§2 of the theory) is that human review shrinks until it stays rigorous. A
   part so large that its review is 400 lines defeats the point. Smaller parts
   keep Station 4 small.

Dependencies are not guesses — they are real needs: a part depends on another
only when it consumes that other's types, data, or interface.

### The plan for our feature

```text
Part A  Core limit rule
        Rules 1–3. A pure function/class: given a key's count and window state,
        decide allow/reject and whether to increment.
        Depends on: nothing.
        Acceptance (subset of the feature's):
          - Nth call in a window is allowed; N+1 is rejected.
          - A rejected call does not inflate the count beyond its own window.

Part B  Counter store
        Rule 4 + window expiry. An interface + one in-memory implementation:
        read/increment/reset a per-key count with a window timestamp, clock
        injected.
        Depends on: nothing.
        Acceptance:
          - Two keys keep independent counts.
          - A counter older than W seconds is treated as a fresh window.

Part C  Rate-limit middleware
        Rule 2 + Retry-After. Wires A's rule over B's store into an HTTP
        middleware that returns 429 with Retry-After on reject.
        Depends on: A, B.
        Acceptance:
          - N+1th request returns 429 with a Retry-After header.
          - Allowed requests pass through unchanged.

Part D  Admin reset endpoint
        Rule 5. POST /admin/limits/:key/reset clears a key via B's store.
        Depends on: C (needs the app wired and the store in place).
        Acceptance:
          - Reset returns 204 and the key can immediately make N requests again.
```

### The dependency graph

```mermaid
graph LR
    A[A. Core limit rule] --> C[C. Middleware]
    B[B. Counter store] --> C
    C --> D[D. Admin reset]
```

Text form, for anyone reading without a Mermaid renderer:

```text
A ─┐
   ├─▶ C ─▶ D
B ─┘
A and B are independent. C waits for both. D waits for C.
```

This graph is the whole reason a project-level walkthrough differs from the
single-part run in `running-the-line.md`. It tells you two things you will use
in Step 5:

- **Ready set:** the parts whose dependencies are all done. At the start that is
  `{A, B}`.
- **Parallel candidates:** parts in the ready set that share no files. A and B
  qualify — but read §6 of the theory before you reach for parallelism; more on
  that in Step 5.

**Done with Step 3 when:** every part has at least one acceptance criterion it
can be tested against alone, and the dependency edges reflect real interface or
data needs — not just a hunch about ordering.

---

## Step 4 — Break the plan into tasks

A task is where a part goes to be tracked. The durable idea is tool-independent:

> One part = one task artifact. The artifact carries the part's work order (its
> rules and acceptance criteria), its `depends_on` list, and a status. State
> lives on the artifact, not in your head.

That is all a task *is*. Whether it lives in an issue tracker or a file in the
repo is a tooling choice — perishable, and quarantined below. The important
thing is that the four fields exist and stay current: **work order, dependencies,
status, and where the code will land (a branch).** Status moves through a small
fixed set:

```text
todo  →  in-progress  →  in-review  →  done
```

`todo` means dependencies not yet all done. A task becomes *ready* (eligible to
start) the moment every task in its `depends_on` list is `done`. That single
rule is what Step 5's loop runs on.

### Path A — you have an issue tracker (GitHub integration)

One task = one issue. Dependencies are stated in the issue body so the graph is
readable; status is the issue's state plus a label. A single "epic" issue lists
the parts and links them.

> **Reference block (perishable).** Verified 2026-07-13 (GitHub CLI 2.93.0).
> These commands are the integration path; syntax shown for reference, not run
> against a live repo here.
>
> ```bash
> # One issue per part. Put the work order in the body, dependencies as a line.
> gh issue create --title "A: core limit rule" \
>   --label "rate-limit,ready" \
>   --body "Depends on: none
> Acceptance:
> - Nth call allowed; N+1 rejected.
> - A rejected call does not inflate the count beyond its window."
>
> gh issue create --title "C: rate-limit middleware" \
>   --label "rate-limit,blocked" \
>   --body "Depends on: #A, #B
> Acceptance:
> - N+1th request returns 429 with Retry-After.
> - Allowed requests pass through unchanged."
> ```
>
> Convention that keeps the graph mechanical: labels `ready` / `blocked` /
> `in-review`, flipped as dependencies close. `gh issue list --label ready`
> then prints exactly the set Step 5 may start.

### Path B — no tracker (files in the repo)

One task = one Markdown file under `tasks/`, with front matter for the machine-
readable fields and the work order below it. This needs no integration, lives
next to the code, and is reviewed in the same PR. The agent updates `status` as
it moves the task.

> **Reference block (perishable).** Verified 2026-07-13.
> `tasks/A-core-limit-rule.md`:
>
> ```markdown
> ---
> id: A
> title: Core limit rule
> depends_on: []
> status: todo
> branch: feat/rate-limit-core
> ---
>
> # Work Order: Core limit rule
> ## Business rules
> 1. At most N requests per fixed window of W seconds.
> 2. Request N+1 in the window is rejected.
> 3. A rejected request does not inflate the count beyond its window.
> ## Acceptance criteria
> - [ ] Nth call in a window is allowed; N+1 is rejected.
> - [ ] A rejected call does not push the count past N for future windows.
> ```
>
> The "ready set" is a one-liner over the folder — tasks whose `depends_on` are
> all `status: done`. You can eyeball it for four tasks; script it when there
> are forty.

### Same graph, either way

Whichever path you pick, the artifacts encode the Step 3 graph: A and B start
`ready` (no dependencies), C and D start `blocked`. Nothing about the line
downstream cares which path you chose — the task is just the place the part's
state is written down.

**Done with Step 4 when:** every part has a task artifact with a current status
and a correct `depends_on`, and you can list the ready set without guessing.

---

## Step 5 — Run the implementation loop

This is the engine. It is `running-the-line.md` §5 ("one part down the line")
run repeatedly, with a scheduler wrapped around it:

```text
while any task is not done:
    ready = tasks whose depends_on are all done, and not yet done
    pick a task from ready
    run it down the line:  Station 2 (TDD plan gate) -> implement -> Station 3 (gates)
    open it for review (Step 6); on merge, mark it done
    (marking done may move other tasks from blocked into ready)
```

Nothing here overrides the theory. Each task still travels the same five
stations. The loop only decides *which* task rides next.

### Ordering: follow the graph

Start with the ready set `{A, B}`. Take one part fully down the line before you
call it done. When A merges, it is `done`; when B merges too, C's dependencies
are satisfied and C moves from `blocked` to `ready`. Then C; then D. This is
just a topological walk of the Step 3 graph.

### Parallelism: allowed, but read the warning first

A and B are independent, so they *look* like a free 2x. The theory's §6 is
direct about why that is usually a trap:

> Parallel agents usually move the bottleneck onto you, not off you. Review is
> your bottleneck, and now two PRs land at once on one human.

So the rule this tutorial inherits: run parts in parallel only when they share
no files, and only once a single-agent line has been boringly reliable for a
while. For your first run through this loop, do A then B sequentially even
though the graph permits parallel. Reach for parallelism when review — not
typing — is provably your constraint. When you do, give each parallel part its
own branch/worktree so they cannot collide.

### One part down the line, concretely: Part A

**Hand off — plan first, no code.** The prompt is the one from §7 of the theory:

```text
Read AGENTS.md and the work order for Part A (core limit rule).
Produce a TDD plan as a checklist of test -> behavior pairs.
Do NOT implement yet.
```

**The agent returns a plan.** For example:

```markdown
## TDD plan: core limit rule
- [ ] count below limit -> allowed
- [ ] count at the limit boundary -> the Nth is allowed, N+1 rejected
- [ ] independent of window bookkeeping (pure decision)
```

**Reject the first plan once.** This is the cheapest, highest-value 60 seconds
in the whole flow (§2). Find one missing case:

```text
Reject once: the plan misses business rule 3 — a rejected request must not
inflate the count beyond its own window. Add a test that proves a reject does
not push the count past N for the next window. Then implement test-first.
```

The agent adds the case. Now the plan has a test per business rule. Approve it.

**Implement test-first.** The agent writes the failing test, then the minimum
code. The red run is real — here is the actual output when the implementation
was still a stub returning the wrong answer:

> **Reference block (perishable).** Verified 2026-07-13, Vitest 4.1.10.
>
> ```text
> - true
> + false
>  ❯ src/rate.test.ts:5:26
>       4| test("over the limit", () => {
>       5|  expect(overLimit(6, 5)).toBe(true);
>        |                          ^
>  Test Files  1 failed (1)
>       Tests  1 failed | 1 passed (2)
> ```

The agent reads that failure, writes the real decision (`count > limit`), and
re-runs to green:

> **Reference block (perishable).** Verified 2026-07-13, Vitest 4.1.10.
>
> ```text
>  Test Files  1 passed (1)
>       Tests  2 passed (2)
> ```

**Let the Andon Cord run.** On commit, the gates fire. In the verified run the
formatter caught an indentation mismatch (its default is tabs; the file used
spaces) and fixed it on write, the type-check passed, and the secret scan
passed — no human in the loop for any of it:

> **Reference block (perishable).** Verified 2026-07-13.
>
> ```text
> biome check (format + lint, auto-fix) ... Fixed 1 file
> tsc (type-check) ......................... Passed
> gitleaks (secret scan, staged) ........... Passed
> ```

That is the self-recovery the theory leans on (§3): a hook prints a precise
error, the agent fixes that exact thing and re-runs, and the loop keeps moving
without you. The failure mode to watch for — and the reason for the "never edit
config or delete a test" rule in Step 1c — is an agent that gets a check green
by weakening the check instead of fixing the code.

**Update the task.** Move A to `in-review`. It is now Step 6's problem. When it
merges, A is `done` — and B is still the next ready part, after which C unblocks.

**Done with a task when:** its acceptance criteria each have a passing test or a
recorded inspection check, the gates passed on their own, and the diff is small
enough to review against the work order rather than line by line.

---

## Step 6 — Open a PR / review and merge (Station 4: Inspection)

Because the three upstream stations already killed the wrong-thing, the logic,
and the mechanical defects, inspection is no longer "read everything" (§3,
Station 4). It is narrow and high-value: **does this match the work order, and
are the judgment calls sound?**

What you actually review, per task:

- **Each acceptance-criteria box.** You have the list from the work order. Check
  it off against a passing test or a stated inspection check. Pass / fail /
  unknown, with evidence.
- **The handful of judgment calls only a human can make.** For Part A: is
  "a rejected request does not count" actually the behavior the product wants?
  A test proves the code does it; a human decides it is *right*.
- **The diff shape.** Many files touched with trivial tests suggests spec drift;
  a large diff with no tests suggests Station 2 was skipped; a changed
  `biome.json`/`tsconfig.json` or a deleted test is the Andon Cord being
  dismantled. The shape tells you which upstream station leaked.
- **The AI-specific smells.** An unexplained new dependency, a diff much bigger
  than its test coverage, or a green checkmark you did not see CI actually
  produce. Do not assume small-and-green is the default; confirm it.

You are not re-reading lint. The line caught lint. If you find yourself reading
the diff line by line, an upstream station is leaking — push the catch back left
(Step 7) instead of compensating with heroic review.

### Path A — you have a tracker (open a PR)

The PR is the review surface and, with CI, the real enforcement boundary from
Step 1b. Use a template so every PR states what it did, why, and how it was
verified. This is the shape from `harness-engineering-v2.md`:

> **Reference block (perishable).** Verified 2026-07-13 (GitHub CLI 2.93.0).
> `.github/pull_request_template.md`:
>
> ```markdown
> ## What
> <!-- What does this change do? -->
> ## Why
> <!-- Why is this needed? Link the task/issue. -->
> ## How to test
> 1.
> ## Checklist
> - [ ] Acceptance criteria met (list them)
> - [ ] Tests pass; gates green in CI
> - [ ] No secrets; new deps justified
> ```
>
> Open the PR and let CI run the same gates the local hooks did:
>
> ```bash
> gh pr create --fill --base main --head feat/rate-limit-core
> gh pr checks           # confirm CI is actually green, not assumed
> ```
>
> Require `biome check`, `tsc --noEmit`, and the test suite as branch-protection
> checks so a PR cannot merge on skipped or bypassed local hooks.

### Path B — no tracker (review the branch, then merge)

Without a remote, the review still happens — it is just you reading the branch
diff against the work order, then merging locally. The task's `.md` file and its
acceptance boxes are right there in the diff.

> **Reference block (perishable).** Verified 2026-07-13.
>
> ```bash
> git switch feat/rate-limit-core
> npx @biomejs/biome check ./src && npx tsc --noEmit && npx vitest run
> git switch main && git merge --no-ff feat/rate-limit-core
> ```
>
> Run the gates yourself before merging — locally there is no CI to fall back
> on, so the pre-merge command run *is* the enforcement boundary. Do not merge
> on a red or unrun gate.

### Either way: close the loop

When the change merges, set the task to `done`. That is the event Step 5's loop
waits on: A `done` (and then B `done`) flips C from `blocked` to `ready`. Update
the task artifact — the issue label or the `.md` front matter — so the ready set
stays truthful for the next lap.

**Done with Step 6 when:** every acceptance box is checked with evidence, the
judgment calls are approved by a human, and the task's status reflects reality.

---

## Step 7 — Repeat until done, and feed failures back upstream

### The outer loop closes

Each merged task updates the ready set. For our feature the laps are:

```text
Lap 1   ready {A, B}   ->  take A, merge, done
Lap 2   ready {B}      ->  take B, merge, done   (C now unblocked)
Lap 3   ready {C}      ->  take C, merge, done   (D now unblocked)
Lap 4   ready {D}      ->  take D, merge, done
        ready {}       ->  feature done
```

The project is done when no task is left un-`done` — not when the last agent
run finishes, but when the last part has passed its own line and merged against
its own work order. That distinction is the whole point of tracking status on
the task rather than in your head.

### Station 5 — Field Returns

The most expensive station, and the one you want to catch nothing, because
anything caught here already cost the maximum (§3, Station 5). When a defect
does reach review-late or production, the response is not just "fix the bug." It
is: **which upstream station should have caught this, and why didn't it?** Then
you add the test or rule so that class of defect dies at its station forever
after.

A concrete example for this feature. Suppose after shipping, two requests arrive
at the exact window boundary and both are allowed, briefly exceeding N — the
concurrency edge case the work order listed but no test actually pinned. The
field return is not "add a lock and move on." It is:

```text
Escape:        N+1 allowed under a boundary race.
First station that should have caught it:  Station 2 — the edge case was in the
               work order but never became a test.
Upstream fix:  Add a regression test for concurrent requests at the boundary;
               make it fail against the current code, then fix the code.
Line change:   Note the race in the work order's edge cases as a required test,
               so the next rate-limit-shaped task starts with it.
```

That feedback arrow — a field failure becomes an upstream check — is what makes
the line get smarter over time instead of just busier. It is also how the honest
part of §4 works in practice: classify your escaped defects by station, and
tighten wherever the tally is worst.

---

## The honest section

Straight from §6 of `running-the-line.md`, because a project-level loop does not
repeal any of it:

- **The line is for parts, not R&D.** This whole walkthrough assumed the feature
  was well enough understood to write a work order and a clean dependency graph.
  Greenfield architecture, "I don't know what I want yet," and deep novel domain
  logic do not go on the line. Do those interactively with the agent first
  (conductor mode), *then* turn the settled shape into work orders and parts.
- **Decomposition is judgment, and it is yours.** Splitting a feature into parts
  with the right seams is exactly the kind of design call the agent cannot make
  for you. A bad split produces parts that cannot be tested or reviewed alone,
  and the loop stalls. If you cannot draw the dependency graph, the feature is
  not ready for the line yet.
- **Parallel is a queue at the most expensive station.** Repeated because it is
  the most common way this loop goes wrong: more parallel agents mean more PRs
  landing on one reviewer. Sequential is often faster because the bottleneck is
  you.
- **The work order is always yours.** You can automate production, testing,
  gating, and the mechanics of review. You cannot automate deciding what is
  worth building and what "correct" means. As the line gets better, more of your
  time concentrates here, not less.
- **A line you don't understand is a liability.** If you cannot read the code
  well enough to judge it at Station 4, you do not have a line — you have a
  faster way to ship things you cannot defend. The loop amplifies a competent
  engineer; it does not replace the competence.

---

## Optional — encode the loop as agent skills

You do not need skills to run this. Everything above works as prompts and habits.
But if your agent supports reusable skills, the seven steps map cleanly onto a
small set. This section says only *what each skill would do* — one job each — not
how to build one. Build the one where your line currently leaks; skip the rest.

| Skill | One-line job | Serves |
|---|---|---|
| `setup-line` | Prepare a repo: agent rules, hard-fail gates (ratcheted), isolation check. | Step 1 |
| `work-order` | Turn a vague ask into a verifiable work order; ask only what changes correctness. | Step 2 |
| `plan-parts` | Decompose one feature into independently-testable parts and a dependency graph. | Step 3 |
| `make-tasks` | Materialize parts as task artifacts (issues or `tasks/*.md`) with deps and status. | Step 4 |
| `run-task` | Take one task down the line: TDD plan gate → reject once → implement → gates. | Step 5 |
| `project-loop` | Compute the ready set, pick the next task, drive it, update status, repeat. | Steps 5–7 |
| `inspect` | Review a diff against its work order: acceptance boxes, judgment calls, diff shape. | Step 6 |
| `field-return` | Turn an escaped defect into an upstream test or rule before fixing it. | Step 7 |

Two cautions, both from the theory:

- **A skill should make the workflow easier to run, not harder to understand.**
  If a skill adds ceremony without catching a defect, it is cost, not leverage.
- **The stop-before-implementation gate is the one that matters most.**
  Whatever you build, `run-task` must be able to stop after the TDD plan and
  before code, so the plan stays reviewable. That is where the cheapest,
  highest-value catch lives.

---

## Reference card

```text
THE LOOP (project = many parts on one line)
  set up once:   isolate -> Andon Cord (hard-fail, ratcheted) -> short agent rules
  then per feature:
    1 intake      -> work order (rules, acceptance, edge cases, off-limits)
    2 plan        -> split into parts; draw the dependency graph
    3 tasks       -> one part = one task artifact (issue | tasks/*.md)
    4 loop:
        ready = tasks whose deps are all done
        pick one -> TDD plan -> REJECT ONCE -> implement -> gates green
        review against the work order -> merge -> mark done (unblocks others)
    5 repeat until no task is left; feed every escape back upstream

HAND-OFF PROMPT
  "Read AGENTS.md and this task's work order. Produce a TDD plan as a
   checklist. Do NOT implement yet."
  -> reject once (find one missing case)
  -> "approved. implement test-first, run the gates, open it for review."

ORDERING     topological over the graph; a task is ready when all deps are done.
PARALLEL     only for parts that share no files, and only once a single-agent
             line has been boringly reliable. Review is the bottleneck, not typing.
WHEN IT LEAKS   push the catch left; don't compensate with line-by-line review.
NOT ON THE LINE R&D, unknown design, a feature you can't yet draw a graph for.
ALWAYS YOURS    the work order and the decomposition. what to build, what
                "correct" means, and where the seams go.
```

---

*Theory and cost model: `running-the-line.md`. Template shapes (task spec, TDD
plan, PR): `harness-engineering-v2.md`. This tutorial is the wiring between them
for a project of many parts. Reference blocks were verified 2026-07-13 on a
TypeScript toolchain; re-check versions and commands before copying.*
