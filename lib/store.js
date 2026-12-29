import { COUPONS } from './data.js';

const KEY = 'coupons';
const fieldOf = (code) => code.toLowerCase();

export function memoryStore(initial = []) {
  const coupons = new Map(initial.map((c) => [fieldOf(c.code), c]));
  const seen = new Set();
  return {
    list: async () => [...coupons.values()],
    add: async (c) => void coupons.set(fieldOf(c.code), c),
    remove: async (code) => coupons.delete(fieldOf(code)),
    claim: async (id) => !seen.has(id) && !!seen.add(id),
    release: async (id) => void seen.delete(id),
  };
}

export function redisStore(env = process.env) {
  const url = env.KV_REST_API_URL || env.UPSTASH_REDIS_REST_URL;
  const token = env.KV_REST_API_TOKEN || env.UPSTASH_REDIS_REST_TOKEN;
  if (!url || !token) throw new Error('Redis is not configured: set KV_REST_API_URL and KV_REST_API_TOKEN');

  async function redis(...command) {
    const res = await fetch(url, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(command),
      signal: AbortSignal.timeout(5000),
    });
    const body = await res.json();
    if (!res.ok || body.error) throw new Error(`Redis ${command[0]} failed: ${body.error ?? res.status}`);
    return body.result;
  }

  return {
    list: async () => (await redis('HVALS', KEY)).map((v) => JSON.parse(v)),
    add: (c) => redis('HSET', KEY, fieldOf(c.code), JSON.stringify(c)),
    remove: async (code) => (await redis('HDEL', KEY, fieldOf(code))) === 1,
    // Meta can deliver the same message more than once; only the first claim wins.
    claim: async (id) => (await redis('SET', `seen:${id}`, '1', 'NX', 'EX', '86400')) === 'OK',
    release: (id) => redis('DEL', `seen:${id}`),
  };
}

export const redisConfigured = (env = process.env) => Boolean(env.KV_REST_API_URL || env.UPSTASH_REDIS_REST_URL);

/** The database, or the coupons in data.js until one is connected. */
export const openStore = () => (redisConfigured() ? redisStore() : memoryStore(COUPONS));
