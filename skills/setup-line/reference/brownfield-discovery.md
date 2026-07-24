# Brownfield Discovery

> Use when the target repo has existing source code. Produces `docs/architecture.md`.
> References industry-standard patterns: Clean Architecture (Robert Martin), Hexagonal/Ports & Adapters (Cockburn), Layered architecture.

## 1. Map the directory tree

```bash
find . -type f -not -path './node_modules/*' -not -path './.git/*' -not -path './dist/*' -not -path './build/*' -not -path './__pycache__/*' -not -path './.venv/*' | head -200 | sort
```

Group files by top-level directory. Write one sentence per directory describing what it owns.

## 2. Identify the architecture pattern

Compare the directory structure against these industry-standard patterns. Pick the closest match:

| Pattern | Signature | Source |
|---|---|---|
| **Layered** | `controllers/` (or `routes/`), `services/`, `repositories/` (or `models/`, `dal/`). Each layer depends only on the layer below. | Fowler, Patterns of Enterprise Application Architecture |
| **Feature-based** | `features/<name>/` each with its own routes, service, types. Self-contained vertical slices. | Common in React/Next.js projects |
| **Clean Architecture** | `domain/` (entities), `use-cases/` (or `application/`), `adapters/` (or `interfaces/`), `infrastructure/`. Dependencies point inward. | Robert Martin, Clean Architecture |
| **Hexagonal (Ports & Adapters)** | `domain/`, `ports/`, `adapters/`. Business logic at center, I/O at boundary via interfaces. | Alistair Cockburn |
| **Modular monolith** | `modules/<name>/` each with internal layering, shared kernel at root. | Newman, Monolith to Microservices |
| **MVC** | `models/`, `views/`, `controllers/`. Server-rendered, framework-driven (Django, Rails, Laravel, Express+EJS). | Reenskaug, MVC pattern |

If no standard pattern matches, label it **Ad-hoc** and describe the actual organization in 2–3 sentences.

## 3. Discover conventions from existing code

### Naming conventions

Read 5–10 files from different directories. Record the dominant pattern for each category:

| Category | Options | Industry standard |
|---|---|---|
| **File naming** | `kebab-case.ts`, `snake_case.py`, `PascalCase.tsx`, `camelCase.ts` | kebab-case (TS/JS), snake_case (Python) |
| **Variable/function** | camelCase, snake_case | camelCase (TS/JS), snake_case (Python) |
| **Type/class/interface** | PascalCase, snake_case | PascalCase (both) |
| **Constant/enum** | UPPER_SNAKE_CASE, camelCase | UPPER_SNAKE_CASE (both) |

### Test conventions

```bash
find . -name '*.test.*' -o -name '*.spec.*' -o -name '*_test.*' -o -name '*_spec.*' -o -name 'test_*.py' | head -20
```

Record: test file location (co-located, `__tests__/`, `tests/`, `spec/`), naming pattern, test framework detected from imports.

### Import/module style

Check imports in 3–5 files. Record: relative vs path alias, single vs double quotes, sorted or not.

### Error handling pattern

Read 2–3 files that handle errors. Record the pattern: try/catch, Result/Either type, thrown exceptions, error middleware, Go-style `(value, error)` tuples.

### Cross-check: conventions vs gates

The format/lint gate (Biome for TS, Ruff for Python) enforces specific rules. Note every mismatch between existing code and what the gate will enforce:

```bash
# TypeScript: run biome on a sample file, capture violations
npx @biomejs/biome check src/ --max-diagnostics=20 2>&1 | head -40

# Python: run ruff on a sample file
ruff check . --show-fixes 2>&1 | head -40
```

The gates win. Existing code will be auto-fixed on first pre-commit run. Document the post-fix conventions, not the pre-fix inconsistencies.

## 4. Understand the domain

Read files in this order:

1. `README.md` — project purpose
2. `package.json` / `pyproject.toml` — `description` field
3. Main entry point (`src/index.ts`, `app/main.py`, `cmd/server/main.go`)
4. Type definitions / interfaces / models — core entities
5. Database schema / migration files — data model
6. Config files — external integrations

Extract:

- **Project purpose:** one sentence
- **Core entities:** name + what it represents (from types, models, or schema)
- **Main workflows:** 2–3 sentences on what the system does end-to-end from a user's perspective

## 5. Write `docs/architecture.md`

Create the directory and file:

```bash
mkdir -p docs
```

Use this exact template. Fill every section — no placeholders:

```markdown
# Architecture: <project-name>

## Purpose
<one sentence — what this project does>

## Architecture pattern
**Pattern:** <Layered | Feature-based | Clean Architecture | Hexagonal | Modular monolith | MVC | Ad-hoc>
**Why:** <one sentence — inferred from code structure>

## Tech stack
| Layer | Technology | Version |
|---|---|---|
| Runtime | <Node, Python, Go, etc.> | <detected version> |
| Package manager | <npm, pnpm, pip, etc.> | <detected version> |
| Framework | <Express, FastAPI, Django, etc. or N/A> | <detected version> |
| Database | <PostgreSQL, SQLite, etc. or N/A> | — |
| ORM / query builder | <Drizzle, Prisma, SQLAlchemy, etc. or N/A> | <detected version> |
| Test runner | <Vitest, Jest, pytest, etc.> | <detected version> |
| Formatter + linter | <Biome, Ruff> | <installed version> |
| Type checker | <tsc, mypy> | <installed version> |

## Directory map
```
src/              — <what this directory owns>
  routes/         — <one sentence>
  services/       — <one sentence>
  ...
tests/            — <one sentence>
```

## Conventions

### Tool-enforced (gates)
These are enforced by pre-commit and CI. Do not override.
- **Formatting:** <Biome default config / Ruff default config> — auto-fixed on commit.
- **Lint:** <Biome lint rules / Ruff rules> — blocked on violation.
- **Type strictness:** <tsc strict / mypy strict> — blocked on violation.

### Team conventions (discovered from codebase)
- **File naming:** <pattern> — discovered from <N> files inspected.
- **Test files:** <co-located *.test.ts / tests/ dir / etc.> — discovered from <N> test files.
- **Variable naming:** <camelCase / snake_case>.
- **Type/class naming:** <PascalCase>.
- **Import style:** <relative / path alias @/> — discovered from <N> imports.
- **Error handling:** <typed errors / try-catch / Result type> — discovered from <N> error sites.

## Key domain concepts
| Concept | Source (file/table) | Description |
|---|---|---|
| <Entity1> | <types.ts / users table> | <what it represents> |
| <Entity2> | <...> | <...> |

## External integrations
| Service | Purpose | Config location |
|---|---|---|
| <API name or N/A> | <what it's used for> | <.env / config file> |
```

## 6. Reference architecture doc in AGENTS.md

Append to `AGENTS.md` after the `## Gate failure loop` section:

```markdown
## Project context
Read `docs/architecture.md` before writing any code. It defines the architecture pattern, conventions, directory map, and domain concepts.
- **Match existing patterns** — when adding code, follow the conventions and structure already present.
- **Gate conventions are non-negotiable** — Biome/Ruff rules override legacy style inconsistencies.
- **When in doubt, open the architecture doc** — don't guess.
```

Verify: `test -f docs/architecture.md && grep -q 'docs/architecture.md' AGENTS.md`. Paste the exit code.
