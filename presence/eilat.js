// Eilat City runs its full bot here (verification, welcome, protection, player
// count) instead of the bare connection. Buttons and commands go to the site.
import { fork } from 'node:child_process';
import fs from 'node:fs';

export const EILAT = '1586097423913324778';
const DATA = '/tmp/eilat.json';

const checkToken = async (token) => (await fetch('https://discord.com/api/v10/users/@me', { headers: { Authorization: `Bot ${token}` } })).status !== 401;

export function runEilat(token, { log = console.log, onState = () => {}, script = new URL('./eilat/src/bot.js', import.meta.url), retryMs = 10_000, tokenWorks = checkToken } = {}) {
  let child, retry, stopped = false, failures = 0;
  const start = () => {
    if (!fs.existsSync(DATA)) fs.writeFileSync(DATA, process.env.EILAT_DATA);
    child = fork(script, { env: { PATH: process.env.PATH, DISCORD_TOKEN: token, DATA_FILE: DATA } });
    child.on('message', (m) => {
      if (m !== 'ready') return;
      failures = 0;
      onState(true);
      log('eilat bot ready');
    });
    child.on('exit', async (code) => {
      if (stopped) return;
      onState(false);
      // A reset token never comes back; wait for a new one from the site.
      if (!await tokenWorks(token).catch(() => true)) { onState('bad'); return log('eilat bot stopped, its token was reset'); }
      if (stopped) return;
      const wait = Math.min(retryMs * 2 ** failures++, 600_000);
      log(`eilat bot stopped (${code}), retrying in ${wait}ms`);
      retry = setTimeout(start, wait);
    });
  };
  start();
  return () => {
    stopped = true;
    clearTimeout(retry);
    child.kill();
  };
}
