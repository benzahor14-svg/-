import { createHmac, timingSafeEqual } from 'node:crypto';

const MAX_LENGTH = 4096;

export function validSignature(rawBody, header, secret) {
  const expected = Buffer.from(`sha256=${createHmac('sha256', secret).update(rawBody).digest('hex')}`);
  const actual = Buffer.from(header ?? '');
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

export function incomingMessages(payload) {
  return (payload.entry ?? [])
    .flatMap((e) => e.changes ?? [])
    .flatMap((c) => c.value?.messages ?? [])
    .filter((m) => m.id && m.from && !['reaction', 'system', 'unsupported'].includes(m.type))
    .map((m) => ({ id: m.id, from: m.from, text: m.text?.body ?? null }));
}

export async function sendText(to, body, env = process.env) {
  const version = env.WHATSAPP_API_VERSION || 'v23.0';
  const res = await fetch(`https://graph.facebook.com/${version}/${env.WHATSAPP_PHONE_NUMBER_ID}/messages`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${env.WHATSAPP_TOKEN}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      messaging_product: 'whatsapp',
      to,
      type: 'text',
      text: { body: body.length > MAX_LENGTH ? `${body.slice(0, MAX_LENGTH - 1)}…` : body },
    }),
    signal: AbortSignal.timeout(8000),
  });
  if (!res.ok) throw new Error(`WhatsApp send failed: ${res.status} ${await res.text()}`);
}
