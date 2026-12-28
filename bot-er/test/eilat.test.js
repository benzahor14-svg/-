import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';

process.env.CODE_KEY = 'test-key';
const G = '1586080977770258455', APP = '1586097423913324778';
const roles = Object.fromEntries(['owner', 'coowner', 'management', 'headadmin', 'admin', 'moderator', 'support'].map((r) => [r, `r-${r}`]));
process.env.EILAT_DATA = JSON.stringify({ [G]: { channels: { support: 'cat', logs: 'logs' }, roles, ticketCount: 3 } });
const { handle } = await import('../lib/handlers.js');
const { giftCode, store } = await import('../lib/eilat.js');
const real = await import('../../eilat-discord/src/gift.js');

let calls, saved, channels;
beforeEach(() => {
  calls = []; saved = {}; channels = [];
  store.read = async (u) => saved[u] ?? null;
  store.claim = async (u, account) => (saved[u] ? { account: saved[u], first: false } : { account: (saved[u] = account), first: true });
  globalThis.fetch = async (url, init) => {
    const path = String(url).replace('https://discord.com/api/v10', '');
    const body = init.body instanceof FormData ? init.body : init.body && JSON.parse(init.body);
    calls.push({ method: init.method, path, body });
    if (path.includes('users.roblox.com')) return Response.json({ data: body.usernames[0] === 'Nobody' ? [] : [{ id: 77, name: body.usernames[0] }] });
    if (init.method === 'GET' && path === `/guilds/${G}/channels`) return Response.json(channels);
    if (init.method === 'POST' && path === `/guilds/${G}/channels`) return Response.json({ id: 'new' });
    if (init.method === 'GET' && path === '/channels/c') return Response.json(channels[0]);
    if (init.method === 'GET' && path.startsWith('/channels/c/messages')) return Response.json([{ id: '1', timestamp: '2026-12-26T10:00:00', author: { username: 'dana' }, content: 'שלום', attachments: [] }]);
    return Response.json({});
  };
});
const press = (custom_id, extra = {}) => ({ type: 3, application_id: APP, guild_id: G, channel_id: 'c', token: 't', member: { user: { id: 'u1', username: 'dana' }, roles: [], permissions: '0' }, data: { custom_id }, ...extra });
const typed = (value) => press('gift:name', { type: 5, data: { custom_id: 'gift:name', components: [{ components: [{ value }] }] } });
async function run(i) {
  const jobs = [];
  const reply = await handle(i, 'tok', (p) => jobs.push(p));
  await Promise.all(jobs);
  return { reply, final: calls.find((c) => c.path.endsWith('@original'))?.body.content };
}
const ticket = (user, name = 'ticket-4') => ({ id: 'c', name, parent_id: 'cat', permission_overwrites: [{ id: G, type: 0 }, { id: user, type: 1 }, { id: APP, type: 1 }] });

test('codes match the bot and the game', () => assert.equal(giftCode('k', 5), real.giftCode('k', 5)));

test('gift: asks a name, gives a code, and always the same one', async () => {
  assert.equal((await run(press('gift:get'))).reply.type, 9);
  const code = giftCode('test-key', 77);
  assert.ok((await run(typed('Dana_1'))).final.includes(code));
  assert.ok(calls.some((c) => c.path === '/channels/logs/messages'));
  const again = await run(press('gift:get'));
  assert.ok(again.reply.data.content.includes(code));
  assert.equal(again.reply.data.flags, 64);
});
test('gift: unknown Roblox name gives no code', async () => {
  const { final } = await run(typed('Nobody'));
  assert.ok(!final.includes('EILAT-'));
  assert.deepEqual(saved, {});
});
test('gift: refused for any other bot or server', async () => {
  for (const other of [{ application_id: 'x' }, { guild_id: 'x' }]) {
    assert.match((await run({ ...typed('Dana_1'), ...other })).reply.data.content, /לא נתמכת/);
  }
  assert.equal(calls.length, 0);
});
test('ticket: opens a private room once', async () => {
  assert.match((await run(press('ticket:open'))).final, /new/);
  const made = calls.find((c) => c.method === 'POST' && c.path.endsWith('/channels')).body;
  assert.equal(made.name, 'ticket-4');
  assert.deepEqual(made.permission_overwrites[0], { id: G, type: 0, deny: '1024' });
  calls = []; channels = [ticket('u1')];
  assert.match((await run(press('ticket:open'))).final, /כבר יש/);
  assert.ok(!calls.some((c) => c.method === 'POST'));
});
test('ticket: asks first, then saves the talk and deletes', async () => {
  channels = [ticket('u1')];
  assert.equal((await run(press('ticket:close'))).reply.data.components.length, 1);
  assert.equal(calls.length, 0);
  await run(press('ticket:sure'));
  const order = calls.map((c) => `${c.method} ${c.path}`);
  assert.ok(order.indexOf('POST /channels/logs/messages') < order.indexOf('DELETE /channels/c'));
  assert.match(await calls.find((c) => c.path === '/channels/logs/messages').body.get('files[0]').text(), /dana: שלום/);
});
test('ticket: a stranger, or a room that is not a ticket, is never deleted', async () => {
  channels = [ticket('someone')];
  assert.match((await run(press('ticket:sure'))).final, /הרשאה/);
  channels = [{ ...ticket('u1'), name: 'general' }];
  await run(press('ticket:sure', { member: { user: { id: 'u1' }, roles: [], permissions: '8' } }));
  assert.ok(!calls.some((c) => c.method === 'DELETE'));
});
test('gift: the sealed key works only with the right bot token', async () => {
  const { createCipheriv } = await import('node:crypto');
  const { lockKey } = await import('../lib/eilat.js');
  const iv = Buffer.alloc(12, 7);
  const c = createCipheriv('aes-256-gcm', lockKey('tok'), iv);
  const body = Buffer.concat([c.update('sealed-key'), c.final()]);
  delete process.env.CODE_KEY;
  process.env.CODE_KEY_SEALED = Buffer.concat([iv, c.getAuthTag(), body]).toString('base64url');
  assert.ok((await run(typed('Dana_1'))).final.includes(giftCode('sealed-key', 77)));
  assert.match((await handle(press('gift:get'), 'other', () => {})).data.content, /לא הופעלו/);
});
test('gift: every Roblox account gets a different code', () => {
  assert.equal(new Set(Array.from({ length: 5000 }, (_, n) => giftCode('k', n + 1))).size, 5000);
});
