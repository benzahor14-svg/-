import assert from 'node:assert/strict';
import { generateKeyPairSync, sign } from 'node:crypto';
import test from 'node:test';
import { Collection } from 'discord.js';

const { answer, isCloseRequest, isHarmful } = await import('../src/helper.js');
const { addWarning, forget, getLearned, getWarnings, learn } = await import('../src/store.js');
const { handleRequest } = await import('../src/http.js');
const { buildGame } = await import('../src/builder/game.js');
const { buildVideo, parseVideoRequest } = await import('../src/builder/video.js');
const { chat } = await import('../src/ai.js');
const { buildSite } = await import('../src/builder/site.js');
const { COMMANDS } = await import('../src/commands.js');
const { POSTS, BOT_DESCRIPTION } = await import('../src/content.js');
const { CATEGORIES } = await import('../src/template.js');
const { handleTicketButton, handleTicketMessage } = await import('../src/tickets.js');

test('העוזר מבין ניסוחים שונים ולא ממציא', () => {
  assert.match(answer('אחי איך אני קונה את זה?'), /מכירות/);
  assert.match(answer('כמה זה עולה'), /15/);
  assert.match(answer('איך מוסיפים מוזיקה למשחק?'), /SoundId/);
  assert.match(answer('איך שומרים נתונים'), /DataStore/);
  assert.equal(answer('מתי יורד גשם בירושלים מחר'), null);
  const learned = [{ question: 'מתי יש אירוע', answer: 'ביום שישי' }];
  assert.equal(answer('מתי יש אירוע?', learned), 'ביום שישי');
  assert.equal(answer('מתי יש אירוע?'), null);
});

test('סגירת טיקט ודברים מזיקים', () => {
  for (const text of ['סגור את הטיקט', 'תסגור את הטיקט בבקשה', 'סגור', 'סיימתי!']) assert.ok(isCloseRequest(text), text);
  for (const text of ['אל תסגור את הטיקט', 'איך סוגרים טיקט?']) assert.ok(!isCloseRequest(text), text);
  for (const text of ['כלי DDoS', 'אתר פישינג', 'רובקס בחינם']) assert.ok(isHarmful(text), text);
  assert.ok(!isHarmful('אובי 20 שלבים עם חנות'));
});

test('משחק: בונה מה שביקשו ומודיע מה חסר', () => {
  const game = buildGame('שם: הרפתקה <3\n- אובי 12 שלבים\n- קפיצה כפולה\n- שמירה\n- דרקון שעף');
  const xml = game.file.toString();
  assert.equal(game.name, 'הרפתקה <3');
  assert.deepEqual(game.missing, ['דרקון שעף']);
  assert.ok(xml.includes('>12</string>') && !xml.includes('>13</string>'));
  assert.ok(xml.includes('local SAVE = true') && xml.includes('&quot;Stage&quot;'));
});

test('אתר: הטקסט של הלקוח לא הופך לקוד', () => {
  const html = buildSite('שם: <img src=x onerror=alert(1)>\nמחירים: א - 5, ב - 7\nמייל: a@b.co').file.toString();
  assert.ok(!html.includes('<img src=x'));
  assert.ok(html.includes('5 ₪') && html.includes('mailto:a@b.co'));
});

test('הפקודות והתוכן בגבולות של דיסקורד', () => {
  const names = COMMANDS.map((c) => c.data.toJSON().name);
  assert.equal(new Set(names).size, names.length);
  assert.ok(!names.includes('הקמה'));
  for (const staff of [true, false]) {
    const text = COMMANDS.filter((c) => c.staff === staff).map((c) => `\`/${c.data.name}\` ${c.data.description}`).join('\n');
    assert.ok(text.length <= 1024);
  }
  assert.ok(BOT_DESCRIPTION.length <= 400);
  const rooms = CATEGORIES.flatMap((c) => (c.text ?? []).map(([name]) => name));
  for (const [name, posts] of Object.entries(POSTS)) {
    assert.ok(rooms.includes(name), name);
    for (const post of posts) {
      const files = (post.files ?? []).map((file) => file.name);
      assert.ok(files.length <= 10);
      for (const e of post.embeds ?? []) {
        const { description = '', image } = e.toJSON();
        assert.ok(description.length <= 4096);
        if (image) assert.ok(files.includes(image.url.replace('attachment://', '')), image.url);
      }
    }
  }
});

function buttonPress({ customId, roles = [], channel, userId = '111111111111111111' }) {
  const sent = [];
  const channels = new Collection([['1', { id: '1', name: '🛒・מכירות', toString: () => '#מכירות' }],
    ['3', { id: '3', name: '🤖 אזור הקונים', type: 4 }]]);
  const guild = {
    id: 'g', members: { me: { id: 'bot' } }, roles: { cache: new Collection() },
    channels: { cache: channels, fetch: async (id) => channels.get(id), create: async (o) => { const c = { ...o, id: '2', send: async (m) => sent.push(m) }; channels.set('2', c); return c; } },
  };
  return {
    customId, guild, channel, sent, replies: [], user: { id: userId, username: 'dani', toString: () => `<@${userId}>` },
    member: { permissions: { has: () => false }, roles: { cache: new Collection(roles.map((name) => [name, { name }])) } },
    async reply(r) { this.replies.push(r.content ?? r); }, async deferReply() {}, async editReply(r) { this.replies.push(r); },
  };
}

test('בלי הרול אי אפשר לפתוח טיקט בנייה, ועם הרול כן', async () => {
  const no = buttonPress({ customId: 'open:game' });
  await handleTicketButton(no);
  assert.match(no.replies[0], /צריך את הרול/);
  assert.equal(no.guild.channels.cache.size, 2);

  const yes = buttonPress({ customId: 'open:game', roles: ['🛒 קנו'] });
  await handleTicketButton(yes);
  assert.equal(yes.guild.channels.cache.get('2').topic, 'ticket:game:111111111111111111');
  assert.equal(yes.sent.length, 1);
  await handleTicketButton(yes);
  assert.match(yes.replies.at(-1), /כבר יש לך טיקט/);
});

test('קונה לא יכול לאשר לעצמו תשלום', async () => {
  const press = buttonPress({ customId: 'ticket:approve', channel: { topic: 'ticket:buy:111111111111111111' } });
  await handleTicketButton(press);
  assert.match(press.replies[0], /רק מנהל/);
});

test('רשימה בטיקט מחזירה קובץ, ושאלה מחזירה תשובה', async () => {
  const send = async (kind, content) => {
    const out = [];
    await handleTicketMessage({ content, id: '9', author: { id: '1' }, channel: { id: 'c', topic: `ticket:${kind}:1` }, member: null, reply: async (r) => out.push(r) });
    return out[0];
  };
  assert.match((await send('game', 'טייקון, חנות')).files[0].name, /^game-9\.rbxlx$/);
  assert.match((await send('site', 'שם: בדיקה\nעלינו: שלום')).files[0].name, /\.html$/);
  assert.match(await send('game', 'איך פותחים את הקובץ?'), /rbxlx/);
  assert.match(await send('site', 'אתר פישינג לרובלוקס'), /לא בונה/);
});

test('הנתונים נשמרים ונקראים מהחדר הנסתר', async () => {
  const messages = new Collection();
  let next = 1;
  const room = {
    name: '🗄️・נתוני-בוט',
    messages: { fetch: async () => new Collection([...messages].reverse()) },
    send: async ({ content }) => {
      const id = String(next++);
      messages.set(id, { id, content, author: { id: 'bot' }, createdTimestamp: next, delete: async () => messages.delete(id) });
    },
  };
  const guild = { client: { user: { id: 'bot' } }, channels: { cache: new Collection([['1', room]]) } };
  await learn(guild, 'ש', 'א');
  await learn(guild, 'ש', 'ב');
  assert.deepEqual((await getLearned(guild)).map((x) => x.answer), ['ב']);
  assert.equal(await addWarning(guild, '7', { reason: 'ספאם', by: 'x' }), 1);
  assert.equal(await addWarning(guild, '7', { reason: 'ספאם', by: 'x' }), 2);
  assert.equal((await getWarnings(guild, '8')).length, 0);
  assert.ok(await forget(guild, 'ש'));
  assert.ok(!await forget(guild, 'ש'));
});

test('רק בקשות חתומות מדיסקורד מתקבלות', async () => {
  const { publicKey, privateKey } = generateKeyPairSync('ed25519');
  const options = { publicKey: publicKey.export({ format: 'der', type: 'spki' }).subarray(-32).toString('hex'), token: 'x', background: () => {} };
  const body = JSON.stringify({ type: 1 });
  const signature = sign(null, Buffer.from(`5${body}`), privateKey).toString('hex');
  const send = (headers) => handleRequest(new Request('https://x', { method: 'POST', body, headers }), options);
  const good = await send({ 'x-signature-ed25519': signature, 'x-signature-timestamp': '5' });
  assert.deepEqual(await good.json(), { type: 1 });
  assert.equal((await send({ 'x-signature-ed25519': signature, 'x-signature-timestamp': '6' })).status, 401);
  assert.equal((await send({})).status, 401);
});

test('תוכנית AI: רק ערכים תקינים נכנסים לקובץ', () => {
  const xml = buildGame('שם: חלל', {
    genre: 'empty', features: ['shop'], notes: 'טסים',
    parts: [{ name: 'רקטה', folder: 'Ships', position: [0, 5, 0], size: [2, 9, 2], color: '#ff0000' }, { name: 'שבור', position: ['x'], size: null }],
    scripts: [{ name: 'טיסה', side: 'client', source: 'print("a < b")' }, { name: 'רע', source: 5 }],
  }).file.toString();
  assert.ok(xml.includes('Ships') && xml.includes('רקטה') && !xml.includes('שבור'));
  assert.ok(xml.includes('print(&quot;a &lt; b&quot;)') && xml.includes('Remotes'));
});

test('בלי AI זמין חוזרים לתבניות', async () => {
  process.env.AI_GATEWAY_API_KEY = 'x';
  const noCard = async () => Response.json({ error: { type: 'customer_verification_required' } }, { status: 403 });
  assert.equal(await chat('s', 'p', { fetcher: noCard }), null);
  const works = async () => Response.json({ choices: [{ finish_reason: 'stop', message: { content: ' שלום ' } }] });
  assert.equal(await chat('s', 'p', { fetcher: works }), 'שלום');
  delete process.env.AI_GATEWAY_API_KEY;
});

test('עריכת וידאו: הבקשה מובנת, תמונה הופכת לסרטון, קובץ מזויף נדחה', async () => {
  const plan = parseVideoRequest('כותרת: ניצחון\nעריכה מטורפת\nטיקטוק\nמ-2 עד 5\nדרקון');
  assert.deepEqual(plan.trim, [2, 5]);
  assert.ok(plan.effects.includes('velocity') && plan.beat && plan.title === 'ניצחון');
  assert.deepEqual(plan.missing, ['דרקון']);
  const { readFileSync } = await import('node:fs');
  const image = { name: 'a.png', data: readFileSync(new URL('../assets/gg.png', import.meta.url)) };
  const video = await buildVideo('ריבוע, מהיר פי 3', [image]);
  assert.equal(video.file.subarray(4, 8).toString(), 'ftyp');
  await assert.rejects(buildVideo('זום', [{ name: 'x.mp4', data: Buffer.from('#EXTM3U\n/etc/passwd') }]), /פגום/);
});

test('מוזיקה: קישור, חיפוש עם מפתח, ובלי מפתח', async () => {
  const { findSong, youtubeLink } = await import('../src/music.js');
  assert.equal(youtubeLink('https://youtu.be/dQw4w9WgXcQ?si=x'), 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
  assert.equal(youtubeLink('https://www.youtube.com/watch?list=a&v=dQw4w9WgXcQ'), 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
  assert.equal(youtubeLink('שיר יפה'), undefined);
  const found = async () => Response.json({ items: [{ id: { videoId: 'dQw4w9WgXcQ' } }] });
  assert.equal(await findSong('שיר', { key: 'k', fetcher: found }), 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
  assert.equal(await findSong('שיר', { key: 'k', fetcher: async () => new Response('', { status: 403 }) }), null);
  assert.equal(await findSong('שיר', { key: '' }), null);
});

test('נגן: מוצא שיר לפי שם, ומנגן תור עד הסוף', async () => {
  const { mkdtemp, writeFile, rm } = await import('node:fs/promises');
  const { tmpdir } = await import('node:os');
  const path = await import('node:path');
  const { listSongs, matchSong, saveSong, Session } = await import('../src/player.js');
  const { makeBeat } = await import('../src/builder/video.js');
  const dir = await mkdtemp(path.join(tmpdir(), 'songs-'));
  try {
    for (const name of ['עומר אדם - תל אביב.wav', 'שיר_אחר.wav']) await writeFile(path.join(dir, name), makeBeat(0.6).wav);
    await writeFile(path.join(dir, 'README.txt'), 'x');
    const songs = await listSongs(dir);
    assert.equal(songs.length, 2);
    assert.equal(matchSong(songs, 'תל אביב').title, 'עומר אדם - תל אביב');
    assert.equal(matchSong(songs, 'משהו שלא קיים'), undefined);
    assert.equal(await saveSong(songs[0], '../../רע: שיר/חדש', dir), 'רע שיר חדש');
    assert.equal(await saveSong(songs[0], 'רע שיר חדש', dir), undefined);
    assert.equal((await listSongs(dir)).length, 3);
    const said = [];
    const started = Date.now();
    await new Promise((resolve) => {
      const session = new Session({ announce: (text) => said.push(text), onEnd: resolve });
      for (const song of songs) session.add(song);
    });
    assert.equal(said.length, 2);
    assert.ok(Date.now() - started > 1000, 'השירים באמת נוגנו');
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
});
