// נגן לחדרי קול: משמיע קבצים מתיקיית השירים, או קובץ שצירפו להודעה. עובד בשרת (install.sh) או במחשב (start.bat), לא ב-Vercel.
import { spawn } from 'node:child_process';
import { copyFile, mkdir, mkdtemp, readdir, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  AudioPlayerStatus, createAudioPlayer, createAudioResource, entersState, joinVoiceChannel, NoSubscriberBehavior, StreamType, VoiceConnectionStatus,
} from '@discordjs/voice';
import { PermissionFlagsBits } from 'discord.js';
import ffmpeg from 'ffmpeg-static';

export const SONGS = process.env.SONGS_DIR || fileURLToPath(new URL('../songs', import.meta.url));
const AUDIO = /\.(mp3|m4a|wav|ogg|flac)$/i;
const MAX_FILE = 30 * 1024 * 1024;
const MAX_QUEUE = 50;
const MAX_SONGS = 500;
const COMMAND = /^(?:!|m!)(נגן|p|play|דלג|skip|עצור|stop|שירים|list|שמור|save|מחק|delete)(?:\s+([\s\S]*))?$/i;

const WRONG_FILE = 'אפשר לצרף רק mp3, m4a, wav, ogg או flac, עד 30MB.';

const words = (text) => text.toLowerCase().normalize('NFKD').replace(/\p{M}/gu, '').split(/[^\p{L}\p{N}]+/u).filter(Boolean);
const titleOf = (file) => path.basename(file).replace(AUDIO, '').replaceAll('_', ' ');

export async function listSongs(dir = SONGS) {
  await mkdir(dir, { recursive: true });
  return (await readdir(dir, { recursive: true })).filter((file) => AUDIO.test(file)).sort().map((file) => ({ title: titleOf(file), file: path.join(dir, file) }));
}

/** השיר שהכי הרבה מילים מהבקשה מופיעות בשם שלו. לפחות חצי מהמילים. */
export function matchSong(songs, query) {
  const wanted = words(query);
  if (!wanted.length) return undefined;
  let best; let top = 0;
  for (const song of songs) {
    const title = words(song.title);
    const score = wanted.filter((word) => title.some((t) => t === word || (word.length > 2 && t.includes(word)))).length / wanted.length
      - title.length / 1000;
    if (score > top) { top = score; best = song; }
  }
  return top > 0.45 ? best : undefined;
}

export function openSong(file) {
  const child = spawn(ffmpeg, ['-v', 'error', '-nostdin', '-protocol_whitelist', 'file,pipe', '-format_whitelist', 'mp3,mov,mp4,m4a,wav,ogg,flac',
    '-i', file, '-map', '0:a:0', '-c:a', 'libopus', '-ar', '48000', '-ac', '2', '-b:a', '96k', '-f', 'ogg', 'pipe:1'], { stdio: ['ignore', 'pipe', 'ignore'], windowsHide: true });
  child.on('error', console.error);
  child.stdout.on('close', () => child.kill());
  return createAudioResource(child.stdout, { inputType: StreamType.OggOpus });
}

/** תור שירים אחד לכל שרת. */
export class Session {
  constructor({ connection, channelId, announce, onEnd }) {
    Object.assign(this, { connection, channelId, announce, onEnd, queue: [], current: undefined, ended: false });
    this.player = createAudioPlayer({ behaviors: { noSubscriber: NoSubscriberBehavior.Play } });
    this.player.on('error', (error) => console.error('שגיאה בניגון:', error.message));
    this.player.on(AudioPlayerStatus.Idle, () => this.next());
    connection?.subscribe(this.player);
  }

  add(song) {
    this.queue.push(song);
    if (!this.current) this.next();
  }

  next() {
    this.current?.cleanup?.();
    this.current = this.queue.shift();
    if (!this.current) return this.end();
    this.player.play(openSong(this.current.file));
    this.announce(`🎶 מתנגן עכשיו: **${this.current.title}**`);
  }

  skip() { this.player.stop(true); }

  end() {
    if (this.ended) return;
    this.ended = true;
    for (const song of [this.current, ...this.queue]) song?.cleanup?.();
    this.queue = []; this.current = undefined;
    this.player.stop(true);
    if (this.connection && this.connection.state.status !== VoiceConnectionStatus.Destroyed) this.connection.destroy();
    this.onEnd();
  }
}

const sessions = new Map();

async function join(channel, announce) {
  const connection = joinVoiceChannel({ channelId: channel.id, guildId: channel.guild.id, adapterCreator: channel.guild.voiceAdapterCreator, selfDeaf: true });
  connection.on('error', console.error);
  try {
    await entersState(connection, VoiceConnectionStatus.Ready, 20_000);
  } catch (error) {
    connection.destroy();
    throw error;
  }
  const session = new Session({ connection, channelId: channel.id, announce, onEnd: () => sessions.delete(channel.guild.id) });
  // ניתוק: דיסקורד לפעמים מחליף שרת קול לבד, אז מחכים רגע לפני שמוותרים.
  connection.on(VoiceConnectionStatus.Disconnected, () => Promise.race([
    entersState(connection, VoiceConnectionStatus.Signalling, 5000), entersState(connection, VoiceConnectionStatus.Connecting, 5000),
  ]).catch(() => session.end()));
  return session;
}

/** שומר שיר בתיקייה. השם הוא מה שכתבו, כי דיסקורד מוחק עברית משמות קבצים. */
export async function saveSong(song, name, dir = SONGS) {
  const title = name.replace(/[^\p{L}\p{N} '&()-]+/gu, ' ').replace(/\s+/g, ' ').trim().slice(0, 60).trim();
  if (!title) return undefined;
  const songs = await listSongs(dir);
  if (songs.length >= MAX_SONGS || songs.some((s) => s.title === title)) return undefined;
  await copyFile(song.file, path.join(dir, title + path.extname(song.file)));
  return title;
}

async function fromAttachment({ name, size, url }) {
  if (!AUDIO.test(name) || size > MAX_FILE) return undefined;
  const response = await fetch(url, { signal: AbortSignal.timeout(60_000) });
  if (!response.ok) throw new Error(`הורדת הקובץ נכשלה: ${response.status}`);
  const dir = await mkdtemp(path.join(tmpdir(), 'song-'));
  const file = path.join(dir, `song${path.extname(name).toLowerCase()}`);
  await writeFile(file, Buffer.from(await response.arrayBuffer()));
  return { title: titleOf(name), file, cleanup: () => rm(dir, { recursive: true, force: true }).catch(() => {}) };
}

const joining = new Map();

/** מחזיר true אם ההודעה הייתה פקודת מוזיקה. */
export async function handleMusicMessage(message) {
  const [, name, rest = ''] = message.content.trim().match(COMMAND) ?? [];
  if (!name) return false;
  const action = name.toLowerCase();
  const say = (text) => message.reply(text.slice(0, 1900));

  if (['שירים', 'list'].includes(action)) {
    const songs = await listSongs();
    await say(songs.length ? `🎵 **${songs.length} שירים:**\n${songs.map((s) => `• ${s.title}`).join('\n')}` : 'עוד אין שירים. שמים קבצי mp3 בתיקייה `songs`, או שמנהל מצרף קובץ וכותב `!שמור שם השיר`.');
    return true;
  }

  if (['שמור', 'save', 'מחק', 'delete'].includes(action)) {
    if (!message.member?.permissions.has(PermissionFlagsBits.ManageGuild)) { await say('רק מנהלי השרת יכולים לשנות את רשימת השירים.'); return true; }
    if (['מחק', 'delete'].includes(action)) {
      const found = (await listSongs()).find((s) => s.title === rest.trim());
      if (found) await rm(found.file);
      await say(found ? `🗑️ מחקתי: **${found.title}**` : 'לא מצאתי שיר בשם הזה. מעתיקים את השם בדיוק מ-`!שירים`.');
      return true;
    }
    const upload = message.attachments.first();
    if (!upload || !rest.trim()) { await say('מצרפים קובץ שיר וכותבים `!שמור שם השיר`.'); return true; }
    const downloaded = await fromAttachment(upload);
    if (!downloaded) { await say(WRONG_FILE); return true; }
    try {
      const title = await saveSong(downloaded, rest);
      await say(title ? `💾 נשמר: **${title}**. מנגנים עם \`!נגן ${title}\`` : 'לא נשמר: כבר יש שיר בשם הזה, או שהרשימה מלאה.');
    } finally { await downloaded.cleanup(); }
    return true;
  }

  const channel = message.member?.voice.channel;
  let session = sessions.get(message.guildId);
  if (!channel) { await say('קודם נכנסים לחדר קול 🔊'); return true; }
  if (session && session.channelId !== channel.id) { await say(`אני כבר מנגן ב-<#${session.channelId}>.`); return true; }

  if (['דלג', 'skip'].includes(action)) { await say(session ? '⏭️ מדלג.' : 'לא מתנגן כלום.'); session?.skip(); return true; }
  if (['עצור', 'stop'].includes(action)) { await say(session ? '⏹️ עצרתי.' : 'לא מתנגן כלום.'); session?.end(); return true; }

  const attachment = message.attachments.first();
  if (!attachment && !rest.trim()) { await say('כותבים `!נגן` ואת שם השיר, או מצרפים קובץ mp3.'); return true; }
  const song = attachment ? await fromAttachment(attachment) : matchSong(await listSongs(), rest);
  if (song && attachment && rest.trim()) song.title = rest.trim().slice(0, 60);
  if (!song) {
    await say(attachment ? WRONG_FILE : 'אין לי את השיר הזה 😕 כותבים `!שירים` כדי לראות מה יש, או מצרפים את הקובץ להודעה.');
    return true;
  }
  if (!channel.joinable || !channel.speakable) { song.cleanup?.(); await say('אין לי הרשאה להיכנס או לדבר בחדר הזה.'); return true; }

  if (!session) {
    // שתי בקשות ביחד מחכות לאותו חיבור
    if (!joining.has(message.guildId)) {
      joining.set(message.guildId, join(channel, (text) => message.channel.send(text).catch(console.error))
        .then((created) => { sessions.set(message.guildId, created); return created; }).finally(() => joining.delete(message.guildId)));
    }
    try {
      session = await joining.get(message.guildId);
    } catch (error) {
      console.error(error); song.cleanup?.();
      await say('לא הצלחתי להתחבר לחדר הקול. מנסים שוב בעוד רגע.');
      return true;
    }
  }
  if (session.queue.length >= MAX_QUEUE) { song.cleanup?.(); await say('התור מלא.'); return true; }
  const waiting = Boolean(session.current);
  session.add(song);
  if (waiting) await say(`➕ נוסף לתור: **${song.title}**`);
  return true;
}

/** כולם יצאו מהחדר? גם הבוט יוצא. */
export function leaveIfAlone(state) {
  const session = sessions.get(state.guild.id);
  const channel = session && state.guild.channels.cache.get(session.channelId);
  if (channel && !channel.members.some((member) => !member.user.bot)) session.end();
}
