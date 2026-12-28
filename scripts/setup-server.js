// הקמה חד-פעמית דרך ה-API: npm run setup -- <מזהה שרת>. יוצר רק מה שחסר, ולא מוחק כלום.
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { Client, ClientUser, Routes } from 'discord.js';
import { EnvHttpProxyAgent } from 'undici';
import { COMMANDS } from '../src/commands.js';
import { BOT_DESCRIPTION, publishContent } from '../src/content.js';
import { REQUIRED_PERMISSIONS, setupGuild } from '../src/setup.js';

const guildId = process.argv[2];
if (!guildId) throw new Error('חסר מזהה שרת');
if (existsSync('.env')) process.loadEnvFile('.env');

const client = new Client({ intents: [] });
if (process.env.HTTPS_PROXY) client.rest.setAgent(new EnvHttpProxyAgent());
client.rest.setToken(process.env.DISCORD_TOKEN);
client.user = new ClientUser(client, await client.rest.get(Routes.user('@me')));

const guild = await client.guilds.fetch(guildId);
await guild.roles.fetch();
const missing = (await guild.members.fetchMe()).permissions.missing(REQUIRED_PERMISSIONS);
if (missing.length) throw new Error(`חסרות לבוט הרשאות: ${missing.join(', ')}`);

console.log(await setupGuild(guild, console.log));
await publishContent(guild, console.log);
await client.rest.patch(Routes.currentApplication(), { body: { description: BOT_DESCRIPTION } });
console.log('📝 תיאור הבוט עודכן');
await client.rest.put(Routes.applicationCommands(client.user.id), { body: COMMANDS.map((command) => command.data.toJSON()) });
console.log(`⌨️ ${COMMANDS.length} פקודות נרשמו`);

const asset = (file) => fileURLToPath(new URL(`../assets/${file}`, import.meta.url));
const { stickers, emojis } = JSON.parse(readFileSync(asset('assets.json'), 'utf8'));
const currentStickers = await guild.stickers.fetch();
for (const { file, name, tags, description } of stickers) {
  if (currentStickers.some((s) => s.name === name)) continue;
  await guild.stickers.create({ file: asset(file), name, tags, description });
  console.log(`🩷 מדבקה: ${name}`);
}
const currentEmojis = await guild.emojis.fetch();
for (const { file, name } of emojis) {
  if (currentEmojis.some((e) => e.name === name)) continue;
  await guild.emojis.create({ attachment: asset(file), name });
  console.log(`✨ אימוג'י: ${name}`);
}
process.exit(0);
