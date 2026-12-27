// Eilat City's own buttons: personal gift codes and tickets.
// Only this exact bot in this exact server may use them. The site is open to
// any bot, and the gift key must never work for someone else's.
import { createDecipheriv, createHash, createHmac } from 'node:crypto';
import { get, put } from '@vercel/blob';
import { notify } from '../presence/push.js';

const APP = '1586097423913324778';
const GUILD = '1586080977770258455';
const STAFF = ['owner', 'coowner', 'management', 'headadmin', 'admin', 'moderator', 'support'];
const COLOR = 0x1fa2d6;
const ADMIN = 8n;
const SEE = String(1024n | 2048n | 16384n | 32768n | 65536n); // view, send, embed, attach, history

// Room and role ids, saved by the full bot when it built the server.
const ids = () => JSON.parse(process.env.EILAT_DATA)[GUILD];
const embed = (title, description) => ({ color: COLOR, title, description });
const button = (custom_id, label, style) => ({ type: 1, components: [{ type: 2, style, label, custom_id }] });

// Same calculation as eilat-discord/src/gift.js and the game's Codes.luau.
const LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export function giftCode(key, robloxId) {
  const hash = createHmac('sha256', key).update(`gift:${robloxId}`).digest();
  const out = [...hash.subarray(0, 10)].map((b) => LETTERS[b % 32]).join('');
  return `EILAT-${out.slice(0, 5)}-${out.slice(5)}`;
}

// The gift key is stored encrypted with this bot's own token, so the value
// saved on Vercel is useless without it. A new token needs a new value.
export const lockKey = (token) => createHash('sha256').update(`eilat-code-key:${token}`).digest();
function giftKey(token) {
  if (process.env.CODE_KEY) return process.env.CODE_KEY;
  if (!process.env.CODE_KEY_SEALED) return null;
  try {
    const raw = Buffer.from(process.env.CODE_KEY_SEALED, 'base64url');
    const d = createDecipheriv('aes-256-gcm', lockKey(token), raw.subarray(0, 12), { authTagLength: 16 });
    d.setAuthTag(raw.subarray(12, 28));
    return Buffer.concat([d.update(raw.subarray(28)), d.final()]).toString('utf8');
  } catch (err) {
    console.error('gift key cannot be opened', err.message);
    return null;
  }
}

// One small private file per member. The first one written wins, so nobody can
// collect codes for several Roblox accounts.
const file = (user) => `eilat/gift/${user}.json`;
export const store = {
  async read(user) {
    const found = await get(file(user), { access: 'private', useCache: false });
    return found ? new Response(found.stream).json() : null;
  },
  async claim(user, account) {
    try {
      await put(file(user), JSON.stringify(account), { access: 'private', contentType: 'application/json', allowOverwrite: false });
      return { account, first: true };
    } catch (err) {
      const taken = await store.read(user);
      if (!taken) throw err;
      return { account: taken, first: false };
    }
  },
};

async function robloxUser(name) {
  try {
    const r = await fetch('https://users.roblox.com/v1/usernames/users', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ usernames: [name], excludeBannedUsers: true }), signal: AbortSignal.timeout(8000),
    });
    if (!r.ok) return undefined;
    return (await r.json()).data[0] ?? null; // null: no such user
  } catch {
    return undefined; // Roblox did not answer
  }
}

const codeText = (key, { id, name }) => `🎁 הקוד האישי שלך, לחשבון **${name.replaceAll('_', '\\_')}**:\n\`\`\`${giftCode(key, id)}\`\`\`במשחק: "הדברים שלי" (B), מקלידים את הקוד ומקבלים ₪10,000.\nהקוד עובד רק בחשבון הזה ורק פעם אחת. זה לא החשבון שלך? פתח טיקט.`;

const log = (ctx, title, text) => ctx.api('POST', `/channels/${ids().channels.logs}/messages`, { embeds: [embed(title, text)], allowed_mentions: { parse: [] } })
  .catch((err) => console.error('eilat log', err.status, err.message));

async function gift(ctx, action, { later, whisper }) {
  const key = giftKey(ctx.token);
  if (!key) return whisper('הקודים עוד לא הופעלו. נסה מאוחר יותר.');
  const { user } = ctx.i.member;
  if (action === 'get') {
    const known = await store.read(user.id);
    if (known) return whisper(codeText(key, known));
    return { type: 9, data: { custom_id: 'gift:name', title: 'קוד מתנה', components: [{ type: 1, components: [
      { type: 4, custom_id: 'name', style: 1, label: 'שם המשתמש שלך ברובלוקס (באנגלית)', min_length: 3, max_length: 20 }] }] } };
  }
  return later(ctx, async () => {
    const name = ctx.i.data.components[0].components[0].value.trim().replace(/^@/, '');
    const found = /^[A-Za-z0-9_]{3,20}$/.test(name) ? await robloxUser(name) : null;
    if (found === null) return 'לא מצאתי ברובלוקס משתמש בשם הזה. בדוק את האיות ולחץ שוב.';
    if (!found) return 'רובלוקס לא עונה כרגע. נסה שוב בעוד דקה.';
    const { account, first } = await store.claim(user.id, { id: found.id, name: found.name });
    if (first) await log(ctx, '🎁 קוד מתנה', `<@${user.id}> (${user.username}) קיבל קוד לחשבון [${account.name}](https://www.roblox.com/users/${account.id}/profile)`);
    return codeText(key, account);
  });
}

const isTicket = (c, saved) => c.parent_id === saved.channels.support && /^ticket-\d+$/.test(c.name);
const opener = (c) => c.permission_overwrites.find((o) => o.type === 1 && o.id !== APP)?.id;

function openTicket(ctx, { later }) {
  return later(ctx, async () => {
    const saved = ids();
    const { user } = ctx.i.member;
    const open = (await ctx.api('GET', `/guilds/${GUILD}/channels`)).filter((c) => isTicket(c, saved));
    const mine = open.find((c) => opener(c) === user.id);
    if (mine) return `כבר יש לך טיקט פתוח: <#${mine.id}>`;
    const next = Math.max(saved.ticketCount ?? 0, ...open.map((c) => Number(c.name.slice(7)))) + 1;
    const channel = await ctx.api('POST', `/guilds/${GUILD}/channels`, {
      name: `ticket-${next}`, type: 0, parent_id: saved.channels.support,
      permission_overwrites: [
        { id: GUILD, type: 0, deny: '1024' },
        ...STAFF.map((k) => ({ id: saved.roles[k], type: 0, allow: SEE })),
        { id: user.id, type: 1, allow: SEE },
        { id: APP, type: 1, allow: SEE },
      ],
    });
    await ctx.api('POST', `/channels/${channel.id}/messages`, {
      content: `<@${user.id}> <@&${saved.roles.support}>`, allowed_mentions: { users: [user.id], roles: [saved.roles.support] },
      embeds: [embed('🎫 טיקט חדש', 'ספר לנו במה לעזור, והצוות יענה בהקדם.')],
      components: [button('ticket:close', 'סגירת הטיקט', 4)],
    });
    await notify(APP, 'טיקט חדש', `${user.global_name ?? user.username} פתח טיקט בשרת.`);
    return `נפתח לך טיקט: <#${channel.id}>`;
  });
}

function closeTicket(ctx, { later }) {
  return later(ctx, async () => {
    const saved = ids();
    const { member } = ctx.i;
    const channel = await ctx.api('GET', `/channels/${ctx.i.channel_id}`);
    const staff = Boolean(BigInt(member.permissions) & ADMIN) || STAFF.some((k) => member.roles.includes(saved.roles[k]));
    if (!isTicket(channel, saved) || (!staff && opener(channel) !== member.user.id)) return 'אין לך הרשאה.';
    const lines = [];
    for (let before = ''; ;) {
      const page = await ctx.api('GET', `/channels/${channel.id}/messages?limit=100${before}`);
      for (const m of page) lines.push(`[${m.timestamp.slice(0, 16)}] ${m.author.username}: ${m.content}${m.attachments.map((a) => ' ' + a.url).join('')}`);
      if (page.length < 100) break;
      before = `&before=${page.at(-1).id}`;
    }
    // The room is deleted only after its transcript is safely in the log.
    const form = new FormData();
    form.set('payload_json', JSON.stringify({ embeds: [embed('🎫 טיקט נסגר', `${channel.name}\nנפתח על ידי: <@${opener(channel)}>\nנסגר על ידי: <@${member.user.id}>`)], allowed_mentions: { parse: [] } }));
    form.set('files[0]', new Blob([lines.reverse().join('\n')], { type: 'text/plain' }), `${channel.name}.txt`);
    await ctx.api('POST', `/channels/${saved.channels.logs}/messages`, form);
    await ctx.api('DELETE', `/channels/${channel.id}`, undefined, 'ticket closed');
    return 'הטיקט נסגר.';
  });
}

// Returns undefined for anything that is not ours.
export function eilat(ctx, kind, action, tools) {
  if (ctx.i.application_id !== APP || ctx.i.guild_id !== GUILD) return undefined;
  if (kind === 'gift') return gift(ctx, action, tools);
  if (kind !== 'ticket') return undefined;
  if (action === 'open') return openTicket(ctx, tools);
  if (action === 'close') return { type: 4, data: { content: 'לסגור את הטיקט? החדר יימחק, והשיחה תישמר ביומן של הצוות.', flags: 64, components: [button('ticket:sure', 'כן, לסגור', 4)] } };
  if (action === 'sure') return closeTicket(ctx, tools);
  return undefined;
}
