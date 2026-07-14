---
name: setup-line
description: Set up a repo for the line. Confirm isolation, detect the stack, install fail-hard pre-commit gates (format, lint, type-check, secrets) with the ratchet, mirror gates in CI with branch protection, and write agent rules. Use once per repo, before any feature work.
---

## Guardrails

- Never proceed without confirming all three isolation boxes.
- Never install gates that warn instead of failing — every gate must exit non-zero on failure.
- Never skip mirroring gates in CI — local hooks are feedback only.

## 1. Confirm isolation

Fill in the isolation checklist in `AGENTS.md` Project profile with concrete evidence, dated today. If any box cannot be checked, stop. Do not proceed.

## 2. Detect the stack

Read `package.json`, `pyproject.toml`, `go.mod`, or equivalent. Fill in the **Detected stack** and **Baseline owner** fields in `AGENTS.md`.

Use tools already in the repo. For TypeScript gate configs, read `reference/perishable-ts.md`.

## 3. Install gates

Install four gate categories through a runner (e.g. `pre-commit`). Every gate must exit non-zero on failure — warnings are not enough.

| Gate | Behavior |
|---|---|
| Formatter | Auto-fix, then fail if any file changed |
| Linter | Gate net-new and modified code only. Do not gate untouched files. |
| Type-check | Fail hard |
| Secret scan | Fail hard on the full diff |

For TypeScript configs, copy from `reference/perishable-ts.md`.

After installing, verify: make a trivial commit that violates a gate, confirm it blocks. Then make a clean commit, confirm it passes.

## 4. Mirror gates in CI

Add the same format/lint/type-check/test commands to CI. Require them on the branch before merge. Local hooks are feedback only; CI is the enforcement boundary.

## 5. Write agent rules

Create `AGENTS.md` at the target repo root. Include only:
- Exact stack commands the agent can't infer.
- Counterintuitive conventions.
- The rule: never edit `biome.json`, `tsconfig.json`, `.pre-commit-config.yaml`, or delete/skip a test to pass a check.
- The gate-failure loop: read error → fix exact issue → re-run → proceed when green.

See `reference/perishable-ts.md` for an example.

## Done when

- All three isolation boxes checked in `AGENTS.md`. Paste the filled checklist.
- A net-new violation is blocked. Paste the command and its blocked output.
- A clean commit passes. Paste the command and exit code.
- CI runs the same gates with branch protection. Paste the CI config.
- `AGENTS.md` exists at the target repo root. Paste the file path.

Proceed to `skills/work-order/SKILL.md`.
