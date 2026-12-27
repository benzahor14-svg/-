// The site's own API: list skills, then check, start or stop a bot.
import { discord } from '../lib/discord.js';
import { deliverTo, subscribe, validSubscription } from '../presence/push.js';
import { listed, onlineState, onlineStates, setOffline, setOnline } from '../lib/online.js';
import { open, seal } from '../lib/seal.js';
import { COMMANDS, SKILLS, invitePermissions, registration } from '../lib/skills.js';

const fail = (status, error) => Response.json({ error }, { status });
const siteHost = () => process.env.SITE_HOST || process.env.VERCEL_PROJECT_PRODUCTION_URL;
const siteOrigin = () => `https://${siteHost()}`;
const configured = () => Boolean(siteHost() && process.env.BOT_SECRET?.length >= 32);

export function GET() {
  const skills = SKILLS.map(({ id, name, about, preview, commands }) => ({ id, name, about, preview, commands: commands.map((c) => c.name) }));
  return Response.json({ skills, host: siteHost(), push: process.env.VAPID_PUBLIC, configured: configured() }, { headers: { 'Cache-Control': 'public, max-age=300' } });
}

// The green dot is an extra: if its storage fails, commands must still work.
const optional = (promise) => promise.catch((err) => { console.error('online list', err.message); return null; });

function describe(app, commands, online = 'off') {
  const names = commands.map((c) => c.name);
  const url = app.interactions_endpoint_url ?? '';
  const running = url.startsWith(`${siteOrigin()}/api/i/`);
  const skills = SKILLS.filter((s) => s.commands.some((c) => names.includes(c.name))).map((s) => s.id);
  return {
    id: app.id,
    name: app.bot?.username ?? app.name,
    avatar: app.bot?.avatar ? `https://cdn.discordapp.com/avatars/${app.bot.id}/${app.bot.avatar}.png?size=128` : null,
    servers: app.approximate_guild_count ?? 0,
    running,
    online: running ? online ?? 'off' : 'off',
    skills: running ? skills : [],
    // What starting would replace, so the person can decide first.
    replaces: { endpoint: Boolean(url) && !running, commands: names.filter((n) => !running || !COMMANDS.has(n)) },
    invite: `https://discord.com/oauth2/authorize?client_id=${app.id}&scope=bot+applications.commands&permissions=${invitePermissions(skills)}`,
  };
}

// The first part of a bot token is the bot's own ID.
const botId = (token) => Buffer.from(token.split('.')[0], 'base64').toString();

// Actions on all the bots saved on one device. Each needs its own device key.
async function manyBots({ action, keys, subscription, on, greet }) {
  const ids = (Array.isArray(keys) ? keys.slice(0, 100) : []).map((k) => (typeof k === 'string' ? open(k, 'device') : null)).filter(Boolean).map((b) => botId(b.token));
  try {
    if (action === 'states') return Response.json({ states: ids.length ? await onlineStates(ids) : {} }, { headers: { 'Cache-Control': 'no-store' } });
    if (!validSubscription(subscription)) return fail(400, 'הדפדפן הזה לא תומך בהתראות.');
    if (!ids.length) return fail(400, 'קודם שומרים בוט באפליקציה.');
    await subscribe(ids, subscription, on === true);
    if (on === true && greet === true) await deliverTo(subscription, { title: 'ההתראות פועלות', body: 'נעדכן כשבוט מתנתק, חוזר, או כשנפתחת פנייה.' });
    return Response.json({ ok: true });
  } catch (err) {
    console.error('bot api', action, err.statusCode, err.message);
    return fail(502, 'לא הצלחנו להגדיר התראות. נסו שוב בעוד רגע.');
  }
}

// Disconnects a bot from this site: off the online list, no address, none of our commands.
async function stop(token, id, commands) {
  await setOffline(id);
  const clear = (value) => discord(token, 'PATCH', '/applications/@me', { interactions_endpoint_url: value });
  const app = await clear(null).catch((err) => (err.status === 400 ? clear('') : Promise.reject(err)));
  return { app, commands: await discord(token, 'PUT', `/applications/${id}/commands`, commands.filter((c) => !COMMANDS.has(c.name))) };
}

// For the site's owner only: the ticket is made with BOT_SECRET and expires.
async function stopAll(ticket) {
  const until = Number(open(typeof ticket === 'string' ? ticket : '', 'owner')?.token);
  if (!(until > Date.now())) return fail(401, 'אין הרשאה.');
  const results = [];
  for (const [id, sealed] of Object.entries(await listed())) {
    try {
      const { token } = open(sealed);
      const app = await discord(token, 'GET', '/applications/@me');
      const name = app.bot?.username ?? app.name;
      if (!app.interactions_endpoint_url?.startsWith(`${siteOrigin()}/api/i/`)) {
        await setOffline(id);
        results.push({ id, name, result: 'offline' });
        continue;
      }
      await stop(token, id, await discord(token, 'GET', `/applications/${id}/commands`));
      results.push({ id, name, result: 'stopped' });
    } catch (err) {
      // A reset token can't be used to change anything at Discord.
      if (err.status === 401) await setOffline(id);
      results.push({ id, result: err.status === 401 ? 'token rejected, taken offline' : `failed: ${err.message}` });
    }
  }
  return Response.json({ results });
}

export async function POST(request) {
  if (!configured()) return fail(500, 'האתר עוד לא הוגדר עד הסוף: חסרים BOT_SECRET או SITE_HOST.');
  const input = await request.json().catch(() => null);
  if (input?.action === 'states' || input?.action === 'notify') return manyBots(input);
  if (input?.action === 'stop-all') return stopAll(input.ticket);
  const saved = typeof input?.key === 'string' ? open(input.key, 'device') : null;
  if (input?.key && !saved) return fail(401, 'החיבור השמור כבר לא תקף. הדביקו את הטוקן שוב.');
  const token = saved ? saved.token : typeof input?.token === 'string' ? input.token.trim().replace(/^Bot\s+/i, '') : '';
  if (!/^[\w-]{20,40}\.[\w-]{5,10}\.[\w-]{25,60}$/.test(token)) return fail(400, 'זה לא נראה כמו טוקן של בוט. מעתיקים אותו מהעמוד Bot ב־Discord Developer Portal.');

  try {
    let app = await discord(token, 'GET', '/applications/@me');
    const path = `/applications/${app.id}/commands`;
    let commands = await discord(token, 'GET', path);
    let online = 'off';
    const now = describe(app, commands);

    if (input.action === 'start') {
      const ids = Array.isArray(input.skills) ? input.skills : [];
      const wanted = registration(ids);
      if (!wanted.length) return fail(400, 'צריך לבחור לפחות יכולת אחת.');
      if ((now.replaces.endpoint || now.replaces.commands.length) && input.replace !== true) return Response.json({ error: 'לבוט הזה כבר יש פקודות. אשרו את ההחלפה כדי להמשיך.', bot: now }, { status: 409 });
      // Address first: Discord tests it, and if that fails nothing else changed.
      const sealed = seal({ publicKey: app.verify_key, token });
      app = await discord(token, 'PATCH', '/applications/@me', { interactions_endpoint_url: `${siteOrigin()}/api/i/${sealed}` });
      commands = await discord(token, 'PUT', path, wanted);
      online = await optional(setOnline(app.id, sealed).then((ok) => (ok ? onlineState(app.id) : 'off')));
    } else if (input.action === 'stop') {
      if (!now.running) return fail(409, 'הבוט הזה לא מופעל מהאתר.');
      ({ app, commands } = await stop(token, app.id, commands));
    } else if (input.action === 'check') {
      online = await optional(onlineState(app.id));
    } else {
      return fail(400, 'פעולה לא מוכרת.');
    }
    // Lets a phone manage the bot again without keeping the token itself.
    const key = input.remember === true ? seal({ publicKey: app.verify_key, token }, 'device') : undefined;
    return Response.json({ bot: describe(app, commands, online), key }, { headers: { 'Cache-Control': 'no-store' } });
  } catch (err) {
    if (err.status === 401) return fail(401, 'Discord לא מכיר את הטוקן הזה. צרו טוקן חדש עם Reset Token והדביקו אותו כאן.');
    console.error('bot api', input.action, err.status, err.code, err.message);
    if (err.status === 429) return fail(429, 'Discord ביקש להאט. נסו שוב בעוד דקה.');
    return fail(502, `Discord לא השלים את הפעולה: ${err.message}`);
  }
}
