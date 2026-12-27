import assert from 'node:assert/strict';
import { generateKeyPairSync, sign } from 'node:crypto';
import { beforeEach, test } from 'node:test';

process.env.BOT_SECRET = 'x'.repeat(40);
process.env.VERCEL_PROJECT_PRODUCTION_URL = 'site.test';
const { handle } = await import('../lib/handlers.js');
const { open, seal } = await import('../lib/seal.js');
const { SKILLS, registration } = await import('../lib/skills.js');
const interactions = await import('../api/i/[sealed].js');
const bot = await import('../api/bot.js');

const TOKEN = `${'A'.repeat(26)}.abcdef.${'b'.repeat(38)}`;
const { publicKey, privateKey } = generateKeyPairSync('ed25519');
const HEX = publicKey.export({ format: 'der', type: 'spki' }).subarray(12).toString('hex');
let calls, routes;
beforeEach(() => {
  calls = []; routes = {};
  globalThis.fetch = async (url, init) => {
    const path = String(url).replace('https://discord.com/api/v10', '').split('?')[0];
    const body = init.body && JSON.parse(init.body);
    calls.push({ method: init.method, path, body, headers: init.headers });
    const hit = routes[`${init.method} ${path}`];
    const out = typeof hit === 'function' ? hit(body) : hit;
    if (out?.status) return Response.json(out.body, { status: out.status });
    return out === undefined ? new Response(null, { status: 204 }) : Response.json(out);
  };
});

const member = (permissions = 8n, roles = ['mod']) => ({ user: { id: '100000000000000001', username: 'dana' }, roles, permissions: String(permissions) });
const command = (name, options = {}, extra = {}) => ({ type: 2, application_id: 'app', token: 'itk', guild_id: 'g', channel_id: 'c', member: member(), data: { name, options: Object.entries(options).map(([name, value]) => ({ name, value })), ...extra } });
async function run(i) {
  const jobs = [];
  const reply = handle(i, TOKEN, (p) => jobs.push(p));
  await Promise.all(jobs);
  return { reply, final: calls.find((c) => c.path.endsWith('@original'))?.body.content };
}

test('sealed address opens only when untouched and fits Discord limit', () => {
  const s = seal({ publicKey: HEX, token: TOKEN });
  assert.equal(open(s).token, TOKEN);
  assert.equal(open(s.slice(0, -3) + 'AAA'), null);
  assert.equal(open('x'), null);
  assert.ok(`https://some-long-project-name.vercel.app/api/i/${s}`.length < 512);
});

test('interactions endpoint accepts signed pings and rejects forged ones', async () => {
  const url = `https://site.test/api/i/${seal({ publicKey: HEX, token: TOKEN })}`;
  const body = '{"type":1}';
  const signature = sign(null, Buffer.from('123' + body), privateKey).toString('hex');
  const send = (sig, u = url) => interactions.POST(new Request(u, { method: 'POST', body, headers: { 'x-signature-ed25519': sig, 'x-signature-timestamp': '123' } }));
  const ok = await send(signature);
  assert.deepEqual([ok.status, await ok.json()], [200, { type: 1 }]);
  assert.equal((await send('0'.repeat(128))).status, 401);
  assert.equal((await send(signature, 'https://site.test/api/i/junk')).status, 404);
});

test('registered commands respect Discord schema limits', () => {
  const list = registration(SKILLS.map((s) => s.id));
  assert.equal(new Set(list.map((c) => c.name)).size, list.length);
  for (const c of list) {
    assert.match(c.name, /^[a-z0-9_-]{1,32}$/);
    for (const x of [c, ...c.options]) assert.ok(x.description.length >= 1 && x.description.length <= 100);
    const required = c.options.map((x) => x.required);
    assert.deepEqual(required, [...required].sort((a, b) => b - a));
  }
});

test('every command produces a reply', async () => {
  routes['GET /guilds/g'] = { id: '100000000000000009', name: 'G', owner_id: 'z', roles: [{ id: 'mod', position: 5 }, { id: 'r', position: 2 }], approximate_member_count: 3, approximate_presence_count: 1 };
  routes['GET /channels/c/messages'] = [];
  const values = { amount: 5, minutes: 10, user: '100000000000000002', user_id: '100000000000000002', role: 'r', sides: 6, hours: 1, answers: 'a,b', options: 'a,b' };
  const resolved = { users: { '100000000000000002': { id: '100000000000000002', username: 'noam' } }, members: { '100000000000000002': { roles: ['r'] } }, roles: { r: { id: 'r', name: 'R' } } };
  for (const c of SKILLS.flatMap((s) => s.commands)) {
    calls = [];
    const { reply, final } = await run(command(c.name, Object.fromEntries(c.options.map((o) => [o.name, values[o.name] ?? 'text'])), { resolved }));
    assert.ok([4, 5].includes(reply.type), c.name);
    if (reply.type === 5) assert.ok(final && !final.includes('נכשלה'), `${c.name}: ${final}`);
  }
});

test('members without permission are refused before any Discord call', async () => {
  const i = command('ban', { user: '100000000000000002' });
  i.member = member(0n);
  const { reply } = await run(i);
  assert.match(reply.data.content, /אין לך הרשאה/);
  assert.equal(calls.length, 0);
});

test('a moderator cannot act on someone of equal or higher rank', async () => {
  routes['GET /guilds/g'] = { owner_id: 'z', roles: [{ id: 'mod', position: 5 }] };
  const { final } = await run(command('kick', { user: '100000000000000002' }, { resolved: { members: { '100000000000000002': { roles: ['mod'] } } } }));
  assert.match(final, /זהה לשלך או גבוה/);
  assert.ok(!calls.some((c) => c.method === 'DELETE'));
});

test('missing bot permission is explained', async () => {
  routes['GET /channels/c/messages'] = { status: 403, body: { code: 50001, message: 'Missing Access' } };
  assert.match((await run(command('clear', { amount: 3 }))).final, /אין לי הרשאה/);
});

const api = async (body) => { const r = await bot.POST(new Request('https://site.test/api/bot', { method: 'POST', body: JSON.stringify(body) })); return { status: r.status, ...(await r.json()) }; };
function fakeApp(state) {
  const app = () => ({ id: 'app', name: 'Bot', verify_key: HEX, interactions_endpoint_url: state.url || null });
  routes['GET /applications/@me'] = app;
  routes['PATCH /applications/@me'] = (b) => { state.url = b.interactions_endpoint_url; return app(); };
  routes['GET /applications/app/commands'] = () => state.commands;
  routes['PUT /applications/app/commands'] = (b) => (state.commands = b);
}

test('start then stop leaves the bot as it was', async () => {
  const state = { url: '', commands: [] };
  fakeApp(state);
  const started = await api({ action: 'start', token: TOKEN, skills: ['fun'] });
  assert.equal(started.bot.running, true);
  assert.deepEqual(started.bot.skills, ['fun']);
  assert.ok(!JSON.stringify(started).includes(TOKEN));
  assert.ok(!state.url.includes(TOKEN));
  const stopped = await api({ action: 'stop', token: TOKEN });
  assert.equal(stopped.bot.running, false);
  assert.deepEqual(state, { url: null, commands: [] });
});

test('existing commands are not replaced without consent', async () => {
  const state = { url: '', commands: [{ name: 'mine' }] };
  fakeApp(state);
  assert.equal((await api({ action: 'start', token: TOKEN, skills: ['fun'] })).status, 409);
  assert.deepEqual(state.commands, [{ name: 'mine' }]);
  assert.equal((await api({ action: 'start', token: TOKEN, skills: ['fun'], replace: true })).status, 200);
});

test('bad tokens get a clear answer', async () => {
  assert.equal((await api({ action: 'check', token: 'hello' })).status, 400);
  routes['GET /applications/@me'] = { status: 401, body: { message: '401: Unauthorized' } };
  assert.equal((await api({ action: 'check', token: TOKEN })).status, 401);
});

test('a saved device key manages the bot but is not an interactions address', async () => {
  const state = { url: '', commands: [] };
  fakeApp(state);
  const { key } = await api({ action: 'check', token: TOKEN, remember: true });
  assert.ok(key && !key.includes(TOKEN));
  assert.equal(open(key), null);
  assert.equal((await api({ action: 'start', key, skills: ['fun'] })).bot.running, true);
  assert.equal((await api({ action: 'check', key: state.url.split('/').pop() })).status, 401);
  assert.equal((await api({ action: 'check', token: TOKEN })).key, undefined);
});

test('states and notifications need a device key', async () => {
  fakeApp({ url: '', commands: [] });
  const { key } = await api({ action: 'check', token: TOKEN, remember: true });
  assert.deepEqual(await api({ action: 'states', keys: ['junk', 5] }), { status: 200, states: {} });
  const subscription = { endpoint: 'https://fcm.googleapis.com/fcm/send/x', keys: { p256dh: 'A'.repeat(87), auth: 'b'.repeat(22) } };
  assert.equal((await api({ action: 'notify', keys: ['junk'], subscription, on: true })).status, 400);
  for (const endpoint of ['http://169.254.169.254/', 'https://evil.test/', 'https://fcm.googleapis.com.evil.test/', 'https://evil.test/.push.apple.com/'])
    assert.equal((await api({ action: 'notify', keys: [key], subscription: { ...subscription, endpoint }, on: true })).status, 400, endpoint);
});

test('stopping every bot needs an unexpired ticket from the owner', async () => {
  const ticket = (until, purpose = 'owner') => seal({ publicKey: HEX, token: String(until) }, purpose);
  for (const t of [undefined, 'junk', ticket(Date.now() - 1), ticket(Date.now() + 60_000, 'device')])
    assert.equal((await api({ action: 'stop-all', ticket: t })).status, 401);
  assert.equal(calls.length, 0);
});
