import { reply } from '../lib/bot.js';
import { openStore } from '../lib/store.js';

const MAX_TEXT = 300;

/** Chat on the website. Visitors are anonymous, so they never get the admin commands. */
export async function POST(request) {
  const body = await request.json().catch(() => null);
  if (typeof body?.text !== 'string' || body.text.length > MAX_TEXT) {
    return Response.json({ error: 'Bad request' }, { status: 400 });
  }
  try {
    return Response.json({ reply: await reply({ text: body.text, isAdmin: false, store: openStore() }) });
  } catch (error) {
    console.error(error);
    return Response.json({ error: 'Failed' }, { status: 500 });
  }
}
