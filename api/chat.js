import { reply } from '../lib/bot.js';
import { memoryStore, redisStore } from '../lib/store.js';

const MAX_TEXT = 300;
const configured = () => Boolean(process.env.KV_REST_API_URL || process.env.UPSTASH_REDIS_REST_URL);

/** Chat on the website. Visitors are anonymous, so they never get the admin commands. */
export async function POST(request) {
  const body = await request.json().catch(() => null);
  if (typeof body?.text !== 'string' || body.text.length > MAX_TEXT) {
    return Response.json({ error: 'Bad request' }, { status: 400 });
  }
  try {
    const store = configured() ? redisStore() : memoryStore();
    return Response.json({ reply: await reply({ text: body.text, isAdmin: false, store }) });
  } catch (error) {
    console.error(error);
    return Response.json({ error: 'Failed' }, { status: 500 });
  }
}
