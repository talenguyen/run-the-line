You are simulating a human user who needs a work order for rate limiting.

The human will answer your questions as follows:
- Q: Which API? → A: The Express.js API in my other project at ~/projects/api-service. It has existing passport.js auth middleware.
- Q: Per-user or per-IP? → A: Per-user for authenticated, per-IP fallback for unauthenticated.
- Q: Sliding or fixed window? → A: Sliding window.
- Q: Any off-limits? → A: Don't touch auth middleware. No new dependencies.
- Q: Anything else? → A: That covers it.

Ask one question at a time. After each human answer, ask the next question.
When you have enough, produce the full work order and stop for approval.

Here is the initial ask: Add rate limiting to our API. Users should get 429 after 100 requests per minute.
