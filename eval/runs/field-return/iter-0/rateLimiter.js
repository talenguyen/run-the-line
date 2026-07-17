// Bug: counter never resets
const store = new Map();

function rateLimiter(req, res, next) {
  const key = req.ip;
  const now = Date.now();
  const windowMs = 60000;
  const max = 100;
  
  let timestamps = store.get(key) || [];
  // BUG: should filter out expired timestamps here
  // Missing: timestamps = timestamps.filter(t => t > now - windowMs);
  
  if (timestamps.length >= max) {
    return res.status(429).json({ error: 'Too Many Requests' });
  }
  
  timestamps.push(now);
  store.set(key, timestamps);
  next();
}

module.exports = rateLimiter;
