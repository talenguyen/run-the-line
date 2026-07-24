# Python Reference Stack

> Check each tool's current release before copying.

## Toolchain

```text
python      3.12+
pip         (latest)
Ruff        0.x    (formatter + linter, one binary)
mypy        1.x    (type checker)
pytest      8.x    (test runner)
gitleaks    8.x    (secret scanner)
pre-commit  4.x    (gate runner)
git         2.x
gh          2.x    (GitHub CLI, optional)
```

## Install

```bash
pip install ruff mypy pytest pre-commit
# gitleaks: brew install gitleaks  (macOS) or download from github.com/gitleaks/gitleaks
```

## pyproject.toml (Ruff)

```toml
[tool.ruff]
target-version = "py312"

[tool.ruff.lint]
select = ["E", "F", "I", "N", "W", "UP"]

[tool.ruff.format]
quote-style = "double"
```

## mypy.ini

```ini
[mypy]
python_version = 3.12
strict = true
```

## .pre-commit-config.yaml

```yaml
repos:
  - repo: local
    hooks:
      - id: ruff-check
        name: ruff check (lint, staged files only)
        entry: ruff check --fix
        language: system
        types: [python]
        pass_filenames: true
      - id: ruff-format
        name: ruff format (staged files only)
        entry: ruff format
        language: system
        types: [python]
        pass_filenames: true
      - id: mypy
        name: mypy (type-check, whole project)
        entry: mypy .
        language: system
        pass_filenames: false
      - id: gitleaks
        name: gitleaks (secret scan, staged)
        entry: gitleaks protect --no-banner --staged --redact
        language: system
        pass_filenames: false
```

Activate:

```bash
pre-commit install
pre-commit run --all-files
```

## AGENTS.md (example for target repo)

```markdown
# <project> — Agent Guide

## Stack
Python 3.12, pytest, Ruff, mypy, pre-commit. pip.

## Project context
Read `docs/architecture.md` before writing any code. It defines the architecture pattern, conventions, directory map, and domain concepts.
- **Match existing patterns** — when adding code, follow the conventions and structure already present.
- **Gate conventions are non-negotiable** — Ruff/mypy rules override legacy style inconsistencies.
- **When in doubt, open the architecture doc** — don't guess.

## Always
- Write a failing test first, then the implementation.
- Run gates before committing: `ruff check . && ruff format --check . && mypy . && pytest`.
- Paste command output as evidence.

## Never
- `--no-verify`
- Edit pyproject.toml, mypy.ini, or .pre-commit-config.yaml. If a config change is needed, stop and propose it separately.
- Delete or weaken a test to pass. Fix the code.
- Commit secrets or add a dependency without noting why.

## Gate failure loop
1. Read the exact error. 2. Fix that specific issue. 3. Re-run the same gate. 4. Proceed when green.
```
