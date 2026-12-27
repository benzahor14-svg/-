// Discord calls this address for every command and button press.
import { waitUntil } from '@vercel/functions';
import { handle } from '../../lib/handlers.js';
import { open, validSignature } from '../../lib/seal.js';

export async function POST(request) {
  const bot = open(new URL(request.url).pathname.split('/').pop());
  if (!bot) return new Response('unknown bot', { status: 404 });
  const body = await request.text();
  if (!validSignature(bot.publicKey, request.headers.get('x-signature-ed25519'), request.headers.get('x-signature-timestamp'), body)) {
    return new Response('invalid request signature', { status: 401 });
  }
  return Response.json(await handle(JSON.parse(body), bot.token, waitUntil));
}
