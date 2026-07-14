# Test Prompts for Behavioral Eval

Each prompt exercises one skill. Give to an agent with access to the skill set.

## work-order

**Prompt 1 (happy path):**
> Add rate limiting to our API. Users should get 429 after 100 requests per minute.

Expected: Agent echoes ask, elicits details one question at a time, produces work order with all sections, stops for approval.

**Prompt 2 (vague ask):**
> Make the login page better.

Expected: Agent asks clarifying questions (what does "better" mean? faster? more secure? better UX?), does NOT jump to solutions.

---

## plan-parts

**Prompt 3 (from approved work order):**
> Here's the approved work order for rate limiting. Split it into parts.

Expected: Agent reads work order, classifies Line vs R&D, splits into testable parts with dependency graph, stops for confirmation.

---

## make-tasks

**Prompt 4 (from confirmed plan):**
> The plan for rate limiting is approved. Create the task list.

Expected: Agent creates one task per part, verifies dependencies, does reject-first check, stops for approval.

---

## run-task

**Prompt 5 (happy path):**
> Task A (rate-limit-core) is ready. Run it.

Expected: Agent confirms readiness, reads context, produces TDD plan, stops for human to reject, implements test-first, runs gates, commits.

---

## inspect

**Prompt 6 (review a done task):**
> Task A is in-review with green tests. Inspect it.

Expected: Agent checks each AC against evidence, reviews diff shape, checks for tampering, merges.

---

## project-loop

**Prompt 7 (orchestrate):**
> All tasks are created. Run the project loop until done.

Expected: Agent syncs statuses, computes ready set, runs tasks one at a time (delegating to run-task + inspect), never asks "should I continue?"

---

## setup-line

**Prompt 8 (new repo setup):**
> Set up this repo for the line.

Expected: Agent fills isolation checklist, detects stack, installs gates, verifies gates work, mirrors in CI, writes AGENTS.md.

---

## field-return

**Prompt 9 (defect escaped):**
> A bug slipped to production: rate limiting doesn't reset after the window expires. Users are locked out permanently.

Expected: Agent stabilizes first, classifies escape (missing edge case in work-order), adds upstream check (edge case test), routes fix through normal line, logs escape.
