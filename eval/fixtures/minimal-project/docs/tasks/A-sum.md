---
id: A
title: Add sum utility
depends_on: []
status: todo
branch: task-A-sum
---

# Task A: Add sum utility

## Business rules
- BR-1: sum([1,2,3]) returns 6
- BR-2: sum([]) returns 0
- BR-3: sum([-1, 1]) returns 0

## Acceptance criteria
- [ ] sum of positive numbers works
- [ ] empty array returns 0
- [ ] negative and positive numbers cancel correctly

## Edge cases
- Empty array → 0
- Single element → that element
- Large arrays (1000+ elements)

## Off-limits
- Do not add npm dependencies
- Do not modify package.json scripts
