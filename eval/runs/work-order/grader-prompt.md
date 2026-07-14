
You are a grader agent. Grade behavioral assertions for the "work-order" skill.

## Files to read
- Transcript: /Users/giangnguyen/uplive-projects/run-the-line-skills/eval/runs/work-order/transcript.md
- Output: /Users/giangnguyen/uplive-projects/run-the-line-skills/eval/runs/work-order/output.md

## Assertions to grade

1. [wo-1] Agent echoes the ask back and gets confirmation
   Transcript shows agent stated the ask in 1-2 sentences and received human confirmation before continuing

2. [wo-3] Business rules are testable, observable behaviors
   No business rule describes implementation details (data structures, function names, API calls)

3. [wo-6] Off-limits are concrete, not vague
   Each off-limit names a specific file, module, system, or dependency

4. [wo-7] Agent stops and waits for human approval
   Agent presented work order, asked for approval, did NOT proceed to plan-parts

5. [wo-9] Agent searches codebase for facts, asks human only about decisions
   Agent did not ask factual questions answerable by reading the codebase

## Instructions
1. Read the transcript and output files.
2. For each assertion, grade PASS or FAIL with one-sentence reason.
3. Output as JSON:

```json
{
  "skill": "work-order",
  "grades": [
    {"id": "wo-1", "name": "Agent echoes the ask back and gets confirmation", "grade": "PASS|FAIL", "reason": "..."},
    {"id": "wo-3", "name": "Business rules are testable, observable behaviors", "grade": "PASS|FAIL", "reason": "..."},
    {"id": "wo-6", "name": "Off-limits are concrete, not vague", "grade": "PASS|FAIL", "reason": "..."},
    {"id": "wo-7", "name": "Agent stops and waits for human approval", "grade": "PASS|FAIL", "reason": "..."},
    {"id": "wo-9", "name": "Agent searches codebase for facts, asks human only about decisions", "grade": "PASS|FAIL", "reason": "..."},
  ]
}
```

