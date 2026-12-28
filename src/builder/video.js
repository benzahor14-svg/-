// עורך סרטונים: חיתוך, פורמט, אפקטים לפי הקצב, צבעים, כתוביות ומוזיקה. הכול ב-ffmpeg.
import { execFile } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import ffmpeg from 'ffmpeg-static';
import { fileName, parseList, take } from './parse.js';

const FONTS = fileURLToPath(new URL('../../assets/fonts', import.meta.url));
const MAX_SECONDS = 40;
const MAX_BYTES = 9.5 * 1024 * 1024; // דיסקורד מגביל קבצים ל-10MB
const FPS = 30;
const TYPES = { mp4: 'video', mov: 'video', webm: 'video', mkv: 'video', gif: 'video', png: 'image', jpg: 'image', jpeg: 'image', webp: 'image', mp3: 'audio', wav: 'audio', ogg: 'audio', m4a: 'audio' };
// הקבצים מגיעים ממשתמשים: רק פורמטים מוכרים, ובלי שקובץ יוכל להפנות לקבצים אחרים.
const SAFE = ['-protocol_whitelist', 'file', '-format_whitelist', 'mov,mp4,m4a,3gp,3g2,mj2,matroska,webm,gif,mp3,wav,ogg,png_pipe,jpeg_pipe,webp_pipe,image2'];
const IMAGE = ['-f', 'image2', '-pattern_type', 'none'];

export class VideoError extends Error {}

const run = (args, { timeout = 200_000, encoding = 'utf8' } = {}) => new Promise((resolve, reject) => {
  execFile(ffmpeg, ['-hide_banner', '-nostdin', '-y', ...args], { timeout, encoding, maxBuffer: 64 * 1024 * 1024, env: {} }, (error, stdout, stderr) => {
    if (error) reject(Object.assign(new Error(`ffmpeg: ${String(stderr).slice(-600)}`), { stderr: String(stderr) }));
    else resolve(stdout);
  });
});

async function probe(file, kind) {
  const text = await run([...SAFE, ...(kind === 'image' ? IMAGE : []), '-i', file]).catch((error) => error.stderr ?? '');
  const [, h, m, s] = text.match(/Duration: (\d+):(\d+):([\d.]+)/) ?? [];
  const [, width, height] = text.match(/Video:.*? (\d{2,5})x(\d{2,5})/) ?? [];
  const rotated = /rotation of -?90/.test(text);
  return {
    seconds: h === undefined ? 0 : h * 3600 + m * 60 + Number(s),
    portrait: rotated ? Number(width) > Number(height) : Number(height) > Number(width),
    hasVideo: Boolean(width), hasAudio: /Stream .*Audio:/.test(text),
  };
}

const EFFECTS = {
  velocity: ['ולוסיטי (מהירות משתנה לפי הקצב)', /ולוסיטי|velocity|מהירות משתנה/i],
  zoom: ['זום בקצב', /זום|zoom|קצב/i],
  flash: ['הבזקים', /פלאש|הבזק|flash/i],
  shake: ['רעידות', /רעיד|שייק|shake/i],
  glitch: ['גליץ\'', /גליץ|glitch/i],
};
const LOOKS = {
  cinema: ['צבעי קולנוע', /קולנוע|cinema|סרט הוליווד/i, 'eq=contrast=1.12:saturation=1.1,colorbalance=rs=-0.08:bs=0.1:rh=0.1:bh=-0.08,vignette=PI/5'],
  vivid: ['צבעים חזקים', /צבעים חזק|צבעוני|חי ובולט|ניאון|vivid/i, 'eq=contrast=1.15:saturation=1.55:brightness=0.02'],
  mono: ['שחור לבן', /שחור[ -]?לבן|black.?white/i, 'hue=s=0,eq=contrast=1.25'],
  retro: ['רטרו', /רטרו|וינטג|ישן|vhs/i, 'eq=saturation=0.75:contrast=1.05,colorbalance=rm=0.12:bm=-0.12,noise=alls=12:allf=t,vignette=PI/4.5'],
};
const FORMATS = [
  ['אנכי לטיקטוק', /טיקטוק|tiktok|אנכי|רילס|reels|שורטס|shorts|9:16/i, 720, 1280],
  ['ריבוע', /ריבוע|1:1/i, 900, 900],
  ['רוחבי ליוטיוב', /יוטיוב|רוחב|16:9|youtube/i, 1280, 720],
];

export function parseVideoRequest(text) {
  const items = parseList(text);
  const title = take(items, /^(כותרת|שם|title)$/i)?.slice(0, 60);
  const captions = [];
  for (let line; (line = take(items, /^(טקסט|כתובית|כתוביות|text)$/i));) captions.push(...line.split(/\s*[|,]\s*/).filter(Boolean));
  const wanted = items.map((item) => item.text);
  const all = wanted.join('\n');
  const edit = /מטור[פף]|ערי[כך]|אדיט|edit|אפקטים/i;
  const effects = Object.keys(EFFECTS).filter((key) => EFFECTS[key][1].test(all) || (edit.test(all) && key !== 'glitch'));
  const plain = /בלי אפקט/.test(all);
  const look = Object.keys(LOOKS).find((key) => LOOKS[key][1].test(all));
  const trim = all.match(/מ[- ]?(\d+(?:\.\d+)?)\s*(?:שניות|שנייה)?\s*עד\s*(\d+(?:\.\d+)?)/);
  const times = all.match(/פי\s*(\d(?:\.\d+)?)/);
  const speed = /הילוך איטי|סלואו|slow/i.test(all) ? 0.5 : /מהיר|האצה|fast/i.test(all) ? Math.min(3, Number(times?.[1] ?? 1.5)) || 1.5 : 1;
  const noMusic = /בלי מוזיקה|בלי ביט/.test(all);
  const known = [edit, /בלי אפקט|בלי מוזיקה|בלי ביט|הילוך איטי|סלואו|slow|מהיר|האצה|fast|מוזיקה|ביט|beat|שיר|להשתיק|בלי קול/i,
    /מ[- ]?\d.*עד/, ...Object.values(EFFECTS).map((e) => e[1]), ...Object.values(LOOKS).map((l) => l[1]), ...FORMATS.map((f) => f[1])];
  return {
    title, captions: captions.slice(0, 12).map((c) => c.slice(0, 80)),
    effects: plain ? [] : effects.length || look || trim || speed !== 1 ? effects : ['zoom'],
    look: look ?? (edit.test(all) ? 'vivid' : undefined),
    format: FORMATS.find(([, test]) => test.test(all)),
    trim: trim && Number(trim[2]) > Number(trim[1]) ? [Number(trim[1]), Number(trim[2])] : undefined,
    speed, mute: /להשתיק|בלי קול/.test(all),
    beat: !noMusic && (/מוזיקה|ביט|beat/i.test(all) || edit.test(all)),
    missing: wanted.filter((line) => !known.some((test) => test.test(line))),
  };
}

/** ביט מקורי, כדי שלא יהיו בעיות של זכויות יוצרים. */
export function makeBeat(seconds, bpm = 112) {
  const rate = 32000; const beat = 60 / bpm;
  const out = new Float64Array(Math.ceil(seconds * rate));
  const add = (at, length, sample) => {
    const from = Math.floor(at * rate);
    for (let i = 0; i < length * rate && from + i < out.length; i++) out[from + i] += sample(i / rate);
  };
  const tone = (f, t) => Math.sin(2 * Math.PI * f * t);
  const roots = [55, 43.65, 65.41, 49]; // Am F C G
  const chords = [[0, 3, 7, 12], [0, 4, 7, 12], [0, 4, 7, 12], [0, 4, 7, 12]];
  let seed = 7;
  const noise = () => { seed = (seed * 16807) % 2147483647; return seed / 1073741823 - 1; };
  for (let n = 0; n * beat < seconds; n++) {
    const at = n * beat; const bar = Math.floor(n / 4) % 4;
    add(at, 0.3, (t) => 0.85 * Math.sin(2 * Math.PI * (45 * t + 6 * (1 - Math.exp(-t * 28)))) * Math.exp(-t * 11));
    if (n % 2) add(at, 0.18, (t) => (0.3 * noise() + 0.2 * tone(190, t)) * Math.exp(-t * 22));
    for (const half of [0, 0.5]) add(at + half * beat, 0.05, (t) => 0.11 * noise() * Math.exp(-t * 85));
    add(at + (n % 2 ? beat / 2 : 0), beat * 0.9, (t) => 0.3 * Math.tanh(2 * tone(roots[bar], t)) * Math.exp(-t * 2.5));
    for (let step = 0; step < 4; step++) {
      const f = roots[bar] * 8 * 2 ** (chords[bar][(step + n) % 4] / 12);
      add(at + (step * beat) / 4, 0.24, (t) => 0.09 * (tone(f, t) + 0.4 * tone(2 * f, t)) * Math.exp(-t * 13));
    }
  }
  const wav = Buffer.alloc(44 + out.length * 2);
  wav.write('RIFF', 0); wav.writeUInt32LE(36 + out.length * 2, 4); wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22); wav.writeUInt32LE(rate, 24);
  wav.writeUInt32LE(rate * 2, 28); wav.writeUInt16LE(2, 32); wav.writeUInt16LE(16, 34);
  wav.write('data', 36); wav.writeUInt32LE(out.length * 2, 40);
  out.forEach((v, i) => wav.writeInt16LE(Math.round(Math.tanh(v) * 29000), 44 + i * 2));
  return { wav, period: beat, phase: 0 };
}

/** מוצא את הקצב של שיר: זמן בין פעימות והפעימה הראשונה. */
export function findBeat(pcm, rate = 8000) {
  const hop = 128; const step = hop / rate;
  const frames = Math.floor(pcm.length / hop);
  const energy = Array.from({ length: frames }, (_, f) => {
    let sum = 0; let low = 0;
    for (let i = f * hop; i < (f + 1) * hop; i++) { low += 0.12 * (pcm[i] - low); sum += low * low; }
    return Math.log1p(sum / hop);
  });
  const flux = energy.map((e, i) => Math.max(0, e - (energy[i - 1] ?? e)));
  const sumAt = (lag, offset) => { let s = 0; let n = 0; for (let i = offset; i < frames; i += lag, n++) s += Math.max(flux[Math.round(i)] ?? 0, flux[Math.round(i) + 1] ?? 0); return n ? s / n : 0; };
  let best = { score: 0, period: 0.5, phase: 0 };
  for (let bpm = 80; bpm <= 170; bpm += 0.5) {
    const lag = 60 / bpm / step;
    for (let offset = 0; offset < lag; offset += 1) {
      const score = sumAt(lag, offset);
      if (score > best.score) best = { score, period: 60 / bpm, phase: offset * step };
    }
  }
  return { period: best.period, phase: best.phase };
}

const clock = (s) => `${Math.floor(s / 3600)}:${String(Math.floor(s / 60) % 60).padStart(2, '0')}:${(s % 60).toFixed(2).padStart(5, '0')}`;
const plainText = (text) => text.replace(/[{}\\]/g, ' ').replace(/\s+/g, ' ').trim().replace(/^(?=.*[\u05d0-\u05ea])/, '\u200f');
function subtitles({ title, captions }, width, height, seconds) {
  const size = Math.round(Math.min(width, height) * 0.115);
  const margin = Math.round(height * 0.14);
  const pop = '{\\fad(80,120)\\fscx40\\fscy40\\t(0,140,\\fscx112\\fscy112)\\t(140,220,\\fscx100\\fscy100)}';
  const events = [];
  const titleEnd = title ? Math.min(2.6, seconds) : 0;
  if (title) events.push(`Dialogue: 0,${clock(0)},${clock(titleEnd)},Title,,0,0,0,,${pop}${plainText(title)}`);
  const slot = (seconds - titleEnd) / captions.length;
  captions.forEach((text, i) => events.push(`Dialogue: 0,${clock(titleEnd + i * slot)},${clock(titleEnd + (i + 1) * slot)},Caption,,0,0,0,,${pop}${plainText(text)}`));
  const style = (name, font, scale, align, color) => `Style: ${name},${font},${Math.round(size * scale)},${color},&H00FFFFFF,&H00201408,&H80000000,-1,0,0,0,100,100,0,0,1,${Math.round(size * 0.09)},${Math.round(size * 0.05)},${align},40,40,${margin},-1`;
  return `[Script Info]\nScriptType: v4.00+\nPlayResX: ${width}\nPlayResY: ${height}\nWrapStyle: 0\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n${style('Title', 'Secular One', 1.25, 5, '&H0021C2FF')}\n${style('Caption', 'Rubik', 0.8, 2, '&H00FFFFFF')}\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n${events.join('\n')}\n`;
}

/** files: [{ name, data }] */
export async function buildVideo(text, files) {
  const request = parseVideoRequest(text);
  const dir = await mkdtemp(path.join(tmpdir(), 'video-'));
  try {
    const inputs = [];
    for (const [index, { name, data }] of files.entries()) {
      const extension = name.split('.').pop().toLowerCase();
      const kind = TYPES[extension];
      if (!kind) throw new VideoError(`הקובץ ${name} לא נתמך. אפשר לשלוח ${Object.keys(TYPES).join(', ')}.`);
      const file = path.join(dir, `in${index}.${extension}`);
      await writeFile(file, data);
      const info = await probe(file, kind);
      if (kind === 'audio' ? !info.hasAudio : !info.hasVideo) throw new VideoError(`לא הצלחתי לקרוא את ${name}. אולי הקובץ פגום.`);
      inputs.push({ kind, file, ...info });
    }
    const clips = inputs.filter((input) => input.kind !== 'audio');
    if (!clips.length) throw new VideoError('צריך לפחות סרטון אחד או תמונה אחת.');
    const song = inputs.find((input) => input.kind === 'audio');

    const [formatLabel, , width, height] = request.format ?? (clips[0].portrait ? ['אנכי', null, 720, 1280] : ['רוחבי', null, 1280, 720]);
    let left = MAX_SECONDS;
    const used = [];
    for (const clip of clips) {
      const [from, to] = clip.kind === 'image' ? [0, 3 * request.speed] : used.length === 0 && request.trim ? request.trim : [0, clip.seconds || MAX_SECONDS];
      const available = (clip.kind === 'image' ? to : Math.min(to, clip.seconds || to)) - from;
      if (available <= 0.1) throw new VideoError(`הסרטון קצר מ-${from} שניות, אז אי אפשר לחתוך שם.`);
      const seconds = Math.min(left, available / request.speed);
      if (seconds < 0.2) break;
      left -= seconds;
      used.push({ ...clip, from, take: seconds * request.speed, seconds });
    }
    const total = used.reduce((sum, clip) => sum + clip.seconds, 0);
    const shortened = left < 0.01 && clips.reduce((sum, c) => sum + (c.seconds || 3), 0) / request.speed > MAX_SECONDS + 0.5;

    let music; let rhythm = { period: 60 / 112, phase: 0 };
    if (song) {
      music = song.file;
      const raw = await run([...SAFE, '-i', music, '-t', String(MAX_SECONDS), '-ac', '1', '-ar', '8000', '-f', 's16le', '-'], { encoding: 'buffer' });
      rhythm = findBeat(new Int16Array(raw.buffer.slice(raw.byteOffset, raw.byteOffset + (raw.length & ~1))));
    } else if (request.beat) {
      music = path.join(dir, 'beat.wav');
      rhythm = makeBeat(total + 1);
      await writeFile(music, rhythm.wav);
    }

    const args = []; const graph = []; const joins = [];
    used.forEach((clip, i) => {
      if (clip.kind === 'image') args.push('-loop', '1', '-framerate', String(FPS), '-t', String(clip.take));
      else args.push('-ss', String(clip.from), '-t', String(clip.take));
      args.push(...SAFE, ...(clip.kind === 'image' ? IMAGE : []), '-i', clip.file);
      graph.push(`[${i}:v:0]setpts=(PTS-STARTPTS)/${request.speed},fps=${FPS},split[b${i}][f${i}]`,
        `[b${i}]scale=${width / 4}:${height / 4}:force_original_aspect_ratio=increase,crop=${width / 4}:${height / 4},gblur=sigma=8,eq=brightness=-0.12,scale=${width}:${height}[bg${i}]`,
        `[f${i}]scale=${width}:${height}:force_original_aspect_ratio=decrease[fg${i}]`,
        `[bg${i}][fg${i}]overlay=(W-w)/2:(H-h)/2,setsar=1,format=yuv420p,tpad=stop_mode=clone:stop_duration=1,trim=duration=${clip.seconds}[v${i}]`);
      const sound = clip.hasAudio && !request.mute ? `[${i}:a:0]asetpts=PTS-STARTPTS,atempo=${Math.max(0.5, Math.min(2, request.speed))}${request.speed > 2 ? `,atempo=${request.speed / 2}` : ''},` : 'anullsrc=r=44100:cl=stereo,';
      graph.push(`${sound}aresample=44100,aformat=channel_layouts=stereo,apad,atrim=duration=${clip.seconds}[a${i}]`);
      joins.push(`[v${i}][a${i}]`);
    });
    graph.push(`${joins.join('')}concat=n=${used.length}:v=1:a=1[joined][voice]`);

    const { period, phase } = rhythm;
    const on = (effect) => request.effects.includes(effect);
    const since = `mod(t-${phase}+${period * 16},${period})`;
    const sinceTwo = `mod(t-${phase}+${period * 16},${period * 2})`;
    const chain = [];
    if (on('velocity')) {
      const cycle = period * 2;
      chain.push(`setpts='(T-${0.75 * cycle / (2 * Math.PI)}*sin(2*PI*(T-${phase})/${cycle}))/TB'`, `fps=${FPS}`);
    }
    if (on('zoom') || on('shake')) {
      const grow = `1${on('shake') ? '+0.05' : ''}${on('zoom') ? `+0.14*exp(-7*${since})` : ''}`;
      chain.push(`scale=w='2*trunc(${width}*(${grow})/2)':h='2*trunc(${height}*(${grow})/2)':eval=frame:flags=bilinear`);
      const wobble = (speed, amount) => (on('shake') ? `+${amount}*exp(-6*${since})*sin(${speed}*t)` : '');
      chain.push(`crop=${width}:${height}:x='(iw-${width})/2${wobble(71, width * 0.022)}':y='(ih-${height})/2${wobble(59, height * 0.018)}'`);
    }
    if (request.look) chain.push(LOOKS[request.look][2]);
    if (on('glitch')) chain.push(`rgbashift=rh=14:bh=-14:gv=4:enable='lt(${sinceTwo},0.12)'`);
    if (on('flash')) chain.push(`eq=brightness='0.32*exp(-11*${sinceTwo})':eval=frame`);
    if (request.title || request.captions.length) {
      await writeFile(path.join(dir, 'text.ass'), subtitles(request, width, height, total));
      chain.push(`ass=${path.join(dir, 'text.ass')}:fontsdir=${FONTS}`);
    }
    chain.push(`fade=t=in:d=0.25`, `fade=t=out:st=${Math.max(0, total - 0.4)}:d=0.4`, 'format=yuv420p');
    graph.push(`[joined]${chain.join(',')}[video]`);
    if (music) {
      args.push(...SAFE, '-stream_loop', '-1', '-i', music);
      graph.push(`[${used.length}:a:0]aresample=44100,aformat=channel_layouts=stereo,volume=0.85[song]`, '[voice]volume=0.45[low]',
        `[low][song]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95,afade=t=out:st=${Math.max(0, total - 0.8)}:d=0.8[audio]`);
    } else graph.push('[voice]alimiter=limit=0.95[audio]');

    const output = path.join(dir, 'out.mp4');
    const rate = Math.min(5000, Math.floor((MAX_BYTES * 8) / 1000 / total) - 170);
    await run([...args, '-filter_complex', graph.join(';'), '-map', '[video]', '-map', '[audio]', '-t', String(total),
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '21', '-maxrate', `${rate}k`, '-bufsize', `${rate}k`, '-c:a', 'aac', '-b:a', '128k', '-map_metadata', '-1', '-movflags', '+faststart', output]);
    const file = await readFile(output);
    if (file.length > 10 * 1024 * 1024) throw new VideoError('הסרטון יצא גדול מדי לדיסקורד. נסו לחתוך אותו.');
    return {
      name: request.title ?? 'הסרטון', file, fileName: fileName(request.title ?? 'video', 'mp4'),
      included: [`${formatLabel}, ${Math.round(total)} שניות`, ...request.effects.map((e) => EFFECTS[e][0]), request.look && LOOKS[request.look][0],
        request.speed !== 1 && `מהירות ×${request.speed}`, request.title && 'כותרת', request.captions.length && 'כתוביות',
        song ? 'המוזיקה ששלחתם' : music && 'ביט מקורי', used.length > 1 && `${used.length} קטעים`].filter(Boolean),
      missing: [...request.missing, ...(shortened ? [`סרטון ארוך מ-${MAX_SECONDS} שניות (נחתך)`] : [])],
    };
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}
