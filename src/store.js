// אזהרות ותשובות שנלמדו נשמרות כהודעות של הבוט בחדר נסתר, כך שהן נשמרות גם ב-Vercel.
import { ROOMS } from './template.js';

function dataRoom(guild) {
  const room = guild.channels.cache.find((c) => c.name === ROOMS.data);
  if (!room) throw new Error(`החדר ${ROOMS.data} חסר. מריצים npm run setup.`);
  return room;
}

async function records(guild, type) {
  const room = dataRoom(guild);
  const found = [];
  let before;
  for (let page = 0; page < 10; page++) {
    const batch = await room.messages.fetch({ limit: 100, before, cache: false });
    for (const message of batch.values()) {
      if (message.author.id !== guild.client.user.id) continue;
      try {
        const data = JSON.parse(message.content);
        if (data.type === type) found.push({ ...data, at: message.createdTimestamp, message });
      } catch { /* הודעה שאינה רשומה */ }
    }
    if (batch.size < 100) break;
    before = batch.last().id;
  }
  return found.reverse();
}
const add = (guild, data) => dataRoom(guild).send({ content: JSON.stringify(data), allowedMentions: { parse: [] } });

export const getWarnings = async (guild, userId) =>
  (await records(guild, 'warning')).filter((w) => w.user === userId);
export async function addWarning(guild, userId, { reason, by }) {
  const count = (await getWarnings(guild, userId)).length + 1;
  await add(guild, { type: 'warning', user: userId, reason, by });
  return count;
}
export async function clearWarnings(guild, userId) {
  for (const { message } of await getWarnings(guild, userId)) await message.delete();
}
export const getLearned = (guild) => records(guild, 'learned');
export async function forget(guild, question) {
  const matches = (await getLearned(guild)).filter((x) => x.question === question);
  for (const { message } of matches) await message.delete();
  return matches.length > 0;
}
export async function learn(guild, question, answer) {
  await forget(guild, question);
  await add(guild, { type: 'learned', question, answer });
}
