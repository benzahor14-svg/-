import test from 'node:test';
import assert from 'node:assert/strict';
import os from 'node:os';
import { Collection, PermissionFlagsBits as P } from 'discord.js';
process.env.DATA_FILE = `${os.tmpdir()}/eilat-test-${process.pid}.json`;
const { CATEGORIES, ROLES, STAFF } = await import('../src/config.js');
const { buildServer } = await import('../src/build.js');
const { data } = await import('../src/store.js');
const f = await import('../src/features.js');

let n = 100;
function fakeGuild() {
  const guild = { id: 'G' + ++n, ownerId: 'own', name: 'שרת', memberCount: 3, premiumSubscriptionCount: 0 };
  const channel = (o) => ({
    id: String(++n), sent: [], type: o.type, ...o, guild,
    async edit(x) { Object.assign(this, x); return this; },
    async send(b) { const m = { id: String(++n), body: b, edits: 0, async edit(x) { this.body = x; this.edits++; return this; }, async delete() {} }; this.sent.push(m); return m; },
    async delete() { guild.channels.cache.delete(this.id); },
    async setName(x) { this.name = x; },
    messages: { async fetch(q) { const c = guild.channels.cache.get(this.of); if (typeof q === 'string') return c.sent.find((m) => m.id === q); return new Collection(c.sent.map((m) => [m.id, { author: { tag: 'a' }, content: 'שלום', attachments: new Collection(), createdAt: new Date() }])); } },
  });
  guild.channels = { cache: new Collection(), async fetch() {}, async create(o) { const c = channel(o); c.messages.of = c.id; this.cache.set(c.id, c); return c; } };
  guild.roles = {
    cache: new Collection(), async fetch() {}, async setPositions(x) { this.positions = x; },
    async create(o) { const r = { id: String(++n), editable: true, managed: false, members: new Collection(), ...o, comparePositionTo: () => (guild.sorted ? 1 : -1), async edit(x) { Object.assign(this, x); return this; } }; this.cache.set(r.id, r); return r; },
  };
  const members = new Map();
  guild.member = (id, { keys = [], perms = 0n, position = 1 } = {}) => {
    const roles = new Set(keys.map((k) => data(guild.id).roles[k]));
    const m = {
      id, guild, displayName: id, dms: [], roles: { cache: roles, highest: { position, comparePositionTo(o) { return position - o.position; } }, async add(r) { [r].flat().forEach((x) => roles.add(x)); } },
      permissions: { has: (p) => !!(perms & (p | P.Administrator)) }, async setNickname(x) { this.nick = x; }, async send(x) { this.dms.push(x); },
      moderatable: true, manageable: true, async timeout(ms) { this.muted = ms; }, async kick() { this.kicked = true; }, toString: () => `<@${id}>`,
    };
    members.set(id, m);
    return m;
  };
  guild.members = { me: guild.member('bot', { position: 50 }), async fetch(id) { if (!members.has(id)) throw new Error('none'); return members.get(id); } };
  const owner = guild.member('own', { perms: P.Administrator, position: 40 });
  guild.fetchOwner = async () => owner;
  return guild;
}
const press = (guild, member, customId, message, channelId) => {
  const i = {
    guild, guildId: guild.id, member, customId, message, channelId, channel: guild.channels.cache.get(channelId), user: { id: member.id, tag: member.id, toString: () => `<@${member.id}>` }, client: { user: { id: 'bot' } }, out: [],
    inCachedGuild: () => true, isChatInputCommand: () => false, isButton: () => true, isModalSubmit: () => false,
  };
  for (const k of ['reply', 'update', 'editReply', 'followUp', 'deferReply', 'deferUpdate', 'showModal']) i[k] = async (b) => { i.out.push([k, b]); };
  return i;
};
const say = (guild, member, channelId, content, users = 0) => ({
  guild, member, channel: guild.channels.cache.get(channelId), content, mentions: { users: new Map(Array.from({ length: users }, (_, k) => [k, 1])), roles: new Map() },
  author: { id: member.id, tag: member.id, bot: false, createdTimestamp: 0, toString: () => `<@${member.id}>` }, async delete() { this.deleted = true; },
});

// מחשב כמו דיסקורד: everyone, אחר כך הרולים (deny ואז allow)
function can(guild, key, keys, perm) {
  const d = data(guild.id);
  const list = guild.channels.cache.get(d.channels[key]).permissionOverwrites;
  const mine = keys.map((k) => list.find((o) => o.id === d.roles[k])).filter(Boolean);
  const everyone = list.find((o) => o.id === guild.id);
  let ok = perm !== P.ManageMessages;
  if (everyone.deny.includes(perm)) ok = false;
  if (everyone.allow.includes(perm)) ok = true;
  if (mine.some((o) => o.deny.includes(perm))) ok = false;
  if (mine.some((o) => o.allow.includes(perm))) ok = true;
  return ok;
}

test('setup: בונה הכול, והרצה שנייה לא מכפילה', async () => {
  const g = fakeGuild();
  const total = ROLES.length + CATEGORIES.length + CATEGORIES.flatMap((c) => c.channels).length;
  const first = await buildServer(g);
  assert.deepEqual(first, { created: total, updated: 0, problems: [] });
  const second = await buildServer(g);
  assert.equal(second.created, 0);
  assert.equal(g.channels.cache.size + g.roles.cache.size, total);
  const welcome = g.channels.cache.get(data(g.id).channels.welcome);
  assert.equal(welcome.sent.length, 1);
  assert.equal(welcome.sent[0].edits, 1);
  assert.equal(new Set(CATEGORIES.flatMap((c) => c.channels).map((c) => c.key)).size, CATEGORIES.flatMap((c) => c.channels).length);
  assert.equal(g.roles.positions[0].role, data(g.id).roles.owner);
});

test('setup: ממשיך גם אם דיסקורד לא נותן לסדר רולים', async () => {
  const g = fakeGuild();
  g.roles.setPositions = async () => { throw new Error('Missing Permissions'); };
  const r = await buildServer(g);
  assert.equal(r.problems.length, 1);
  assert.ok(data(g.id).channels.viproom);
  const sorted = fakeGuild();
  sorted.sorted = true;
  await buildServer(sorted);
  assert.equal(sorted.roles.positions, undefined);
});

test('גישות', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const see = (k, r) => can(g, k, r, P.ViewChannel);
  const write = (k, r) => see(k, r) && can(g, k, r, P.SendMessages);
  assert.ok(see('welcome', []) && !write('welcome', []) && write('verify', []));
  for (const k of ['general', 'police', 'staffchat', 'vip', 'ticket', 'logs']) assert.ok(!see(k, []), k);
  assert.ok(write('general', ['member']) && !write('announcements', ['member']) && see('announcements', ['member']));
  assert.ok(!see('leaks', []) && see('leaks', ['member']) && !write('leaks', ['member']) && write('leaks', ['moderator']));
  for (const [k, r] of [['police', 'police'], ['ems', 'ems'], ['vip', 'vip'], ['viproom', 'vip'], ['creators', 'creator']]) {
    assert.ok(write(k, ['member', r]), k);
    assert.ok(!see(k, ['member']), k);
  }
  for (const k of ['staffchat', 'logs', 'requests']) assert.ok(!see(k, ['member', 'support', 'police', 'vip']) && write(k, ['moderator']), k);
  assert.ok(!can(g, 'statMembers', ['moderator'], P.Connect) && can(g, 'voice', ['member'], P.Connect));
  assert.deepEqual(ROLES.filter((r) => r.perms.includes(P.Administrator)).map((r) => r.key), ['owner']);
});

test('אימות: שם אמיתי מאושר לבד, שם לא קיים או רובלוקס למטה לא', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const d = data(g.id);
  const dan = g.member('dan');
  const verify = (name, lookup, who = dan) => f.verifyMessage(say(g, who, d.channels.verify, name), lookup);
  const real = async () => ({ id: 1, name: 'Dan_RBX' });
  const requests = g.channels.cache.get(d.channels.requests);
  const bad = say(g, dan, d.channels.verify, 'שלום לכולם');
  await f.verifyMessage(bad, async () => assert.fail());
  assert.ok(bad.deleted);
  await verify('nobody_x', async () => null);
  await verify('dan_rbx', async () => undefined);
  assert.ok(!dan.roles.cache.has(d.roles.member));
  assert.equal(requests.sent.length, 0);
  await Promise.all([verify('dan_rbx', real), verify('dan_rbx', real)]);
  assert.ok(dan.roles.cache.has(d.roles.member));
  assert.equal(dan.nick, 'Dan_RBX');
  assert.equal(requests.sent.length, 1);
  // הבוט בלי הרשאה: הצוות מקבל הודעה
  const eve = g.member('eve');
  eve.roles.add = async () => { throw new Error('Missing Permissions'); };
  await verify('eve_rbx', real, eve);
  assert.equal(g.channels.cache.get(d.channels.logs).sent.length, 1);
  assert.equal(requests.sent.length, 1);
});

test('אימות: מי שכתב כשהבוט היה כבוי מאושר בהפעלה', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const d = data(g.id);
  const dan = g.member('dan');
  const bot = say(g, g.members.me, d.channels.verify, 'הסבר');
  bot.author.bot = true;
  g.channels.cache.get(d.channels.verify).messages.fetch = async () => new Map([[1, say(g, dan, d.channels.verify, 'dan_rbx')], [2, bot]]);
  await f.verifyWaiting(g, async () => ({ id: 1, name: 'Dan_RBX' }));
  assert.ok(dan.roles.cache.has(d.roles.member) && !bot.deleted);
});

test('טיקט: אחד לאדם, רק הוא והצוות סוגרים, השיחה נשמרת', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const d = data(g.id);
  const dan = g.member('dan');
  await f.onInteraction(press(g, dan, 'ticket:open'));
  await f.onInteraction(press(g, dan, 'ticket:open'));
  const ids = Object.keys(d.tickets);
  assert.equal(ids.length, 1);
  await f.onInteraction(press(g, g.member('x'), 'ticket:sure', null, ids[0]));
  assert.ok(g.channels.cache.has(ids[0]));
  await f.onInteraction(press(g, dan, 'ticket:close', null, ids[0]));
  assert.ok(g.channels.cache.has(ids[0]));
  await f.onInteraction(press(g, dan, 'ticket:sure', null, ids[0]));
  assert.ok(!g.channels.cache.has(ids[0]));
  assert.equal(g.channels.cache.get(d.channels.logs).sent.at(-1).body.files.length, 1);
});

test('הגרלה', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const d = data(g.id);
  const c = g.channels.cache.get(d.channels.general);
  const m = await c.send({});
  d.giveaways[m.id] = { prize: 'רכב', winners: 1, ends: Date.now() + 1e6, channel: c.id, users: [] };
  const dan = g.member('dan');
  await f.onInteraction(press(g, dan, 'giveaway:join', m));
  await f.onInteraction(press(g, dan, 'giveaway:join', m));
  assert.deepEqual(d.giveaways[m.id].users, ['dan']);
  d.giveaways[m.id].ends = 0;
  await f.endGiveaways(g);
  await f.endGiveaways(g);
  assert.equal(c.sent.length, 2);
  assert.match(c.sent[1].body.content, /<@dan>/);
  assert.equal(new Set(f.draw(['a', 'b', 'c'], 5)).size, 3);
});

test('אבטחה וניהול', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const at = data(g.id).channels.general;
  const link = say(g, g.member('a'), at, 'בואו https://discord.gg/abc');
  await f.onMessage(link);
  assert.ok(link.deleted);
  const spammer = g.member('b');
  for (let i = 0; i < 6; i++) await f.onMessage(say(g, spammer, at, 'היי'));
  assert.equal(spammer.muted, undefined);
  await f.onMessage(say(g, spammer, at, 'היי'));
  assert.ok(spammer.muted > 0);
  const mod = g.member('m', { perms: P.ManageMessages, position: 5 });
  const ok = say(g, mod, at, 'https://discord.gg/abc');
  await f.onMessage(ok);
  assert.ok(!ok.deleted);
  assert.ok(f.mayPunish(mod, g.member('boss', { position: 9 }), g));
  assert.ok(f.mayPunish(mod, await g.fetchOwner(), g));
  assert.equal(f.mayPunish(mod, spammer, g), null);
});

test('הפקודות תקינות ולכל אחת יש קוד', async () => {
  const g = fakeGuild();
  await buildServer(g);
  for (const c of f.COMMANDS) {
    assert.match(c.name, /^[a-z]+$/);
    assert.ok(c.description.length <= 100);
    let replied = 0;
    const i = { ...press(g, g.member('z'), ''), commandName: c.name, isChatInputCommand: () => true, memberPermissions: { has: () => false }, options: { getUser: () => ({ id: 'z' }), getString: () => 'x', getInteger: () => 1 }, reply: async () => { replied++; } };
    i.member.voice = {}; g.members.me.voice = {};
    await f.onInteraction(i);
    assert.equal(replied, 1, c.name);
  }
});

test('קוד מתנה: אישי, קבוע, לחשבון אחד', async () => {
  const { giftCode } = await import('../src/gift.js');
  assert.equal(giftCode('test-key', 8575753551), 'EILAT-GUPBK-QX7AL'); // אותו ערך נבדק גם במשחק
  const g = fakeGuild();
  await buildServer(g);
  assert.equal(can(g, 'gift', [], P.ViewChannel), false);
  assert.equal(can(g, 'gift', ['member'], P.ViewChannel), true);
  assert.equal(can(g, 'gift', ['member'], P.SendMessages), false);
  const dan = g.member('dan', { keys: ['member'] });
  const go = async (member, action, name, lookup) => {
    const i = press(g, member, 'gift:' + action);
    i.fields = { getTextInputValue: () => name };
    await f.gift(i, action, lookup);
    return i.out;
  };
  delete process.env.CODE_KEY;
  assert.match((await go(dan, 'get'))[0][1].content, /עוד לא הופעלו/);
  process.env.CODE_KEY = 'test-key';
  assert.equal((await go(dan, 'get'))[0][0], 'showModal');
  assert.match((await go(dan, 'name', 'nobody', async () => null))[1][1], /לא מצאתי/);
  assert.match((await go(dan, 'name', 'Dan_1', async () => undefined))[1][1], /לא עונה/);
  const first = (await go(dan, 'name', 'Dan_1', async () => ({ id: 77, name: 'Dan_1' })))[1][1].content;
  assert.ok(first.includes(giftCode('test-key', 77)));
  const again = (await go(dan, 'name', 'Other', async () => ({ id: 78, name: 'Other' })))[1][1].content;
  assert.equal(again, first); // לא מקבלים קוד לחשבון שני
  // מי שאומת לא צריך להקליד שם
  const noa = g.member('noa');
  await f.verifyMessage(say(g, noa, data(g.id).channels.verify, 'Noa_1'), async () => ({ id: 99, name: 'Noa_1' }));
  const hers = (await go(noa, 'get'))[1][1].content;
  assert.ok(hers.includes(giftCode('test-key', 99)) && hers !== first);
});

test('פרופיל: כמה שחקנים במשחק', async () => {
  const { watchGame } = await import('../src/game.js');
  const { GAME } = await import('../src/config.js');
  GAME.place = 1;
  const seen = [];
  let answer = 7;
  const get = async () => (answer === null ? { ok: false, status: 500 } : { ok: true, json: async () => ({ universeId: 5, data: [{ playing: answer }] }) });
  const tick = watchGame({ setPresence: (p) => seen.push(p.activities[0].state) }, get);
  await tick(); await tick();
  assert.equal(seen.length, 1);
  assert.match(seen[0], /7 שחקנים/);
  answer = 1; await tick();
  assert.match(seen[1], /שחקן אחד/);
  answer = null;
  for (let i = 0; i < 4; i++) await tick();
  assert.equal(seen.length, 2);
  await tick();
  assert.doesNotMatch(seen[2], /\d/);
});

test('חדר סטטוס: מספרים, שיפור ואיוונט, ונשמר אחרי הפעלה מחדש', async () => {
  const g = fakeGuild();
  await buildServer(g);
  const { game } = await import('../src/game.js');
  const { parseStatus, updateStatus } = await import('../src/status.js');
  assert.deepEqual(parseStatus('שיפור: מדים חדשים'), { work: 'מדים חדשים' });
  assert.deepEqual(parseStatus('איוונט מירוץ ב-20:00'), { event: 'מירוץ ב-20:00' });
  assert.deepEqual(parseStatus('סיום'), { work: null, event: null });
  assert.deepEqual(parseStatus('סיום איוונט'), { event: null });
  assert.equal(parseStatus('מה קורה'), null);
  assert.equal(parseStatus('שיפור'), null);
  Object.assign(game, { playing: 7, updated: '2026-12-26T16:46:43Z' });
  const c = g.channels.cache.get(data(g.id).channels.status);
  c.messages.fetch = async () => new Collection(c.sent.map((m) => [m.id, Object.assign(m, { author: { id: 'bot' }, embeds: m.body.embeds.map((e) => e.data) })]));
  const text = () => JSON.stringify(c.sent.at(-1).body.embeds[0].data.fields);
  await updateStatus(g);
  assert.ok(text().includes('**7**') && text().includes('כרגיל'));
  const boss = g.member('boss', { perms: P.ManageMessages });
  const write = async (who, t) => { const m = say(g, who, c.id, t); await f.onMessage(m); return m; };
  assert.ok((await write(boss, 'איוונט: מירוץ')).deleted);
  assert.ok(text().includes('מירוץ') && !text().includes('כרגיל'));
  await write(g.member('dan2'), 'איוונט: מזויף');
  assert.ok(!text().includes('מזויף'));
  // "הפעלה מחדש": עותק חדש של הקוד קורא את האיוונט מתוך ההודעה
  const again = await import('../src/status.js?again');
  await again.updateStatus(g);
  assert.ok(text().includes('מירוץ'));
  assert.equal(c.sent.length, 1);
  await write(boss, 'סיום');
  assert.ok(text().includes('כרגיל'));
  // מחקו את ההודעה: נשלחת חדשה
  c.sent[0].edit = async () => { throw Object.assign(new Error('Unknown Message'), { code: 10008 }); };
  await updateStatus(g);
  assert.equal(c.sent.length, 2);
});
