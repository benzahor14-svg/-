// מוזיקה: מוצאים שיר ביוטיוב ופותחים Watch Together בחדר קול. הבוט לא מוריד ולא מנגן בעצמו.
import { ActionRowBuilder, ButtonBuilder, ButtonStyle, ChannelType, InviteTargetType, RESTJSONErrorCodes } from 'discord.js';

const WATCH_TOGETHER = '880218394199220334';
const MUSIC_ROOM = '🎵 מוזיקה';

const link = (id) => `https://www.youtube.com/watch?v=${id}`;

/** קישור נקי אם הדביקו קישור של יוטיוב. */
export function youtubeLink(text) {
  const [, id] = text.match(/(?:youtu\.be\/|youtube\.com\/(?:watch\?(?:\S*&)?v=|shorts\/|live\/))([\w-]{11})(?![\w-])/) ?? [];
  return id && link(id);
}

/** מחפש דרך ה-API הרשמי. בלי YOUTUBE_API_KEY, או כשנגמרה המכסה, מחזיר null. */
export async function findSong(query, { key = process.env.YOUTUBE_API_KEY, fetcher = fetch } = {}) {
  if (!key) return null;
  const params = new URLSearchParams({ part: 'snippet', type: 'video', maxResults: '1', safeSearch: 'strict', videoEmbeddable: 'true', q: query });
  try {
    const response = await fetcher(`https://www.googleapis.com/youtube/v3/search?${params}`, { headers: { 'x-goog-api-key': key }, signal: AbortSignal.timeout(10_000) });
    if (!response.ok) { console.warn(`YouTube: ${response.status}`); return null; }
    const id = (await response.json()).items?.[0]?.id?.videoId;
    return id ? link(id) : null;
  } catch (error) {
    console.warn(`YouTube: ${error.message}`);
    return null;
  }
}

async function voiceRoom(guild, userId) {
  const state = await guild.voiceStates.fetch(userId).catch((error) => {
    if (error.code !== RESTJSONErrorCodes.UnknownVoiceState) throw error;
  });
  return guild.channels.cache.get(state?.channelId)
    ?? guild.channels.cache.find((c) => c.type === ChannelType.GuildVoice && c.name === MUSIC_ROOM);
}

export async function playMusic(interaction) {
  const query = interaction.options.getString('שיר').replace(/\s+/g, ' ').trim();
  await interaction.deferReply();
  const [song, room] = await Promise.all([
    youtubeLink(query) ?? findSong(query),
    voiceRoom(interaction.guild, interaction.user.id),
  ]);
  const invite = await room?.createInvite({ maxAge: 3600, targetType: InviteTargetType.EmbeddedApplication, targetApplication: WATCH_TOGETHER });
  const button = (label, url) => new ButtonBuilder().setStyle(ButtonStyle.Link).setLabel(label).setURL(url);
  const buttons = [
    button(song ? '▶️ פתיחה ביוטיוב' : '🔎 השיר ביוטיוב', song ?? `https://www.youtube.com/results?${new URLSearchParams({ search_query: query })}`),
    invite && button('🎧 לשמוע ביחד בחדר קול', invite.url),
  ].filter(Boolean);
  await interaction.editReply({
    content: [
      `🎵 **${query.replace(/[`*_~|<>\\]/g, '')}**`.replace(/^🎵 \*\*https?:.*$/, '🎵 **השיר שביקשתם**'),
      song ?? 'לוחצים על 🔎 כדי לפתוח את השיר ביוטיוב.',
      invite ? `כדי לשמוע ביחד ב-${room}: לוחצים 🎧, ושם מחפשים את השיר או מדביקים את הקישור.` : '',
    ].filter(Boolean).join('\n'),
    components: [new ActionRowBuilder().addComponents(buttons)],
  });
}
