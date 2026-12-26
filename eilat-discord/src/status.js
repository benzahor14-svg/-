// חדר הסטטוס: הודעה אחת שמתעדכנת כל דקה. מה שהצוות כתב נשמר בתוך ההודעה עצמה,
// כך שגם אם הבוט הופעל מחדש במקום אחר, השיפור והאיוונט נשארים.
import { ActionRowBuilder, ButtonBuilder, ButtonStyle, EmbedBuilder, PermissionFlagsBits as P } from 'discord.js';
import { CATEGORIES, COLOR, GAME } from './config.js';
import { game } from './game.js';
import { data } from './store.js';

const TITLE = '📡 EILAT CITY · סטטוס';
const NAME = CATEGORIES.flatMap((c) => c.channels).find((c) => c.key === 'status').name;
const KINDS = { work: '🛠️ שיפור', event: '🏆 איוונט' };
const WORDS = { שיפור: 'work', עדכון: 'work', איוונט: 'event', איבנט: 'event', אירוע: 'event' };
const live = new Map(); // לכל שרת: ההודעה ומה קורה עכשיו

export const statusRoom = (guild) => guild.channels.cache.get(data(guild.id).channels.status) ?? guild.channels.cache.find((c) => c.name === NAME);

// "שיפור: מדים חדשים" / "איוונט מירוץ ב-20:00" / "סיום" / "סיום איוונט"
export function parseStatus(text) {
  const t = text.trim();
  const end = t.match(/^(?:סיום|סוף|נגמר)(?:\s+(?:ה)?(\S+))?$/);
  if (end) return end[1] ? (WORDS[end[1]] ? { [WORDS[end[1]]]: null } : null) : { work: null, event: null };
  const m = t.match(/^(\S+?)(?:\s*[:\-–]\s*|\s+)([\s\S]+)$/);
  const kind = m && WORDS[m[1]];
  if (!kind) return null;
  const what = m[2].trim().slice(0, 500);
  return { [kind]: what === 'סיום' ? null : what };
}

const unix = (d) => Math.floor(new Date(d).getTime() / 1000);
export function statusBody(guild, now, events = [], at = Date.now()) {
  const people = guild.memberCount - (guild.members.cache?.filter((m) => m.user.bot).size ?? 0);
  const talking = guild.voiceStates?.cache.filter((v) => v.channelId && !v.member?.user.bot).size ?? 0;
  const e = new EmbedBuilder().setColor(now.event ? 0xffb020 : now.work ? 0xff7a2e : COLOR).setTitle(TITLE).addFields(
    { name: '🎮 במשחק עכשיו', value: game.playing === null ? 'רובלוקס לא עונה כרגע' : `**${game.playing.toLocaleString('en')}**`, inline: true },
    { name: '👥 בדיסקורד', value: `**${people.toLocaleString('en')}**`, inline: true },
    { name: '🔊 מדברים עכשיו', value: `**${talking}**`, inline: true },
  );
  for (const k of ['event', 'work']) if (now[k]) e.addFields({ name: KINDS[k], value: now[k] });
  for (const x of events) e.addFields({ name: x.active ? '🔴 קורה עכשיו' : '📅 בקרוב', value: `**${x.name}** · <t:${unix(x.start)}:${x.active ? 'R' : 'f'}>` });
  if (!now.event && !now.work && !events.length) e.addFields({ name: '🟢 מה קורה', value: 'הכול עובד כרגיל. בואו לשחק!' });
  if (game.updated) e.addFields({ name: '🆕 המשחק עודכן', value: `<t:${unix(game.updated)}:R>` });
  e.addFields({ name: '\u200b', value: `-# מתעדכן כל דקה · עודכן <t:${unix(at)}:R>` });
  return {
    embeds: [e], allowedMentions: { parse: [] },
    components: [new ActionRowBuilder().addComponents(
      new ButtonBuilder().setLabel('לשחק עכשיו').setEmoji('🎮').setStyle(ButtonStyle.Link).setURL(`https://www.roblox.com/games/${GAME.place}`))],
  };
}

// איוונטים של דיסקורד (השרת ← אירועים) מופיעים לבד: מה שפעיל, ומה שמתחיל בשבוע הקרוב
async function serverEvents(guild) {
  const all = await guild.scheduledEvents?.fetch().catch(() => null);
  if (!all) return [];
  return [...all.values()].map((x) => ({ name: x.name, start: x.scheduledStartTimestamp, active: x.status === 2, waiting: x.status === 1 }))
    .filter((x) => x.active || (x.waiting && x.start - Date.now() < 7 * 86_400_000))
    .sort((a, b) => a.start - b.start).slice(0, 3);
}

async function load(guild, channel) {
  if (live.has(guild.id)) return live.get(guild.id);
  const recent = await channel.messages.fetch({ limit: 50 });
  const message = [...recent.values()].find((m) => m.author.id === guild.members.me.id && m.embeds?.[0]?.title === TITLE);
  const field = (k) => message?.embeds[0].fields.find((f) => f.name === KINDS[k])?.value ?? null;
  const s = { message, now: { work: field('work'), event: field('event') } };
  live.set(guild.id, s);
  return s;
}

export async function updateStatus(guild) {
  const channel = statusRoom(guild);
  if (!channel) return;
  const s = await load(guild, channel);
  const body = statusBody(guild, s.now, await serverEvents(guild));
  try {
    s.message = s.message ? await s.message.edit(body) : await channel.send(body);
  } catch (e) {
    if (e.code !== 10008) throw e;
    s.message = await channel.send(body); // מישהו מחק את ההודעה
  }
}

// מחזיר true אם ההודעה הייתה עדכון סטטוס של הצוות
export async function statusMessage(m) {
  if (m.channel.id !== statusRoom(m.guild)?.id || !m.member.permissions.has(P.ManageMessages)) return false;
  const change = parseStatus(m.content);
  if (!change) return false;
  const s = await load(m.guild, m.channel);
  Object.assign(s.now, change);
  await updateStatus(m.guild);
  await m.delete().catch(() => {});
  return true;
}
