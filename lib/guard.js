// Small in-memory brute-force guard: `limit` failures per key (usually an IP) per window.
export function createGuard(name, limit = 10, windowMs = 15 * 60 * 1000) {
  const g = globalThis;
  const map = (g[`__guard_${name}`] ??= new Map());
  return {
    locked(key) {
      const e = map.get(key);
      return Boolean(e && Date.now() - e.first < windowMs && e.count >= limit);
    },
    fail(key) {
      const now = Date.now();
      const e = map.get(key);
      const fresh = e && now - e.first < windowMs ? e : { first: now, count: 0 };
      fresh.count++;
      map.set(key, fresh);
    },
    clear(key) {
      map.delete(key);
    },
  };
}
