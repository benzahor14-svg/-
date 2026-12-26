// כמה אנשים משחקים עכשיו ב-Eilat City, לפרופיל של הבוט
import { ActivityType } from 'discord.js';
import { GAME } from './config.js';

let universe;
// המצב האחרון שרובלוקס החזירה, לחדר הסטטוס
export const game = { playing: null, updated: null };
export async function playersNow(get = fetch) {
  if (!GAME.place) throw new Error('חסר GAME.place בקובץ src/config.js');
  if (!universe) {
    const found = await get(`https://apis.roblox.com/universes/v1/places/${GAME.place}/universe`, { signal: AbortSignal.timeout(10_000) });
    if (!found.ok) throw new Error(`roblox ${found.status}`);
    universe = (await found.json()).universeId;
    if (!universe) throw new Error('המשחק לא נמצא ברובלוקס');
  }
  const r = await get(`https://games.roblox.com/v1/games?universeIds=${universe}`, { signal: AbortSignal.timeout(10_000) });
  if (!r.ok) throw new Error(`roblox ${r.status}`);
  const found = (await r.json()).data?.[0];
  const n = found?.playing;
  if (!Number.isInteger(n)) throw new Error('המשחק לא נמצא ברובלוקס');
  Object.assign(game, { playing: n, updated: found.updated ?? null });
  return n;
}

export function presence(n) {
  const text = n === null ? '🌴 Eilat City' : n === 0 ? '🎮 אין שחקנים כרגע, בואו לשחק' : n === 1 ? '🎮 שחקן אחד במשחק עכשיו' : `🎮 ${n.toLocaleString('en')} שחקנים במשחק עכשיו`;
  return { status: 'online', activities: [{ name: text, state: text, type: ActivityType.Custom }] };
}

// מעדכן רק כשהמספר השתנה. אם רובלוקס לא עונה 5 פעמים ברצף, מפסיקים להראות מספר ישן
export function watchGame(user, get) {
  let shown, misses = 0;
  return async () => {
    let n;
    try {
      n = await playersNow(get);
      misses = 0;
    } catch (e) {
      if (++misses === 1) console.error('מספר השחקנים:', e.message);
      if (shown !== undefined && misses < 5) return;
      game.playing = null;
      n = null;
    }
    if (n === shown) return;
    shown = n;
    user.setPresence(presence(n));
  };
}
