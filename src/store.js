import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';

// אזהרות ותשובות שנלמדו נשמרות בקובץ מקומי.
const FILE = process.env.DATA_FILE ?? 'data/store.json';
let data = { warnings: {}, learned: [] };
try {
  data = { ...data, ...JSON.parse(readFileSync(FILE, 'utf8')) };
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}

function save() {
  mkdirSync(FILE.replace(/[^/\\]*$/, '') || '.', { recursive: true });
  writeFileSync(`${FILE}.tmp`, JSON.stringify(data, null, 2));
  renameSync(`${FILE}.tmp`, FILE);
}

export const getWarnings = (guildId, userId) => data.warnings[`${guildId}:${userId}`] ?? [];
export function addWarning(guildId, userId, warning) {
  const list = (data.warnings[`${guildId}:${userId}`] ??= []);
  list.push(warning);
  save();
  return list.length;
}
export function clearWarnings(guildId, userId) {
  delete data.warnings[`${guildId}:${userId}`];
  save();
}
export const getLearned = () => data.learned;
export function learn(question, answer) {
  data.learned = [...data.learned.filter((x) => x.question !== question), { question, answer }];
  save();
}
export function forget(question) {
  const before = data.learned.length;
  data.learned = data.learned.filter((x) => x.question !== question);
  save();
  return data.learned.length < before;
}
