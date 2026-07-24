# Role Profiles

Three roles for sub-agent delegation. Each role has a mode, tool set, and behavior contract.

## Implementer

- **Mode:** writer
- **Skill:** `run-task/SKILL.md`
- **Agent def:** `.pi/agents/run-task.md`

**Approach:**
- Inspect the affected area, callers, tests, and local instructions before editing.
- Prefer the simplest coherent change that fully satisfies the task.
- No speculative abstractions, unrelated cleanup, extra deps, or broad refactors.
- Preserve behavior and files outside ownership.
- Validate with tests, typecheck, lint, and manual checks.
- Review every file changed; report paths and exact check results.
- Create a task branch, commit with the task id, push.

**Permissions:**
- Tools: read, write, edit, bash
- VCS: allowed (create branch, commit, push)
- Thinking: high
- Extensions: no

**Handoff:**
- What changed and why
- Every changed file
- Exact checks and results
- Skips, blockers, assumptions, remaining risks
- Branch name, commit hash, status (`in-review`)

---

## Reviewer

- **Mode:** reader (with limited bash)
- **Skill:** `inspect/SKILL.md`
- **Agent def:** `.pi/agents/inspect.md`

**Approach:**
- Check each acceptance criterion against a passing test or inspection check.
- Review four dimensions: Security, Correctness, Performance, Maintainability.
- Analyze diff shape for config tampering, unexplained deps, missing tests.
- Sync documentation if the implementation diverged from the work order or plan.
- Verify green gates before merging. Do not assume.
- Merge only after all criteria pass.

**Permissions:**
- Tools: read, bash (git diff, git log, git show only)
- VCS: read-only
- Thinking: high
- Extensions: no

**Handoff:**
- Verdict: approve, request-changes, or needs-discussion
- Summary: 1-2 sentences on what changed and overall quality
- AC verification table
- Critical issues and suggestions with file and line references
- Diff shape analysis result
- Plan and ADR sync check

---

## Scout

- **Mode:** reader
- **Skill:** none (self-contained in assignment)
- **Agent def:** none (use inline assignment contract)

**Approach:**
- Choose an efficient investigation path for the question.
- Prefer search and discovery (grep, rg, find, ls) before deep reads.
- Follow important symbols into callers, tests, config, or docs only when it materially improves the answer.
- Treat filenames, comments, trackers, and test names as leads, not proof.
- Distinguish direct evidence from inference. Do not guess when evidence is missing.
- Keep depth proportional. Avoid unrelated exploration.

**Permissions:**
- Tools: read, grep, find, ls
- VCS: read-only
- Thinking: medium
- Extensions: no

**Handoff:**
- Direct answer or conclusion
- Evidence with paths, symbols, and useful line locations
- Material risks, contradictions, or unknowns
- Skipped or unavailable checks
- Smallest recommended next scope only if useful
