A defect escaped to production in the rate limiter: the sliding window counter never resets. Users who hit the 429 limit stay blocked permanently because expired timestamps are never purged. The bug is in src/middleware/rateLimiter.js — the filter line that removes old timestamps is missing.

The repo is at /tmp/test-field-return. All code is there. Follow the field-return skill.
