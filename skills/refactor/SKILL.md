---
name: refactor
description: Improve code structure without changing behavior. Simplify, deduplicate, extract, or rename. Trigger when inspect flags maintainability issues, when technical debt accumulates, or when asked to clean up. Use after a feature is done and tests are green.
---

## Guardrails

- Never change behavior. All existing tests must pass before and after.
- Never refactor without passing tests as a safety net.
- Never refactor and add features in the same change — one thing at a time.
- Never skip the test run before starting.

## 1. Confirm safety net

Run the full test suite. Paste the output showing all green. If any test fails, stop — fix tests before refactoring.

## 2. Identify what to improve

Pick one thing. Do not refactor everything at once. Choose from:

| Smell | Action |
|---|---|
| Duplicated logic | Extract shared function or module |
| Long function (>30 lines) | Split into smaller functions |
| Poor name | Rename for clarity |
| Deep nesting (>3 levels) | Flatten with early returns or guards |
| Mixed responsibilities | Separate into single-purpose units |
| Dead code | Delete it |
| Magic numbers | Extract as named constants |
| Complex conditional | Replace with lookup table or polymorphism |

If inspect flagged specific issues, start there.

## 3. Plan the change

Write a one-line description of the refactor. Example: "Extract rate limit key resolution into `getKey(req)`."

## 4. Refactor

1. Create branch `refactor/<slug>`.
2. Make the change. Keep it small — one refactor per commit.
3. Run the full test suite. Paste the output.
4. If tests fail, fix until green. Do not change tests unless they tested implementation details, not behavior.
5. If you must change a test, note why in the commit message.

## 5. Verify no behavior change

- Diff must not touch test assertions that verify business rules.
- Run `git diff main --stat` — the diff should be focused on the refactor target.
- If any new code paths were introduced, add tests for them.

## 6. Commit

Commit with format: `refactor: <what> — <why>`

Example: `refactor: extract getKey() from rate limiter — deduplicate key resolution logic`

## 7. Update documentation

If the refactor changed function names, file locations, or module boundaries:
- Update any work order or plan documents that reference the old names.
- Update README or architecture docs if module structure changed.

## Done when

- Full test suite passes before and after. Paste both outputs.
- The refactor is a single, focused change. Show the diff stat.
- No business-rule test assertions changed. If they did, note why.
- Documentation is updated if names or paths changed.
- Commit message follows `refactor:` format.
