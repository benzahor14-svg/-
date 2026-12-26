// שמירה פשוטה לקובץ, כדי שהגרלות, וטיקטים יישארו אחרי הפעלה מחדש
import fs from 'node:fs';

const file = process.env.DATA_FILE || new URL('../data.json', import.meta.url).pathname;
let all = {};
if (fs.existsSync(file)) all = JSON.parse(fs.readFileSync(file, 'utf8'));

export function data(guildId) {
  return (all[guildId] ??= { channels: {}, roles: {}, posts: {}, tickets: {}, ticketCount: 0, giveaways: {}, accounts: {}, gifts: {} });
}
export function save() {
  fs.writeFileSync(file + '.tmp', JSON.stringify(all));
  fs.renameSync(file + '.tmp', file);
}
