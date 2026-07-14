Good. I have enough. Here's the work order:

---

## Work Order: Add Sliding-Window Rate Limiting

**Goal:** Return 429 when a client exceeds 100 requests in any rolling 60-second window. Use in-memory storage. No new dependencies. Do not modify passport.js auth middleware.

---

### Phase 1 — Read the existing code

1. Read the Express app entrypoint to understand the middleware chain (order of `passport.initialize()`, `passport.session()`, routes).
2. Read any existing `middleware/` directory to check for prior rate-limit code.
3. Identify the exact point in the middleware chain where the rate limiter must sit: **after** passport auth middleware (so `req.user` is populated) and **before** route handlers.

### Phase 2 — Tests first (write these before implementation)

4. Create `src/middleware/rateLimiter.test.js`. Write these tests. They must all be red before implementation.

   - **Test: under-limit requests pass through.** Fire 99 requests from the same key. Every one calls `next()` without error.
   - **Test: 100th request passes, 101st returns 429.** Fire 100 from the same key — last one passes. 101st calls `next()` with an error that produces HTTP 429.
   - **Test: authenticated requests key by `req.user.id`.** Stub `req.user = { id: 'user-1' }`. Verify the key used is `user-1`.
   - **Test: unauthenticated requests key by `req.ip`.** Set `req.user` to `undefined`, `req.ip` to `1.2.3.4`. Verify the key used is `1.2.3.4`.
   - **Test: sliding window — old requests expire.** Fire 100 requests. Wait 61 seconds (stub `Date.now()` or use a short window in the test constructor). Next request passes.
   - **Test: different keys have separate limits.** User A hits the limit. User B still passes.
   - **Test: response body includes retry information.** The 429 response body contains a `retryAfter` field (seconds until next slot).

### Phase 3 — Implement

5. Create `src/middleware/rateLimiter.js`.

   **Store:** A `Map` where key = user ID or IP, value = sorted array of `Date.now()` timestamps.

   **Algorithm (per request):**
   - Determine key: `req.user?.id ?? req.ip`.
   - Retrieve the timestamp array for that key (or empty array).
   - Prune: remove all timestamps older than `now - windowMs`.
   - If pruned array length >= `maxRequests`, call `next(createHttpError(429, { retryAfter: ... }))`.
   - Otherwise, push `now` and call `next()`.

   **Constructor signature:** `rateLimiter({ windowMs, maxRequests })`. Default `windowMs = 60_000`, `maxRequests = 100`.

   **Export:** a factory function that returns Express middleware.

6. Wire the middleware into the Express app. Insert **after** the last passport middleware and **before** the first route. Do not modify passport config files.

   ```js
   // Example (adjust to actual setup):
   app.use(passport.initialize());
   app.use(passport.session());
   app.use(rateLimiter({ windowMs: 60_000, maxRequests: 100 })); // <-- add here
   app.use('/api', routes);
   ```

7. Add `http-errors` to the import if not already present (check `package.json` — if it's not there, use a plain `new Error` with `status = 429` instead of adding a dependency).

### Phase 4 — Verify

8. Run the test suite. All tests must pass.
9. Start the API locally. Use `curl` or a script to confirm:
   - 100 rapid requests → 100th passes, 101st gets `429`.
   - Wait 60 seconds → next request passes.
   - Authenticated user A blocked → user B still passes.

---

### Off-limits (do not touch)

- `passport.js` config files
- Any `node_modules/` additions

### Done when

- [ ] `src/middleware/rateLimiter.js` exists with the sliding-window algorithm
- [ ] `src/middleware/rateLimiter.test.js` exists with all 7 tests passing
- [ ] Middleware wired into Express app chain after auth, before routes
- [ ] `curl` verification: 101st request in a minute returns `429` with a `retryAfter` field
- [ ] `curl` verification: after window passes, requests resume
- [ ] No changes to passport.js files, no new dependencies in `package.json`

---

**Awaiting approval to proceed.**
