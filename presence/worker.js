// Always-on worker: keeps every bot listed in online.json connected.
import { get, put } from '@vercel/blob';
import { connect } from './gateway.js';
import { EILAT, runEilat } from './eilat.js';
import { openToken } from './open.js';
import { notify } from './push.js';

const MINUTE = 60_000;
const running = new Map();
const started = Date.now();
let listed = null;
const online = new Set();
const bad = new Set(); // bots whose token was reset
const down = new Map(); // bots reported or about to be reported as disconnected
let closing = false;
let saving;

// Tells the site which bots are really connected. Refreshed hourly, so the
// site can tell when this worker itself has stopped.
function saveStatus() {
  clearTimeout(saving);
  saving = setTimeout(() => put('status.json', JSON.stringify({ at: Date.now(), online: [...online], bad: [...bad] }), { access: 'private', contentType: 'application/json', allowOverwrite: true })
    .catch((err) => console.error('status not saved', err.message)), 1000);
}
setInterval(saveStatus, 60 * MINUTE);

// state: true, false, or 'bad' when Discord no longer accepts the token.
function setState(id, state) {
  const before = `${online.has(id)} ${bad.has(id)}`;
  if (state === true) online.add(id); else online.delete(id);
  if (state === 'bad') bad.add(id); else if (state) bad.delete(id);
  if (before !== `${online.has(id)} ${bad.has(id)}`) saveStatus();
}

function alert(id, state) {
  const now = down.get(id);
  if (state === true) {
    if (now?.told) notify(id, 'הבוט חזר', 'הוא שוב מחובר ל־Discord.');
    clearTimeout(now?.timer);
    down.delete(id);
  } else if (state === 'bad') {
    clearTimeout(now?.timer);
    down.set(id, { told: true });
    notify(id, 'הבוט נותק', 'הטוקן שלו הוחלף ב־Discord. פתחו את האפליקציה והדביקו את הטוקן החדש.');
  } else if (!now) {
    // Short drops fix themselves and aren't worth waking anyone for.
    const entry = { told: false };
    entry.timer = setTimeout(() => { entry.told = true; notify(id, 'הבוט נותק', 'מנסים לחבר אותו שוב. נעדכן כשיחזור.'); }, 2 * MINUTE);
    down.set(id, entry);
  }
}

// After a restart, don't report again what was already reported.
async function remember() {
  const file = await get('status.json', { access: 'private', useCache: false });
  const status = file ? await new Response(file.stream).json() : {};
  for (const id of status.bad ?? []) { bad.add(id); down.set(id, { told: true }); }
}

async function sync() {
  const file = await get('online.json', { access: 'private', useCache: false });
  const wanted = file ? await new Response(file.stream).json() : {};
  const count = Object.keys(wanted).length;
  if (count !== listed) console.log(`bots to keep online: ${count}`);
  listed = count;
  for (const [id, bot] of running) {
    // Saving skills encrypts the same token again; that is no reason to reconnect.
    if (wanted[id] && openToken(wanted[id], process.env.BOT_SECRET) === bot.token) continue;
    bot.stop();
    running.delete(id);
    clearTimeout(down.get(id)?.timer);
    down.delete(id);
    bad.delete(id);
    setState(id, false);
    console.log(`${id}: stopped`);
  }
  for (const [id, sealed] of Object.entries(wanted)) {
    if (running.has(id)) continue;
    try {
      const token = openToken(sealed, process.env.BOT_SECRET);
      running.set(id, { token, stop: (id === EILAT && process.env.EILAT_DATA ? runEilat : connect)(token, { log: (m) => console.log(`${id}: ${m}`), onState: (state) => {
        if (closing || (running.has(id) && running.get(id).token !== token)) return;
        const known = state === 'bad' && bad.has(id);
        setState(id, state);
        if (!known) alert(id, state);
      } }) });
    } catch (err) {
      console.error(`${id}: cannot start, ${err.message}`);
    }
  }
}

async function loop() {
  await sync().catch((err) => console.error('sync failed', err.message));
  // Blob's free plan has 10,000 reads a month; every 7 minutes uses about 6,200.
  const waitingForFirst = !running.size && Date.now() - started < 180 * MINUTE;
  setTimeout(loop, waitingForFirst ? MINUTE : 7 * MINUTE);
}

process.on('SIGTERM', () => {
  closing = true;
  for (const bot of running.values()) bot.stop();
  setTimeout(() => process.exit(0), 500);
});

console.log('presence worker started');
fetch('https://discord.com/api/v10/gateway')
  .then((res) => console.log(`discord reachable: ${res.status}`))
  .catch((err) => console.error('discord unreachable', err.cause?.message ?? err.message));
remember().catch((err) => console.error('status not read', err.message)).then(loop);
