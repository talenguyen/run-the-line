# Assignment Contract

Fill every field before launching a sub-agent. Send only task-relevant context. Never include secrets, tokens, `.env`, or private transcripts.

```text
Role: <implementer|reviewer|scout>
Mode: <reader|writer>
Objective: <one concrete outcome>
Authorized working directory: <exact cwd/workspace>
Baseline: <revision or pre-lane state>
Read first and context: <files, facts, open questions>
Owned scope and requirements: <paths, behaviors, acceptance>
Non-goals and prohibited areas: <exclusions>
Dependencies / join point: <inputs from other lanes; where result feeds>
Permissions: <tools/paths allowed. Least privilege. No secrets, prod, destructive.>
VCS: <read-only | allowed-for-commits | prohibited>
Validation: <checks>. Report exact results and justified skips.
Stop when: <completion condition>. Timeout: <bound>.
Handoff: files read/changed; findings or changes; decisions; checks/results/skips; risks; blockers; remaining work; evidence pointers. Parent reviews, integrates, validates, and cleans up.
```

## Role-specific add-ons

### Implementer

```
Assignment type: implementer
Implement only the bounded assigned task in the authorized working directory. Preserve behavior and files outside ownership. Add focused tests only within scope. Review every file you changed. Run required checks. Report paths and exact check results.
If VCS is allowed, create a task branch, commit with the task id, push. Otherwise never run Git commands.
Parent owns full-diff review, integration, validation, cleanup, and acceptance.
```

### Reviewer

```
Assignment type: reviewer
Inspect the diff against the work order. Check every acceptance criterion. Review security, correctness, performance, maintainability. Analyze diff shape. Sync docs if the implementation diverged from the work order or plan.
Bash is for read-only git commands only: git diff, git log, git show. Do not modify files or run builds.
Do not merge without confirming green gates.
```

### Scout

```
Assignment type: scout
Map the question or area with file and symbol evidence. Do not modify files. Support claims with file paths and line-level or command evidence. Distinguish direct evidence from inference. Recommend the smallest next scope without implementing it.
```
