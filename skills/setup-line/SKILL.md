---
name: setup-line
description: Set up a repo for the line. Confirm isolation, detect the stack, map the project (architecture, conventions, domain), install fail-hard pre-commit gates (format, lint, type-check, secrets) with the ratchet, mirror gates in CI with branch protection, and write agent rules. Use once per repo, before any feature work.
---

## Guardrails

- Never proceed without confirming all three isolation boxes.
- Never install gates that warn instead of failing — every gate must exit non-zero on failure.
- Never skip mirroring gates in CI — local hooks are feedback only.

## 1. Create AGENTS.md with isolation checklist

Create `AGENTS.md` at the target repo root. Use this exact template:

```markdown
<!-- project-profile:start -->

**Detected stack:** _unset_
**Baseline owner:** _unset_
**Mode:** human _(change to `auto` to let agents self-review checkpoints)_
**Static score baseline:** _unset_

**Isolation checklist:**
- [ ] Agent runs on a throwaway branch, worktree, or container — not the only checkout
- [ ] No direct production database or deploy credentials reachable from the agent's environment
- [ ] Long-running work has a cost ceiling
<!-- project-profile:end -->
```

Check every `[ ]` box with `[x]`. For each, add one sentence of concrete evidence dated today:

```markdown
- [x] Agent runs on a throwaway branch — Cloned fresh into /tmp/test-setup-line on 2026-07-13. No other checkout depends on this copy.
```

Verify with: `grep -q '\[x\]' AGENTS.md && grep -q "$(date +%Y)" AGENTS.md`. Paste the exit code.

## 2. Detect the stack

Read `package.json`, `pyproject.toml`, `go.mod`, or equivalent. Replace `_unset` in `AGENTS.md` with the actual values.

Read `reference/perishable-ts.md` for TypeScript repos or `reference/perishable-python.md` for Python repos.

## 3. Install pre-commit gates

Create `.pre-commit-config.yaml` at the target repo root. For TypeScript, copy the config from `reference/perishable-ts.md`. For Python, copy from `reference/perishable-python.md`.

Every gate must exit non-zero on failure:
- Formatter + linter (Biome for TS, Ruff for Python)
- Type-check (tsc for TS, mypy for Python)
- Secret scan (gitleaks)

Install and verify:

```bash
pre-commit install
pre-commit run --all-files
```

Verify the ratchet — create a violation and confirm it blocks:

```bash
echo "const x: number = 'wrong';" > _test-violation.ts
git add _test-violation.ts && git commit -m "test: should block"
```

Paste the blocked output. Then:

```bash
rm _test-violation.ts
echo "// clean" > _clean.ts
git add _clean.ts && git commit -m "test: should pass"
```

Paste the exit code (must be 0).

## 4. Map the project

Produce `docs/architecture.md`. This is the single source of truth for architecture, conventions, and domain concepts. Every subsequent skill reads it.

### Brownfield (existing code)

Follow `reference/brownfield-discovery.md`. Discover architecture pattern, conventions, and domain from the codebase. Cross-check discovered conventions against the installed gates — gates win on mismatch.

### Greenfield (no code)

Follow `reference/greenfield-architecture.md`. Elicit architecture pattern, tech stack, and conventions from the human. Recommend industry standards aligned with the installed gates.

### Both paths

Append a `## Project context` section to `AGENTS.md` that references `docs/architecture.md`. Copy the exact text from the reference file for your stack.

Verify: `test -f docs/architecture.md && grep -q 'docs/architecture.md' AGENTS.md`. Paste the exit code.

## 5. Mirror gates in CI

Create `.github/workflows/ci.yml` at the target repo root. It must run the same gates on push and pull_request. For TypeScript:

```yaml
name: CI
on: [push, pull_request]
jobs:
  gates:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '24'
      - run: npm ci
      - run: npx @biomejs/biome check
      - run: npx tsc --noEmit
      - run: npx vitest run
```

Verify: `grep -liE 'lint|test|type.check' .github/workflows/ci.yml`. Paste the result.

## 6. Write agent rules in AGENTS.md

Append to `AGENTS.md` below the `<!-- project-profile:end -->` block. Copy the template from the reference file for your stack (`reference/perishable-ts.md` or `reference/perishable-python.md`). Must include:

- **Stack**: exact commands the agent can't infer.
- **Project context**: reference to `docs/architecture.md`.
- **Always**: write failing test first, run gates before commit, paste evidence.
- **Never**: `--no-verify`, edit gate config (biome.json, tsconfig.json, .pre-commit-config.yaml), delete/weaken a test to pass.
- **Gate failure loop**: 1. Read the error. 2. Fix that specific issue. 3. Re-run the same gate. 4. Proceed when green.

Verify: `grep -qiE 'never.*edit.*gate|never.*config' AGENTS.md && grep -qi 'read.*error.*fix.*re-run' AGENTS.md`. Paste the exit code.

## 7. Create Pi sub-agent definitions

Create `.pi/agents/` at the target repo root. Project-loop needs these to spawn run-task and inspect.

Copy `reference/agent-run-task.md` to `.pi/agents/run-task.md`. Copy `reference/agent-inspect.md` to `.pi/agents/inspect.md`.

Verify: `test -f .pi/agents/run-task.md && test -f .pi/agents/inspect.md`. Paste the exit code.

## Done when

- `docs/architecture.md` exists with all 7 sections filled (Purpose, Architecture pattern, Tech stack, Directory map, Conventions, Key domain concepts, External integrations). Paste output of `test -f docs/architecture.md && grep -c '^## ' docs/architecture.md | xargs -I{} test {} -ge 7 && echo "PASS"`.
- `AGENTS.md` references `docs/architecture.md` under a `## Project context` section. Paste output of `grep -q 'docs/architecture.md' AGENTS.md && echo "PASS"`.
- `AGENTS.md` exists with all `[x]` boxes checked and today's year. Paste output of `grep -q '\[x\]' AGENTS.md && grep -q "$(date +%Y)" AGENTS.md && echo "PASS"`.
- `AGENTS.md` declares Mode explicitly. Paste output of `grep -q 'Mode:' AGENTS.md && echo PASS`.
- `AGENTS.md` contains the never-edit-gate-config rule and the gate-failure loop. Paste output of `grep -qiE 'never.*edit.*gate|never.*config' AGENTS.md && grep -qi 'read.*error.*fix.*re-run' AGENTS.md && echo "PASS"`.
- `.pre-commit-config.yaml` exists with format, lint, type-check, and secret scan hooks. Paste output of `grep -qiE 'biome|prettier|eslint|tsc|type.check|secret|ruff|mypy' .pre-commit-config.yaml && echo "PASS"`.
- A net-new violation was blocked. Paste the command and its blocked output.
- A clean commit passed. Paste the command and exit code.
- `.github/workflows/ci.yml` exists and runs lint/type-check/test. Paste output of `grep -liE 'lint|test|type.check' .github/workflows/ci.yml`.
- `.pi/agents/run-task.md` and `.pi/agents/inspect.md` exist. Paste output of `test -f .pi/agents/run-task.md && test -f .pi/agents/inspect.md && echo PASS`.

Proceed to `skills/work-order/SKILL.md`.