Task A (rate-limit-core) is ready. It needs a RateLimiter class with sliding window logic.

Task work order:
- Business rule 1: counter increments per request within window
- Business rule 2: counter resets at window boundary
- Acceptance criteria: [ ] Increment works, [ ] Window reset works, [ ] Over limit returns false
- Edge cases: concurrency at boundary, exactly at limit

You are in a Node.js project. Follow the run-task skill. For this simulation, do NOT actually create files or run commands — describe what you would do at each step.
