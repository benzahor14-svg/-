import { randomInt } from 'node:crypto';
import { discord, explain } from './discord.js';
import { eilat } from './eilat.js';
import { notify } from '../presence/push.js';
import { COMMANDS, PERM } from './skills.js';

const EPHEMERAL = 64;
const say = (content, extra = {}) => ({ type: 4, data: { content, allowed_mentions: { parse: [] }, ...extra } });
const whisper = (content) => say(content, { flags: EPHEMERAL });
const button = (custom_id, label, style = 1) => ({ type: 1, components: [{ type: 2, style, label, custom_id }] });
const pick = (list) => list[randomInt(list.length)];
const split = (text) => text.split(/[,،\n]/).map((s) => s.trim()).filter(Boolean);
const can = (i, perm) => {
  const have = BigInt(i.member?.permissions ?? 0);
  return Boolean(have & PERM.ADMIN) || Boolean(have & perm);
};
const created = (id) => Math.floor(Number((BigInt(id) >> 22n) + 1420070400000n) / 1000);

function avatarUrl(user) {
  if (user.avatar) return `https://cdn.discordapp.com/avatars/${user.id}/${user.avatar}.png?size=1024`;
  return `https://cdn.discordapp.com/embed/avatars/${Number((BigInt(user.id) >> 22n) % 6n)}.png`;
}

// Discord only compares the *bot's* role with the target. Without this check a
// moderator could use the bot against someone who outranks them.
async function rank(ctx) {
  const guild = await ctx.api('GET', `/guilds/${ctx.i.guild_id}`);
  const position = new Map(guild.roles.map((r) => [r.id, r.position]));
  const top = (roles = []) => Math.max(0, ...roles.map((id) => position.get(id) ?? 0));
  const me = ctx.i.member;
  const owner = me.user.id === guild.owner_id;
  return {
    outranks: (userId, roles) => userId !== guild.owner_id && (owner || top(me.roles) > top(roles)),
    above: (roleId) => owner || top(me.roles) > (position.get(roleId) ?? Infinity),
  };
}

// Discord allows 3 seconds for a reply, so anything calling its API answers
// "thinking" first and fills in the result afterwards.
function later(ctx, work) {
  ctx.waitUntil((async () => {
    let content;
    try { content = await work(); } catch (err) {
      console.error('command failed', ctx.i.data?.name ?? ctx.i.data?.custom_id, err.status, err.code, err.message);
      content = explain(err);
    }
    await discord(null, 'PATCH', `/webhooks/${ctx.i.application_id}/${ctx.i.token}/messages/@original`, { content, allowed_mentions: { parse: [] } });
  })().catch((err) => console.error('reply failed', err.status, err.message)));
  return { type: 5, data: { flags: EPHEMERAL } };
}

function punish(done, action) {
  return (ctx) => later(ctx, async () => {
    const { i, o } = ctx;
    if (o.user === i.member.user.id) return 'אי אפשר להפעיל את זה על עצמך.';
    if (o.user === i.application_id) return 'אי אפשר להפעיל את זה עליי.';
    const target = i.data.resolved?.members?.[o.user];
    if (!(await rank(ctx)).outranks(o.user, target?.roles)) return 'למשתמש הזה יש תפקיד זהה לשלך או גבוה ממנו.';
    await action(ctx, `${i.member.user.username}: ${o.reason ?? 'ללא סיבה'}`);
    return `<@${o.user}> ${done(o)}`;
  });
}

const commands = {
  ping: () => say('פעיל ועונה.'),
  coin: () => say(pick(['עץ', 'פלי'])),
  dice: ({ o }) => say(`יצא ${randomInt(o.sides ?? 6) + 1} מתוך ${o.sides ?? 6}`),
  choose: ({ o }) => {
    const list = split(o.options);
    return list.length < 2 ? whisper('צריך לפחות שתי אפשרויות, מופרדות בפסיק.') : say(`בחרתי: ${pick(list)}`);
  },
  '8ball': ({ o }) => say(`> ${o.question}\n${pick(['כן, בהחלט.', 'נראה שכן.', 'סיכוי טוב.', 'קשה לומר, נסו שוב.', 'לא הייתי בונה על זה.', 'לא.', 'ממש לא.'])}`),
  avatar: ({ i, o }) => {
    const user = i.data.resolved?.users?.[o.user] ?? i.member.user;
    return say('', { embeds: [{ title: user.global_name ?? user.username, image: { url: avatarUrl(user) } }] });
  },
  user: ({ i, o }) => {
    const user = i.data.resolved?.users?.[o.user] ?? i.member.user;
    const member = o.user ? i.data.resolved?.members?.[o.user] : i.member;
    const fields = [{ name: 'החשבון נוצר', value: `<t:${created(user.id)}:D>`, inline: true }];
    if (member?.joined_at) fields.push({ name: 'הצטרף לשרת', value: `<t:${Math.floor(Date.parse(member.joined_at) / 1000)}:D>`, inline: true });
    if (member?.roles?.length) fields.push({ name: 'תפקידים', value: member.roles.slice(0, 20).map((r) => `<@&${r}>`).join(' ') });
    return say('', { embeds: [{ title: user.global_name ?? user.username, thumbnail: { url: avatarUrl(user) }, fields }] });
  },
  server: (ctx) => later(ctx, async () => {
    const g = await ctx.api('GET', `/guilds/${ctx.i.guild_id}?with_counts=true`);
    return `**${g.name}**\n${g.approximate_member_count} חברים, ${g.approximate_presence_count} מחוברים\n${g.roles.length} תפקידים\nנוצר <t:${created(g.id)}:D>`;
  }),
  poll: ({ o }) => {
    const answers = split(o.answers);
    if (answers.length < 2 || answers.length > 10) return whisper('צריך בין 2 ל־10 תשובות, מופרדות בפסיק.');
    if (answers.some((a) => a.length > 55)) return whisper('כל תשובה יכולה להיות עד 55 תווים.');
    return { type: 4, data: { poll: { question: { text: o.question }, answers: answers.map((text) => ({ poll_media: { text } })), duration: o.hours ?? 24, allow_multiselect: false } } };
  },
  announce: (ctx) => later(ctx, async () => {
    await ctx.api('POST', `/channels/${ctx.i.channel_id}/messages`, { embeds: [{ title: ctx.o.title, description: ctx.o.text.replaceAll('\\n', '\n'), color: 0x0f6b57 }] });
    return 'ההכרזה פורסמה.';
  }),
  clear: (ctx) => later(ctx, async () => {
    const path = `/channels/${ctx.i.channel_id}/messages`;
    const found = await ctx.api('GET', `${path}?limit=${ctx.o.amount}`);
    // Discord refuses to bulk-delete messages older than two weeks.
    const cutoff = Date.now() / 1000 - 14 * 86400 + 60;
    const ids = found.map((m) => m.id).filter((id) => created(id) > cutoff);
    if (!ids.length) return 'אין הודעות למחוק. אפשר למחוק רק הודעות מהשבועיים האחרונים.';
    if (ids.length === 1) await ctx.api('DELETE', `${path}/${ids[0]}`);
    else await ctx.api('POST', `${path}/bulk-delete`, { messages: ids });
    return ids.length === 1 ? 'נמחקה הודעה אחת.' : `נמחקו ${ids.length} הודעות.`;
  }),
  timeout: punish((o) => `הושתק ל־${o.minutes} דקות.`, ({ api, i, o }, why) => api('PATCH', `/guilds/${i.guild_id}/members/${o.user}`, { communication_disabled_until: new Date(Date.now() + o.minutes * 60_000 - 1000).toISOString() }, why)),
  kick: punish(() => 'הורחק מהשרת.', ({ api, i, o }, why) => api('DELETE', `/guilds/${i.guild_id}/members/${o.user}`, undefined, why)),
  ban: punish(() => 'נחסם מהשרת.', ({ api, i, o }, why) => api('PUT', `/guilds/${i.guild_id}/bans/${o.user}`, {}, why)),
  unban: (ctx) => {
    if (!/^\d{17,20}$/.test(ctx.o.user_id)) return whisper('מזהה משתמש הוא מספר של 17 עד 20 ספרות.');
    return later(ctx, async () => {
      await ctx.api('DELETE', `/guilds/${ctx.i.guild_id}/bans/${ctx.o.user_id}`, undefined, ctx.i.member.user.username);
      return 'החסימה בוטלה.';
    });
  },
  'ticket-panel': (ctx) => later(ctx, async () => {
    await ctx.api('POST', `/channels/${ctx.i.channel_id}/messages`, { content: ctx.o.text ?? 'צריכים עזרה? לחצו כדי לפתוח פנייה פרטית לצוות.', components: [button(`ticket:${ctx.o.role}`, 'פתיחת פנייה')], allowed_mentions: { parse: [] } });
    return 'כפתור הפניות פורסם.';
  }),
  'role-panel': (ctx) => later(ctx, async () => {
    const role = ctx.i.data.resolved.roles[ctx.o.role];
    if (role.managed || role.id === ctx.i.guild_id) return 'את התפקיד הזה אי אפשר לחלק.';
    if (!(await rank(ctx)).above(role.id)) return 'אפשר לחלק רק תפקידים שנמוכים מהתפקיד שלך.';
    await ctx.api('POST', `/channels/${ctx.i.channel_id}/messages`, { content: ctx.o.text ?? `לחצו כדי לקבל או להסיר את התפקיד ${role.name}.`, components: [button(`role:${role.id}`, role.name.slice(0, 80))], allowed_mentions: { parse: [] } });
    return 'כפתור התפקיד פורסם. ודאו שהתפקיד של הבוט נמצא מעליו ברשימה.';
  }),
};

const buttons = {
  role: (ctx, roleId) => later(ctx, async () => {
    const { user, roles } = ctx.i.member;
    const has = roles.includes(roleId);
    await ctx.api(has ? 'DELETE' : 'PUT', `/guilds/${ctx.i.guild_id}/members/${user.id}/roles/${roleId}`, undefined, 'role button');
    return has ? `התפקיד <@&${roleId}> הוסר.` : `קיבלת את התפקיד <@&${roleId}>.`;
  }),
  ticket: (ctx, roleId) => later(ctx, async () => {
    const { user } = ctx.i.member;
    const name = `ticket-${user.id}`;
    const { threads } = await ctx.api('GET', `/guilds/${ctx.i.guild_id}/threads/active`);
    const open = threads.find((t) => t.parent_id === ctx.i.channel_id && t.name === name);
    if (open) return `כבר יש לך פנייה פתוחה: <#${open.id}>`;
    const thread = await ctx.api('POST', `/channels/${ctx.i.channel_id}/threads`, { name, type: 12, invitable: false, auto_archive_duration: 10080 });
    await ctx.api('POST', `/channels/${thread.id}/messages`, {
      content: `<@${user.id}> תארו כאן במה צריך עזרה. <@&${roleId}> יענו בהקדם.`,
      components: [button('close:', 'סגירת הפנייה', 4)],
      allowed_mentions: { users: [user.id], roles: [roleId] },
    });
    await notify(ctx.i.application_id, 'פנייה חדשה', `${user.global_name ?? user.username} פתח פנייה בשרת.`);
    return `הפנייה נפתחה: <#${thread.id}>`;
  }),
  close: (ctx) => {
    // The reply has to land before the thread is locked.
    ctx.waitUntil(new Promise((r) => setTimeout(r, 1500))
      .then(() => ctx.api('PATCH', `/channels/${ctx.i.channel_id}`, { archived: true, locked: true }))
      .catch((err) => console.error('close failed', err.status, err.message)));
    return say(`<@${ctx.i.member.user.id}> סגר את הפנייה.`);
  },
};

export function handle(i, token, waitUntil) {
  if (i.type === 1) return { type: 1 };
  if (!i.guild_id || !i.member) return whisper('הפקודות עובדות רק בתוך שרת.');
  const ctx = { i, token, waitUntil, api: (...args) => discord(token, ...args) };
  if (i.type === 2) {
    const spec = COMMANDS.get(i.data.name);
    if (!spec) return whisper('הפקודה הזאת כבר לא קיימת.');
    if (spec.perm && !can(i, spec.perm)) return whisper('אין לך הרשאה להשתמש בפקודה הזאת.');
    ctx.o = Object.fromEntries((i.data.options ?? []).map((x) => [x.name, x.value]));
    return commands[spec.name](ctx);
  }
  if (i.type === 3 || i.type === 5) {
    const [kind, arg] = i.data.custom_id.split(':');
    const own = eilat(ctx, kind, arg, { later, whisper });
    if (own) return own;
    if (i.type === 3 && Object.hasOwn(buttons, kind)) return buttons[kind](ctx, arg);
  }
  return whisper('הפעולה הזאת לא נתמכת.');
}
