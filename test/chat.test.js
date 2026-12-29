import assert from 'node:assert/strict';
import { test } from 'node:test';
import { POST } from '../api/chat.js';

const send = (body) => POST(new Request('https://bot.test/api/chat', { method: 'POST', body }));

test('greets, and works before a database is connected', async () => {
  assert.match((await (await send('{"text":"היי"}')).json()).reply, /היי/);
  assert.match((await (await send('{"text":"חנויות"}')).json()).reply, /אין לי/);
});

test('website visitors get no admin commands', async () => {
  assert.doesNotMatch((await (await send('{"text":"עזרה"}')).json()).reply, /מנהל/);
  assert.doesNotMatch((await (await send('{"text":"הוסף קפה | A1"}')).json()).reply, /נשמר/);
});

test('rejects bad bodies', async () => {
  for (const b of ['x', 'null', '{}', JSON.stringify({ text: 'a'.repeat(301) })]) assert.equal((await send(b)).status, 400);
});
