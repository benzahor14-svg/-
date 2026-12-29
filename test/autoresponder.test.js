import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { POST } from '../api/autoresponder.js';
import { COUPONS } from '../lib/data.js';

const shipped = [...COUPONS];
before(() => COUPONS.splice(0, COUPONS.length, { names: ['קפה', 'Cafe'], code: 'A1', description: '', expires: null }));
after(() => COUPONS.splice(0, COUPONS.length, ...shipped));

const ask = async (message, extra = {}) => {
  const res = await POST(new Request('https://bot.test/', { method: 'POST', body: JSON.stringify({ query: { sender: 'x', message, ...extra } }) }));
  return (await res.json()).replies.map((r) => r.message).join();
};

test('greets, lists and finds', async () => {
  for (const t of ['היי', 'היי!', 'הי', 'קופון']) assert.match(await ask(t), /בוט הקופונים/, t);
  assert.match(await ask('חנויות'), /קפה/);
  for (const t of ['קפה', 'cafe', 'יש קופון לקפה?', 'קוד הנחה לקפה']) assert.match(await ask(t), /A1/, t);
  assert.match(await ask('קופון למשהו'), /לא מצאתי/);
});

test('stays silent in personal chats, groups and on bad input', async () => {
  for (const t of ['מה קורה אחי', 'בוא נשתה קפה', 'היי מה שלומך', '', 5, 'הוסף קפה | B']) assert.equal(await ask(t), '', String(t));
  assert.equal(await ask('היי', { isGroup: true }), '');
  assert.deepEqual(await (await POST(new Request('https://x/', { method: 'POST', body: 'x' }))).json(), { replies: [] });
});
