import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { beforeEach, test } from 'node:test';
import { GET, POST } from '../api/webhook.js';

Object.assign(process.env, {
  WHATSAPP_TOKEN: 't', WHATSAPP_PHONE_NUMBER_ID: '1', WHATSAPP_APP_SECRET: 's', WHATSAPP_VERIFY_TOKEN: 'v',
  ADMIN_PHONES: '+972-50-1', KV_REST_API_URL: 'https://redis.test', KV_REST_API_TOKEN: 'r',
});

let sent, seen, coupons, sendStatus;
beforeEach(() => { sent = []; seen = new Set(); coupons = new Map(); sendStatus = 200; });

globalThis.fetch = async (url, { body }) => {
  const data = JSON.parse(body);
  if (url !== 'https://redis.test') {
    if (sendStatus === 200) sent.push(data);
    return new Response('{}', { status: sendStatus });
  }
  const [cmd, key, field, value] = data;
  const run = {
    SET: () => (seen.has(key) ? null : (seen.add(key), 'OK')),
    DEL: () => Number(seen.delete(key)),
    HSET: () => (coupons.set(field, value), 1),
    HDEL: () => Number(coupons.delete(field)),
    HVALS: () => [...coupons.values()],
  };
  return Response.json({ result: run[cmd]() });
};

function post(value, secret = 's') {
  const body = JSON.stringify({ entry: [{ changes: [{ value }] }] });
  const signature = `sha256=${createHmac('sha256', secret).update(body).digest('hex')}`;
  return POST(new Request('https://bot.test/api/webhook', { method: 'POST', body, headers: { 'x-hub-signature-256': signature } }));
}
const text = (id, from, body) => ({ messages: [{ id, from, type: 'text', text: { body } }] });

test('verification handshake', async () => {
  const url = 'https://bot.test/api/webhook?hub.mode=subscribe&hub.challenge=42&hub.verify_token=';
  assert.equal(await GET(new Request(`${url}v`)).text(), '42');
  assert.equal(GET(new Request(`${url}x`)).status, 403);
});

test('admin adds, customer finds', async () => {
  assert.equal((await post(text('1', '972501', 'הוסף קפה | A1 | מתנה'))).status, 200);
  await post(text('2', '972502', 'קפה'));
  assert.equal(sent[1].to, '972502');
  assert.match(sent[1].text.body, /A1/);
});

test('rejects a forged signature', async () => {
  assert.equal((await post(text('1', '972501', 'הי'), 'wrong')).status, 401);
  assert.equal(sent.length, 0);
});

test('answers a repeated delivery once, and ignores status updates', async () => {
  await post(text('1', '972502', 'הי'));
  await post(text('1', '972502', 'הי'));
  assert.equal((await post({ statuses: [{}] })).status, 200);
  assert.equal(sent.length, 1);
});

test('a failed send can be retried', async () => {
  sendStatus = 500;
  assert.equal((await post(text('1', '972502', 'הי'))).status, 500);
  sendStatus = 200;
  assert.equal((await post(text('1', '972502', 'הי'))).status, 200);
  assert.equal(sent.length, 1);
});
