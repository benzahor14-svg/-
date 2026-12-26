// Always-on worker: keeps every bot listed in online.json connected.
import { get, put } from '@vercel/blob';
import { connect } from './gateway.js';
import { EILAT, runEilat } from './eilat.js';
import { openToken } from './open.js';

const MINUTE = 60_000;
const running = new Map();
const started = Date.now();
let listed = null;
const online = new Set();
let saving;

// Tells the site which bots are really connected. Refreshed hourly, so the
// site can tell when this worker itself has stopped.
function saveStatus() {
  clearTimeout(saving);
  saving = setTimeout(() => put('status.json', JSON.stringify({ at: Date.now(), online: [...online] }), { access: 'private', contentType: 'application/json', allowOverwrite: true })
    .catch((err) => console.error('status not saved', err.message)), 1000);
}
setInterval(saveStatus, 60 * MINUTE);

function setState(id, on) {
  if (online.has(id) === on) return;
  if (on) online.add(id); else online.delete(id);
  saveStatus();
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
    setState(id, false);
    console.log(`${id}: stopped`);
  }
  for (const [id, sealed] of Object.entries(wanted)) {
    if (running.has(id)) continue;
    try {
      const token = openToken(sealed, process.env.BOT_SECRET);
      running.set(id, { token, stop: (id === EILAT && process.env.EILAT_DATA ? runEilat : connect)(token, { log: (m) => console.log(`${id}: ${m}`), onState: (on) => setState(id, on) }) });
    } catch (err) {
      console.error(`${id}: cannot start, ${err.message}`);
    }
  }
}

async function loop() {
  await sync().catch((err) => console.error('sync failed', err.message));
  // Blob's free plan has 10,000 reads a month; every 5 minutes uses about 8,900.
  const waitingForFirst = !running.size && Date.now() - started < 180 * MINUTE;
  setTimeout(loop, waitingForFirst ? MINUTE : 5 * MINUTE);
}

process.on('SIGTERM', () => {
  for (const bot of running.values()) bot.stop();
  setTimeout(() => process.exit(0), 500);
});

console.log('presence worker started');
fetch('https://discord.com/api/v10/gateway')
  .then((res) => console.log(`discord reachable: ${res.status}`))
  .catch((err) => console.error('discord unreachable', err.cause?.message ?? err.message));
loop();
