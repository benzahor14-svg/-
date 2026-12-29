import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { GET, POST } from '../api/telegram.js';
import { toHtml, webhookSecret } from '../lib/telegram.js';

let calls, failure, coupons, seen;
beforeEach(() => {
  calls = []; failure = null; coupons = new Map(); seen = new Set();
  Object.assign(process.env, { TELEGRAM_BOT_TOKEN: 'T', TELEGRAM_ADMIN_IDS: '7, 8', KV_REST_API_URL: 'https://redis.test', KV_REST_API_TOKEN: 'r' });
});

globalThis.fetch = async (url, { body }) => {
  const data = JSON.parse(body);
  if (url === 'https://redis.test') {
    const [cmd, key, field, value] = data;
    const run = {
      SET: () => (seen.has(key) ? null : (seen.add(key), 'OK')),
      DEL: () => Number(seen.delete(key)),
      HSET: () => (coupons.set(field, value), 1),
      HVALS: () => [...coupons.values()],
    };
    return Response.json({ result: run[cmd]() });
  }
  assert.ok(url.startsWith('https://api.telegram.org/botT/'));
  if (failure) return Response.json({ ok: false, error_code: failure, description: 'x' }, { status: failure });
  calls.push([url.split('/').pop(), data]);
  return Response.json({ ok: true, result: { username: 'my_bot' } });
};

let nextId = 1;
const send = (text, { from = 1, secret = webhookSecret('T'), id = nextId++, type = 'private' } = {}) =>
  POST(new Request('https://bot.test/api/telegram', {
    method: 'POST',
    headers: { 'x-telegram-bot-api-secret-token': secret },
    body: JSON.stringify({ update_id: id, message: { text, from: { id: from }, chat: { id: from, type } } }),
  }));
const last = () => calls.at(-1)[1].text;

test('connects the webhook and links to the bot', async () => {
  const text = await (await GET(new Request('https://bot.test/api/telegram'))).text();
  assert.match(text, /t\.me\/my_bot/);
  assert.equal(calls[1][1].url, 'https://bot.test/api/telegram');
  assert.match(calls[1][1].secret_token, /^[\w-]{1,256}$/);
  assert.doesNotMatch(text, /botT/);
});

test('says what is missing without a token', async () => {
  delete process.env.TELEGRAM_BOT_TOKEN;
  assert.equal((await GET(new Request('https://bot.test/'))).status, 503);
  assert.equal((await send('היי')).status, 500);
});

test('greets, shows the id, answers media', async () => {
  for (const t of ['היי', '/start', undefined]) { await send(t); assert.match(last(), /בוט הקופונים/); }
  await send('/id', { from: 55 });
  assert.match(last(), /55/);
});

test('admin adds, visitor finds, visitor cannot add', async () => {
  await send('הוסף קפה | B2', { from: 1 });
  assert.equal(coupons.size, 0);
  await send('הוסף קפה | A_1 | קנה <1> & קבל', { from: 8 });
  await send('קפה');
  assert.match(last(), /<code>A_1<\/code>/);
  assert.match(last(), /&lt;1&gt; &amp;/);
});

test('does not claim to save without a database', async () => {
  delete process.env.KV_REST_API_URL;
  await send('הוסף קפה | A1', { from: 7 });
  assert.match(last(), /לא מחובר/);
});

test('rejects a wrong secret, ignores groups, answers repeats once', async () => {
  assert.equal((await send('היי', { secret: 'x' })).status, 401);
  await send('היי', { type: 'group' });
  assert.equal(calls.length, 0);
  await send('היי', { id: 999 });
  await send('היי', { id: 999 });
  assert.equal(calls.length, 1);
});

test('retries failures, but not a blocked bot', async () => {
  failure = 500;
  assert.equal((await send('היי', { id: 1000 })).status, 500);
  failure = null;
  await send('היי', { id: 1000 });
  assert.equal(calls.length, 1);
  failure = 403;
  assert.equal((await send('היי')).status, 200);
});

test('html is balanced', () => assert.equal(toHtml('*א* ב* <'), '<b>א</b> ב* &lt;'));
