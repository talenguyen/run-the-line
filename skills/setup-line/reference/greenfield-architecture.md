# Greenfield Architecture

> Use when the target repo has no existing source code. Produces `docs/architecture.md`.
> References industry-standard patterns: Clean Architecture (Robert Martin), Hexagonal/Ports & Adapters (Cockburn), Layered architecture.

## 1. Elicit project purpose

Ask: "What does this project do? One sentence."

## 2. Choose architecture pattern

Present these industry-standard patterns. Recommend one based on project type. Ask the human to confirm:

| Project type | Recommended pattern | Reason |
|---|---|---|
| REST API / backend service | **Layered** (Controller → Service → Repository) | Simplest pattern. Well-understood. Easy to test. Every framework supports it. |
| Full-stack web app (Next.js, Remix, SvelteKit) | **Feature-based** | Scales with team size. Keeps related code together. Framework-native. |
| Domain-heavy app (complex business rules, long-lived) | **Clean Architecture** or **Hexagonal** | Isolates business logic from infrastructure. Swap databases, APIs, UIs without touching domain. |
| Monorepo / multi-team platform | **Modular monolith** | Independent modules with shared kernel. Deploy together, split later if needed. |
| Server-rendered app (Django, Rails, Laravel) | **MVC** | Framework convention. Don't fight the framework. |

Do not offer patterns the framework doesn't support. Django is MVC — don't suggest Clean Architecture. Next.js is feature-based (App Router) — don't suggest Layered.

## 3. Choose tech stack details

Stack detection already identified runtime and package manager. Fill in the rest:

Ask one question per layer. Recommend the standard choice. Only ask if the answer isn't obvious from the project type:

| Layer | Standard choice | When to ask |
|---|---|---|
| Web framework | Express/Fastify (Node), FastAPI/Django (Python) | Ask if multiple are viable |
| Database | PostgreSQL (default for production), SQLite (for CLI tools, single-user) | Always ask |
| ORM | Drizzle/Prisma (Node), SQLAlchemy (Python) | Ask if the human has a preference |
| Test runner | Vitest (Node), pytest (Python) | Don't ask — these are set by the gate config |

## 4. Choose conventions

Conventions fall into two categories. Present them this way to the human.

### Tool-enforced (not up for debate)

These are set by the pre-commit gates. The human cannot change them without a separate proposal to modify gate config:

| Convention | Enforced by | Rule |
|---|---|---|
| Formatting (quotes, semicolons, indentation, line width) | Biome / Ruff | Default config |
| Lint (unused vars, import order, no any, etc.) | Biome / Ruff | Default ruleset |
| Type strictness | tsc strict / mypy strict | No implicit any, strict null checks |
| Secret scanning | gitleaks | Blocks commits with secrets |

### Human-decided (ask, recommend, confirm)

Present the industry standard as the recommendation. Ask only if the human pushes back:

| Decision | Industry standard (TS) | Industry standard (Python) | Source |
|---|---|---|---|
| File naming | kebab-case (`user-service.ts`) | snake_case (`user_service.py`) | Google TS Style Guide / PEP 8 |
| Variable/function naming | camelCase (`getUser`) | snake_case (`get_user`) | Google TS Style Guide / PEP 8 |
| Type/class naming | PascalCase (`UserService`) | PascalCase (`UserService`) | Both style guides agree |
| Constant naming | UPPER_SNAKE_CASE (`MAX_RETRIES`) | UPPER_SNAKE_CASE (`MAX_RETRIES`) | Both style guides agree |
| Test file location | Co-located (`user-service.test.ts`) | `tests/` directory (`tests/test_user_service.py`) | Vitest convention / pytest convention |
| Test file naming | `*.test.ts` or `*.spec.ts` | `test_*.py` | Framework convention |
| Import style | Path alias `@/` prefix | Absolute imports from project root | Community standard |
| Error handling | Typed domain errors + try/catch at boundary | Exceptions with custom hierarchy | Idiomatic for each language |

Pitch to the human: "These are the industry-standard conventions for <language>. I'll use them unless you have a specific reason to deviate. OK?"

If the human wants a different convention, record it. If they have no preference, use the industry standard.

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
**Pattern:** <Layered | Feature-based | Clean Architecture | Hexagonal | Modular monolith | MVC>
**Why:** <one sentence — why this pattern was chosen for this project>

## Tech stack
| Layer | Technology | Version |
|---|---|---|
| Runtime | <Node, Python, Go, etc.> | <version> |
| Package manager | <npm, pnpm, pip, etc.> | <version> |
| Framework | <Express, FastAPI, Django, etc. or N/A> | <version> |
| Database | <PostgreSQL, SQLite, etc. or N/A> | — |
| ORM / query builder | <Drizzle, Prisma, SQLAlchemy, etc. or N/A> | <version> |
| Test runner | <Vitest, Jest, pytest, etc.> | <version> |
| Formatter + linter | <Biome, Ruff> | <version> |
| Type checker | <tsc, mypy> | <version> |

## Directory map
```
src/              — <what this directory will own>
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

### Team conventions
- **File naming:** <kebab-case / snake_case> — per <Google TS Style Guide / PEP 8>.
- **Test files:** <co-located *.test.ts / tests/ dir> — per <framework convention>.
- **Variable/function naming:** <camelCase / snake_case>.
- **Type/class naming:** <PascalCase>.
- **Constant naming:** <UPPER_SNAKE_CASE>.
- **Import style:** <path alias @/ / absolute imports>.
- **Error handling:** <typed errors + try/catch / exception hierarchy> — idiomatic for <language>.

## Key domain concepts
| Concept | Description |
|---|---|
| <Entity1> | <what it represents> |
| <Entity2> | <what it represents> |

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
- **Follow the architecture pattern** — don't introduce new patterns without updating the architecture doc.
- **Gate conventions are non-negotiable** — Biome/Ruff rules are the single source of truth for formatting and lint.
- **Team conventions are decisions** — they were chosen for this project. Match them. If a convention needs to change, propose it separately with a reason.
- **When in doubt, open the architecture doc** — don't guess.
```

Verify: `test -f docs/architecture.md && grep -q 'docs/architecture.md' AGENTS.md`. Paste the exit code.
