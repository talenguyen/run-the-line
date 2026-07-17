Set up this repository for the line. The repo is at /tmp/test-setup-line.

Confirm isolation, detect the stack (Node.js/TypeScript), install pre-commit gates (biome for format/lint, tsc for type-check, secret scan), verify gates block violations, mirror in CI (.github/workflows/ci.yml), and write AGENTS.md at the repo root.

The repo is small — just a package.json. You can install pre-commit hooks. Do NOT modify the eval/ directory in run-the-line-skills. Work in /tmp/test-setup-line.
