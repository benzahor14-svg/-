import { createHash, timingSafeEqual } from 'node:crypto';

const MAX_LENGTH = 4096;

/** Sent to Telegram when connecting, and returned by it with every update. Derived, so there is one key to configure. */
export const webhookSecret = (token) => createHash('sha256').update(`webhook:${token}`).digest('hex');

export function validSecret(header, token) {
  const expected = Buffer.from(webhookSecret(token));
  const actual = Buffer.from(header ?? '');
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

/** The bot writes bold as *text*. Coupon codes become tap-to-copy. */
export function toHtml(text) {
  const short = text.length > MAX_LENGTH ? `${text.slice(0, MAX_LENGTH - 1)}…` : text;
  return short
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/^קוד: \*(.+)\*$/gm, 'קוד: <code>$1</code>')
    .replace(/\*([^*\n]+)\*/g, '<b>$1</b>');
}

export async function telegram(token, method, params = {}) {
  const res = await fetch(`https://api.telegram.org/bot${token}/${method}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(8000),
  });
  const body = await res.json();
  if (!body.ok) {
    throw Object.assign(new Error(`Telegram ${method} failed: ${body.error_code} ${body.description}`), { code: body.error_code });
  }
  return body.result;
}
