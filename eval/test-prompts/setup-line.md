Set up this repository for the line. Confirm isolation, detect the stack, install pre-commit gates (format, lint, type-check, secret scan), verify gates work, mirror in CI, and write AGENTS.md.

The repo is a TypeScript project. You can assume:
- Node.js and npm are available
- The project uses TypeScript with tsconfig.json
- You can install pre-commit hooks
- Create a basic CI config (.github/workflows/ci.yml)
- AGENTS.md should go in the repo root
