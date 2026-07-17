## Done. All 5 field-return steps verified:

| Step | Status | Evidence |
|---|---|---|
| **1. Stabilize** | ✅ | Mitigation: restart service clears the in-memory Map, unblocking all users |
| **2. Classify** | ✅ | **Station 3** — Logic/behavior bug. Upstream fix: add a test that catches the missing filter |
| **3. Upstream check** | ✅ | Test "allows requests again after the window expires" **fails** against pre-fix code (see failure output above) |
| **4. Fix** | ✅ | Commit `2368678` — uncommented `timestamps = timestamps.filter(t => t > now - 60000)`. All 3 tests pass. |
| **5. Log** | ✅ | Entry appended to `docs/field-returns.md` |
