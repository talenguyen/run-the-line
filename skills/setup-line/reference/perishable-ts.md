# TypeScript Reference Stack

> Verified 2026-07-13. Check each tool's current release before copying.

## Toolchain

```text
node        24.18.0
npm         11.16.0
TypeScript  7.0.2
Biome       2.5.3
Vitest      4.1.10
gitleaks    8.30.1
pre-commit  4.6.0
git         2.50.1
gh          2.93.0
```

## Install

```bash
npm install -D typescript vitest @biomejs/biome
npx @biomejs/biome init
npm pkg set type=module
```

## biome.json

```json
{
  "vcs": {
    "enabled": true,
    "clientKind": "git",
    "useIgnoreFile": true
  }
}
```

## .pre-commit-config.yaml

```yaml
repos:
  - repo: local
    hooks:
      - id: biome-check
        name: biome check (format + lint, auto-fix, staged files only)
        entry: npx @biomejs/biome check --write --no-errors-on-unmatched
        language: system
        types_or: [ts, tsx, javascript, jsx, json]
        pass_filenames: true
      - id: gitleaks
        name: gitleaks (secret scan, staged)
        entry: gitleaks protect --no-banner --staged --redact
        language: system
        pass_filenames: false
      - id: tsc
        name: tsc (type-check, whole project)
        entry: npx tsc --noEmit
        language: system
        pass_filenames: false
        files: '\.(ts|tsx)$'
```

Activate:
```bash
pre-commit install
pre-commit run --all-files
```

## AGENTS.md example for target repo

```markdown
# <project> — Agent Guide

## Stack
TypeScript (ESM), Vitest, Biome, pre-commit. npm.

## Project context
Read `docs/architecture.md` before writing any code. It defines the architecture pattern, conventions, directory map, and domain concepts.
- **Match existing patterns** — when adding code, follow the conventions and structure already present.
- **Gate conventions are non-negotiable** — Biome/tsc rules override legacy style inconsistencies.
- **When in doubt, open the architecture doc** — don't guess.

## Always
- Write a failing test first, then the implementation.
- Run gates before committing: `biome check`, `tsc --noEmit`, `vitest run`.
- Paste command output as evidence.

## Never
- `--no-verify`
- Edit biome.json, tsconfig.json, or .pre-commit-config.yaml. If a config change is needed, stop and propose it separately.
- Delete or weaken a test to pass. Fix the code.
- Commit secrets or add a dependency without noting why in the PR.

## Gate failure loop
1. Read the exact error. 2. Fix that specific issue. 3. Re-run the same gate. 4. Proceed when green.
```

## Stack adaptation

| Role | TypeScript | Python |
|---|---|---|
| Formatter + linter | Biome | Ruff |
| Type checker | `tsc --noEmit` | mypy / pyright |
| Test runner | Vitest | pytest |
| Secret scanner | gitleaks | gitleaks |
| Gate runner | pre-commit | pre-commit |
