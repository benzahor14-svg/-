// כל התפקידים של הבוט: אימות, ברוכים הבאים, טיקטים, הגרלות, ניהול, אבטחה, סטטיסטיקה ומוזיקה
import { randomInt } from 'node:crypto';
import {
  ActionRowBuilder, ApplicationCommandOptionType as O, AttachmentBuilder, ButtonBuilder, ButtonStyle, ChannelType,
  MessageFlags, ModalBuilder, OverwriteType, PermissionFlagsBits as P, TextInputBuilder, TextInputStyle,
} from 'discord.js';
import { BOT_NAME, SECURITY, STAFF, TEXT } from './config.js';
import { buildServer, embed } from './build.js';
import { giftCode } from './gift.js';
import { statusMessage } from './status.js';
import { data, save } from './store.js';
import * as music from './music.js';

const hidden = (content) => ({ content, flags: MessageFlags.Ephemeral, allowedMentions: { parse: [] } });
const button = (id, label, style) => new ButtonBuilder().setCustomId(id).setLabel(label).setStyle(style);
const row = (...b) => new ActionRowBuilder().addComponents(...b);
const room = (guild, key) => guild.channels.cache.get(data(guild.id).channels[key]);
const has = (member, keys) => member.permissions.has(P.Administrator) || keys.some((k) => member.roles.cache.has(data(member.guild.id).roles[k]));
export const isStaff = (member) => has(member, STAFF);
const isSupport = (member) => has(member, [...STAFF, 'support']);

export async function log(guild, title, text) {
  await room(guild, 'logs')?.send({ embeds: [embed(title, text)], allowedMentions: { parse: [] } }).catch((e) => console.error('log:', e.message));
}

///// פקודות
const user = { name: 'user', description: 'מי', type: O.User, required: true };
const reason = { name: 'reason', description: 'סיבה', type: O.String, max_length: 300 };
const cmd = (name, description, perms, options = []) => ({ name, description, options, contexts: [0], default_member_permissions: perms ? String(perms) : null });
export const COMMANDS = [
  cmd('setup', 'בונה את השרת: חדרים, רולים וגישות', P.Administrator, [
    { name: 'server_look', description: 'לשנות גם את השם והתמונה של השרת', type: O.Boolean }]),
  cmd('clear', 'מחיקת הודעות אחרונות בחדר', P.ManageMessages, [
    { name: 'amount', description: 'כמה', type: O.Integer, required: true, min_value: 1, max_value: 100 }]),
  cmd('timeout', 'השתקת חבר שרת', P.ModerateMembers, [user,
    { name: 'minutes', description: 'כמה דקות (0 = ביטול)', type: O.Integer, required: true, min_value: 0, max_value: 40320 }, reason]),
  cmd('kick', 'הוצאת חבר מהשרת', P.KickMembers, [user, reason]),
  cmd('ban', 'חסימת חבר מהשרת', P.BanMembers, [user, reason]),
  cmd('giveaway', 'פתיחת הגרלה בחדר הזה', P.ManageMessages, [
    { name: 'prize', description: 'הפרס', type: O.String, required: true, max_length: 200 },
    { name: 'minutes', description: 'כמה דקות', type: O.Integer, required: true, min_value: 1, max_value: 43200 },
    { name: 'winners', description: 'כמה זוכים', type: O.Integer, min_value: 1, max_value: 20 }]),
  cmd('giftreset', 'מאפשר לחבר לקבל קוד מתנה לחשבון רובלוקס אחר', P.Administrator, [user]),
  cmd('stats', 'נתוני השרת'),
  cmd('report', 'דיווח על שחקן לצוות', null, [user, { ...reason, required: true }]),
  cmd('play', 'ניגון קובץ שמע בחדר הקולי שלך', null, [{ name: 'file', description: 'קובץ mp3 / ogg / wav', type: O.Attachment, required: true }]),
  cmd('skip', 'השיר הבא'),
  cmd('stop', 'עצירת המוזיקה'),
];

// הבוט חזק מהצוות, לכן בודקים בעצמנו שלא פועלים נגד מישהו שווה או בכיר
export function mayPunish(by, target, guild) {
  if (target.id === by.id) return 'אי אפשר על עצמך.';
  if (target.id === guild.ownerId) return 'אי אפשר על בעל השרת.';
  if (by.id !== guild.ownerId && target.roles.highest.comparePositionTo(by.roles.highest) >= 0) return 'הרול שלו שווה או גבוה משלך.';
  return null;
}

const NEEDS = { timeout: P.ModerateMembers, kick: P.KickMembers, ban: P.BanMembers };
async function punish(i) {
  const kind = i.commandName;
  if (!i.memberPermissions.has(NEEDS[kind])) return i.reply(hidden('אין לך הרשאה.'));
  const who = i.options.getUser('user');
  const target = await i.guild.members.fetch(who.id).catch(() => null);
  const why = i.options.getString('reason') ?? 'ללא סיבה';
  if (!target && kind !== 'ban') return i.reply(hidden('הוא לא בשרת.'));
  if (target) {
    const no = mayPunish(i.member, target, i.guild);
    if (no) return i.reply(hidden(no));
    if (!target.manageable) return i.reply(hidden('הרול שלו גבוה מהרול של הבוט.'));
  }
  const audit = `${i.user.tag}: ${why}`.slice(0, 500);
  const minutes = i.options.getInteger('minutes');
  if (kind === 'timeout') await target.timeout(minutes ? minutes * 60_000 : null, audit);
  if (kind === 'kick') await target.kick(audit);
  if (kind === 'ban') await i.guild.bans.create(who.id, { reason: audit });
  const done = { timeout: minutes ? `הושתק ל-${minutes} דקות` : 'ההשתקה בוטלה', kick: 'הוצא מהשרת', ban: 'נחסם' }[kind];
  await i.reply(hidden(`${who} ${done}.`));
  await log(i.guild, '🛡️ פעולת צוות', `${who} (${who.tag}) ${done}\nעל ידי: ${i.user}\nסיבה: ${why}`);
}

const handlers = {
  async setup(i) {
    if (!i.memberPermissions.has(P.Administrator)) return i.reply(hidden('רק מנהל השרת יכול.'));
    if (!i.guild.members.me.permissions.has(P.Administrator)) return i.reply(hidden('הבוט צריך הרשאת Administrator כדי לבנות את השרת.'));
    if (building.has(i.guildId)) return i.reply(hidden('כבר בונה, רגע.'));
    building.add(i.guildId);
    try {
      await i.reply(hidden('🏗️ בונה את השרת, זה לוקח בערך דקה...'));
      const report = await buildServer(i.guild);
      if (i.options.getBoolean('server_look')) await i.guild.edit({ name: BOT_NAME, icon: new URL('../logo.png', import.meta.url).pathname });
      await updateStats(i.guild);
      await i.editReply(`✅ השרת מוכן! נוצרו ${report.created}, עודכנו ${report.updated}.${report.problems.map((p) => '\n⚠️ ' + p).join('')}`);
    } catch (e) {
      console.error(e);
      await i.editReply(`❌ נעצר באמצע: ${e.message}\nאפשר להריץ שוב, זה ימשיך מאיפה שנעצר.`);
    } finally {
      building.delete(i.guildId);
    }
  },
  async clear(i) {
    if (!i.memberPermissions.has(P.ManageMessages)) return i.reply(hidden('אין לך הרשאה.'));
    const gone = await i.channel.bulkDelete(i.options.getInteger('amount'), true);
    await i.reply(hidden(`נמחקו ${gone.size} הודעות. (הודעות מלפני יותר משבועיים לא נמחקות)`));
    await log(i.guild, '🧹 מחיקת הודעות', `${i.user} מחק ${gone.size} הודעות ב-${i.channel}`);
  },
  timeout: punish, kick: punish, ban: punish,
  async giveaway(i) {
    if (!i.memberPermissions.has(P.ManageMessages)) return i.reply(hidden('אין לך הרשאה.'));
    const g = { prize: i.options.getString('prize'), winners: i.options.getInteger('winners') ?? 1, ends: Date.now() + i.options.getInteger('minutes') * 60_000, channel: i.channelId, users: [] };
    const m = await i.channel.send(giveawayBody(g));
    data(i.guildId).giveaways[m.id] = g;
    save();
    await i.reply(hidden('🎉 ההגרלה נפתחה.'));
  },
  async giftreset(i) {
    if (!i.memberPermissions.has(P.Administrator)) return i.reply(hidden('אין לך הרשאה.'));
    const who = i.options.getUser('user');
    const saved = data(i.guildId);
    const had = saved.gifts?.[who.id];
    if (had) delete saved.gifts[who.id];
    if (saved.accounts) delete saved.accounts[who.id];
    save();
    await i.reply(hidden(had ? `בוצע. ${who} יכול לקבל קוד מחדש.` : 'הוא עוד לא לקח קוד.'));
    if (had) await log(i.guild, '🎁 איפוס קוד מתנה', `${i.user} איפס ל-${who} (היה: ${had.name})`);
  },
  async stats(i) {
    const g = i.guild;
    const verified = g.roles.cache.get(data(g.id).roles.member)?.members.size ?? 0;
    await i.reply({ embeds: [embed('📊 ' + g.name, `👥 חברים: **${g.memberCount}**\n✅ מאומתים: **${verified}**\n💬 חדרים: **${g.channels.cache.size}**\n🚀 בוסטים: **${g.premiumSubscriptionCount ?? 0}**`)] });
  },
  async report(i) {
    const to = room(i.guild, 'reports');
    if (!to) return i.reply(hidden('השרת עוד לא נבנה (/setup).'));
    await to.send({ embeds: [embed('📝 דיווח על שחקן', `על: ${i.options.getUser('user')}\nמאת: ${i.user}\nסיבה: ${i.options.getString('reason')}`)] });
    await i.reply(hidden('הדיווח נשלח לצוות. תודה.'));
  },
  async play(i) {
    const where = i.member.voice.channel;
    if (!where) return i.reply(hidden('קודם תיכנס לחדר קולי.'));
    const file = i.options.getAttachment('file');
    if (!/^(audio|video)\//.test(file.contentType ?? '')) return i.reply(hidden('זה לא קובץ שמע.'));
    await i.deferReply();
    try {
      await music.play(where, { url: file.url });
      await i.editReply({ content: `🎵 נוסף: ${file.name}`, allowedMentions: { parse: [] } });
    } catch (e) {
      console.error('music:', e);
      await i.editReply('לא הצלחתי להתחבר לחדר הקולי.');
    }
  },
  async skip(i) {
    if (!sameRoom(i)) return i.reply(hidden('צריך להיות באותו חדר קולי עם הבוט.'));
    await i.reply(music.skip(i.guildId) ? '⏭️ השיר הבא' : hidden('לא מתנגן כלום.'));
  },
  async stop(i) {
    if (!sameRoom(i)) return i.reply(hidden('צריך להיות באותו חדר קולי עם הבוט.'));
    await i.reply(music.stop(i.guildId) ? '⏹️ נעצר' : hidden('לא מתנגן כלום.'));
  },
};
const building = new Set();
const sameRoom = (i) => isStaff(i.member) || (i.member.voice.channelId && i.member.voice.channelId === i.guild.members.me.voice.channelId);

///// אימות
export async function robloxUser(name) {
  try {
    const r = await fetch('https://users.roblox.com/v1/usernames/users', {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ usernames: [name], excludeBannedUsers: true }), signal: AbortSignal.timeout(8000),
    });
    if (!r.ok) return undefined;
    return (await r.json()).data[0] ?? null; // null = אין משתמש כזה
  } catch {
    return undefined; // רובלוקס לא ענה
  }
}

async function brief(channel, text) {
  const m = await channel.send(text);
  setTimeout(() => m.delete().catch(() => {}), 15_000);
}

// אישור אוטומטי: שם שקיים ברובלוקס מקבל מיד את הרול. לא מוכיח שהחשבון שלו, לכן הצוות מקבל רישום
const checking = new Set();
export async function verifyMessage(m, lookup = robloxUser) {
  const saved = data(m.guild.id);
  await m.delete().catch(() => {});
  if (m.member.roles.cache.has(saved.roles.member)) return brief(m.channel, `${m.author} אתה כבר מאומת ✅`);
  if (checking.has(m.author.id)) return;
  const name = m.content.trim().replace(/^@/, '');
  if (!/^[A-Za-z0-9_]{3,20}$/.test(name)) return brief(m.channel, `${m.author} זה לא שם משתמש של רובלוקס. כתוב רק את השם, באנגלית.`);
  checking.add(m.author.id);
  try {
    const found = await lookup(name);
    if (found === null) return await brief(m.channel, `${m.author} לא מצאתי ברובלוקס משתמש בשם הזה. בדוק את האיות.`);
    if (!found) return await brief(m.channel, `${m.author} רובלוקס לא עונה כרגע. נסה שוב בעוד דקה.`);
    try {
      await m.member.roles.add(saved.roles.member);
    } catch (e) {
      await log(m.guild, '⚠️ האימות נכשל', `לא הצלחתי לתת ל-${m.author} את הרול Member: ${e.message}\nצריך לגרור את הרול של הבוט לראש הרשימה.`);
      return await brief(m.channel, `${m.author} משהו השתבש, הצוות קיבל הודעה.`);
    }
    (saved.accounts ??= {})[m.author.id] = { id: found.id, name: found.name };
    save();
    await m.member.setNickname(found.name).catch(() => {}); // אי אפשר לבעל השרת
    await brief(m.channel, `${m.author} אומתת ✅ ברוך הבא לעיר!`);
    const days = Math.floor((Date.now() - m.author.createdTimestamp) / 86_400_000);
    await room(m.guild, 'requests')?.send({
      embeds: [embed('✅ אומת אוטומטית', `דיסקורד: ${m.author} (${m.author.tag})\nרובלוקס: [${found.name}](https://www.roblox.com/users/${found.id}/profile)\nגיל חשבון הדיסקורד: ${days} ימים`)],
    }).catch((e) => console.error('requests:', e.message));
  } finally {
    checking.delete(m.author.id);
  }
}

// מי שכתב את השם שלו כשהבוט היה כבוי
export async function verifyWaiting(guild, lookup = robloxUser) {
  const waiting = await room(guild, 'verify')?.messages.fetch({ limit: 100 });
  for (const m of [...(waiting?.values() ?? [])].reverse()) {
    if (m.author.bot) continue;
    m.member ?? await guild.members.fetch(m.author.id).catch(() => null);
    if (m.member) await verifyMessage(m, lookup);
  }
}

///// קוד מתנה: קוד אישי למשחק. לכל חבר חשבון רובלוקס אחד, ולכל חשבון קוד משלו
async function askName(i) {
  await i.showModal(new ModalBuilder().setCustomId('gift:name').setTitle('קוד מתנה').addComponents(
    row(new TextInputBuilder().setCustomId('name').setLabel('שם המשתמש שלך ברובלוקס (באנגלית)').setStyle(TextInputStyle.Short).setMinLength(3).setMaxLength(20))));
}
async function giveCode(i, account) {
  const key = process.env.CODE_KEY;
  const saved = data(i.guildId);
  saved.gifts ??= {};
  const first = !saved.gifts[i.user.id];
  if (first) {
    saved.gifts[i.user.id] = account;
    save();
  }
  const { id, name } = saved.gifts[i.user.id]; // מי שכבר קיבל מקבל שוב את אותו קוד
  await i.editReply({
    content: `🎁 הקוד האישי שלך, לחשבון **${name.replaceAll('_', '\\_')}**:\n\`\`\`${giftCode(key, id)}\`\`\`במשחק: "הדברים שלי" (B), מקלידים את הקוד ומקבלים ₪10,000.\nהקוד עובד רק בחשבון הזה ורק פעם אחת. זה לא החשבון שלך? פתח טיקט.`,
  });
  if (first) await log(i.guild, '🎁 קוד מתנה', `${i.user} (${i.user.tag}) קיבל קוד לחשבון [${name}](https://www.roblox.com/users/${id}/profile)`);
}
export async function gift(i, action, lookup = robloxUser) {
  if (!process.env.CODE_KEY) return i.reply(hidden('הקודים עוד לא הופעלו. נסה מאוחר יותר.'));
  const saved = data(i.guildId);
  const known = saved.gifts?.[i.user.id] ?? saved.accounts?.[i.user.id];
  if (action === 'get' && !known) return askName(i);
  await i.deferReply({ flags: MessageFlags.Ephemeral });
  if (known) return giveCode(i, known);
  const name = i.fields.getTextInputValue('name').trim().replace(/^@/, '');
  const found = /^[A-Za-z0-9_]{3,20}$/.test(name) ? await lookup(name) : null;
  if (found === null) return i.editReply('לא מצאתי ברובלוקס משתמש בשם הזה. בדוק את האיות ולחץ שוב.');
  if (!found) return i.editReply('רובלוקס לא עונה כרגע. נסה שוב בעוד דקה.');
  await giveCode(i, { id: found.id, name: found.name });
}

///// טיקטים
async function openTicket(i) {
  const saved = data(i.guildId);
  const mine = Object.entries(saved.tickets).find(([id, t]) => t.user === i.user.id && i.guild.channels.cache.has(id));
  if (mine) return i.reply(hidden(`כבר יש לך טיקט פתוח: <#${mine[0]}>`));
  if (opening.has(i.user.id)) return i.deferUpdate();
  opening.add(i.user.id);
  try {
    await i.deferReply({ flags: MessageFlags.Ephemeral });
    const see = [P.ViewChannel, P.ReadMessageHistory, P.SendMessages, P.AttachFiles, P.EmbedLinks];
    const channel = await i.guild.channels.create({
      name: `ticket-${++saved.ticketCount}`, type: ChannelType.GuildText, parent: saved.channels.support,
      permissionOverwrites: [
        { id: i.guildId, type: OverwriteType.Role, deny: [P.ViewChannel] },
        ...[...STAFF, 'support'].map((k) => ({ id: saved.roles[k], type: OverwriteType.Role, allow: see })),
        { id: i.user.id, type: OverwriteType.Member, allow: see },
        { id: i.client.user.id, type: OverwriteType.Member, allow: see },
      ],
    });
    saved.tickets[channel.id] = { user: i.user.id };
    save();
    await channel.send({
      content: `${i.user} <@&${saved.roles.support}>`, allowedMentions: { users: [i.user.id], roles: [saved.roles.support] },
      embeds: [embed('🎫 טיקט חדש', 'ספר לנו במה לעזור, והצוות יענה בהקדם.')],
      components: [row(button('ticket:close', 'סגירת הטיקט', ButtonStyle.Danger))],
    });
    await i.editReply(`נפתח לך טיקט: ${channel}`);
  } finally {
    opening.delete(i.user.id);
  }
}
const opening = new Set();

async function closeTicket(i, sure) {
  const saved = data(i.guildId);
  const ticket = saved.tickets[i.channelId];
  if (!ticket || (ticket.user !== i.user.id && !isSupport(i.member))) return i.reply(hidden('אין לך הרשאה.'));
  if (!sure) return i.reply({ ...hidden('לסגור את הטיקט? החדר יימחק, והשיחה תישמר ביומן של הצוות.'), components: [row(button('ticket:sure', 'כן, לסגור', ButtonStyle.Danger))] });
  await i.deferUpdate();
  const lines = [];
  for (let before; ;) {
    const page = await i.channel.messages.fetch({ limit: 100, before });
    for (const m of page.values()) lines.push(`[${m.createdAt.toISOString().slice(0, 16)}] ${m.author.tag}: ${m.content}${m.attachments.map((a) => ' ' + a.url).join('')}`);
    if (page.size < 100) break;
    before = page.last().id;
  }
  const logs = room(i.guild, 'logs');
  if (!logs) return i.followUp(hidden('אין חדר bot-logs לשמור בו את השיחה. תריץ /setup.'));
  await logs.send({
    embeds: [embed('🎫 טיקט נסגר', `${i.channel.name}\nנפתח על ידי: <@${ticket.user}>\nנסגר על ידי: ${i.user}`)],
    files: [new AttachmentBuilder(Buffer.from(lines.reverse().join('\n')), { name: `${i.channel.name}.txt` })],
  });
  await i.channel.delete('ticket closed');
  delete saved.tickets[i.channelId];
  save();
}

///// הגרלות
const giveawayBody = (g, winners) => ({
  embeds: [embed('🎉 הגרלה!', `**${g.prize}**\n\n${winners ? `זוכים: ${winners.map((w) => `<@${w}>`).join(', ') || 'אף אחד לא השתתף'}` : `נגמר: <t:${Math.floor(g.ends / 1000)}:R>`}\nמספר זוכים: ${g.winners}\nמשתתפים: ${g.users.length}`)],
  components: winners ? [] : [row(button('giveaway:join', 'להשתתף 🎉', ButtonStyle.Success))],
});
async function joinGiveaway(i) {
  const g = data(i.guildId).giveaways[i.message.id];
  if (!g || g.ends < Date.now()) return i.reply(hidden('ההגרלה נגמרה.'));
  if (g.users.includes(i.user.id)) return i.reply(hidden('אתה כבר בפנים. בהצלחה!'));
  g.users.push(i.user.id);
  save();
  await i.update(giveawayBody(g));
}
export function draw(users, count) {
  const left = [...users];
  const won = [];
  while (left.length && won.length < count) won.push(left.splice(randomInt(left.length), 1)[0]);
  return won;
}
export async function endGiveaways(guild) {
  const list = data(guild.id).giveaways;
  for (const [id, g] of Object.entries(list)) {
    if (g.ends > Date.now()) continue;
    delete list[id];
    save();
    const channel = guild.channels.cache.get(g.channel);
    if (!channel) continue;
    const won = draw(g.users, g.winners);
    const m = await channel.messages.fetch(id).catch(() => null);
    await m?.edit(giveawayBody(g, won));
    if (won.length) await channel.send({ content: `🎉 מזל טוב ${won.map((w) => `<@${w}>`).join(', ')}! זכיתם ב-**${g.prize}**`, allowedMentions: { users: won } });
  }
}

///// סטטיסטיקה (דיסקורד מרשה לשנות שם של חדר רק פעמיים ב-10 דקות)
export async function updateStats(guild) {
  const verified = guild.roles.cache.get(data(guild.id).roles.member)?.members.size ?? 0;
  for (const [key, name] of [['statMembers', `👥 חברים: ${guild.memberCount}`], ['statVerified', `✅ מאומתים: ${verified}`]]) {
    const c = room(guild, key);
    if (c && c.name !== name) await c.setName(name);
  }
}

///// אבטחה
const recent = new Map();
export function threat(m, now = Date.now()) {
  if (/(discord\.gg|discord(app)?\.com\/invite)\/\S+/i.test(m.content)) return { why: 'קישור לשרת אחר' };
  if (m.mentions.users.size + m.mentions.roles.size > SECURITY.maxMentions) return { why: 'יותר מדי תיוגים', timeout: true };
  const key = m.guild.id + m.author.id;
  const times = (recent.get(key) ?? []).filter((t) => now - t < SECURITY.spamSeconds * 1000);
  times.push(now);
  recent.set(key, times);
  if (recent.size > 5000) recent.clear();
  if (times.length > SECURITY.spamMessages) return { why: 'ספאם', timeout: true };
  return null;
}

export async function onMessage(m) {
  if (!m.guild || m.author.bot || !m.member) return;
  const saved = data(m.guild.id);
  if (!m.member.permissions.has(P.ManageMessages)) {
    const bad = threat(m);
    if (bad) {
      await m.delete().catch(() => {});
      if (bad.timeout && m.member.moderatable) await m.member.timeout(SECURITY.timeoutMinutes * 60_000, bad.why);
      return log(m.guild, '🚨 אבטחה', `${m.author} (${m.author.tag}) ב-${m.channel}\n${bad.why}${bad.timeout ? `, הושתק ל-${SECURITY.timeoutMinutes} דקות` : ', ההודעה נמחקה'}`);
    }
  }
  if (await statusMessage(m)) return;
  if (m.channel.id === saved.channels.verify) await verifyMessage(m);
}

export async function onJoin(member) {
  const saved = data(member.guild.id);
  if (member.user.bot) {
    if (saved.roles.bots) await member.roles.add(saved.roles.bots);
    return log(member.guild, '🤖 בוט חדש בשרת', `${member} (${member.user.tag}). אם לא אתם הוספתם אותו, תוציאו אותו.`);
  }
  await room(member.guild, 'welcome')?.send({
    content: `${member}`, embeds: [embed(TEXT.welcomeTitle, TEXT.welcome(`<#${saved.channels.verify}>`)).setThumbnail(member.displayAvatarURL())],
  });
  const days = Math.floor((Date.now() - member.user.createdTimestamp) / 86_400_000);
  if (days < SECURITY.newAccountDays) await log(member.guild, '⚠️ חשבון חדש', `${member} (${member.user.tag}) נוצר לפני ${days} ימים.`);
}

export async function onInteraction(i) {
  if (!i.inCachedGuild()) return;
  if (i.isChatInputCommand()) return handlers[i.commandName]?.(i);
  if (!i.isButton() && !i.isModalSubmit()) return;
  const [kind, action] = i.customId.split(':');
  if (kind === 'gift') return gift(i, action);
  if (kind === 'ticket') return action === 'open' ? openTicket(i) : closeTicket(i, action === 'sure');
  if (kind === 'giveaway') return joinGiveaway(i);
}
