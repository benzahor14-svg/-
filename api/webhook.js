import { reply } from '../lib/bot.js';
import { redisStore } from '../lib/store.js';
import { incomingMessages, sendText, validSignature } from '../lib/whatsapp.js';

/** Meta calls this once, when the webhook is set up. */
export function GET(request) {
  const params = new URL(request.url, 'http://localhost').searchParams;
  const token = process.env.WHATSAPP_VERIFY_TOKEN;
  if (token && params.get('hub.mode') === 'subscribe' && params.get('hub.verify_token') === token) {
    return new Response(params.get('hub.challenge') ?? '', { headers: { 'Content-Type': 'text/plain' } });
  }
  return new Response('Forbidden', { status: 403 });
}

export async function POST(request) {
  const secret = process.env.WHATSAPP_APP_SECRET;
  if (!secret) {
    console.error('WHATSAPP_APP_SECRET is not set');
    return new Response('Not configured', { status: 500 });
  }
  const raw = await request.text();
  if (!validSignature(raw, request.headers.get('x-hub-signature-256'), secret)) {
    return new Response('Bad signature', { status: 401 });
  }

  const messages = incomingMessages(JSON.parse(raw));
  if (!messages.length) return new Response('OK');

  const admins = (process.env.ADMIN_PHONES ?? '').split(',').map((p) => p.replace(/\D/g, '')).filter(Boolean);
  let failed = false;
  for (const { id, from, text } of messages) {
    let store;
    let claimed = false;
    try {
      store = redisStore();
      claimed = await store.claim(id);
      if (!claimed) continue;
      await sendText(from, await reply({ text, isAdmin: admins.includes(from), store }));
    } catch (error) {
      console.error(error);
      failed = true;
      if (claimed) await store.release(id).catch(console.error);
    }
  }
  // A non-200 answer makes Meta deliver again; messages already answered stay claimed.
  return new Response(failed ? 'Error' : 'OK', { status: failed ? 500 : 200 });
}
