// הרצה במחשב: npm start. ב-Vercel הכניסה היא api/interactions.js.
import { existsSync } from 'node:fs';
import { Client, Events, GatewayIntentBits, OAuth2Scopes } from 'discord.js';
import { COMMANDS } from './commands.js';
import { answer } from './helper.js';
import { handleInteraction } from './interactions.js';
import { handleMusicMessage, leaveIfAlone } from './player.js';
import { REQUIRED_PERMISSIONS } from './setup.js';
import { getLearned } from './store.js';
import { ROOMS } from './template.js';
import { handleTicketMessage } from './tickets.js';

if (existsSync('.env')) process.loadEnvFile('.env');
if (!process.env.DISCORD_TOKEN) {
  console.error('חסר DISCORD_TOKEN. מעתיקים את .env.example ל-.env ומדביקים בו את הטוקן.');
  process.exit(1);
}

const client = new Client({
  intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMessages, GatewayIntentBits.MessageContent, GatewayIntentBits.GuildVoiceStates],
  allowedMentions: { parse: [], repliedUser: true },
});

client.once(Events.ClientReady, async () => {
  await client.application.commands.set(COMMANDS.map((command) => command.data));
  console.log(`✅ ${client.user.tag} מחובר ל-${client.guilds.cache.size} שרתים, עם ${COMMANDS.length} פקודות.`);
  console.log('הזמנה לשרת:', client.generateInvite({
    scopes: [OAuth2Scopes.Bot, OAuth2Scopes.ApplicationsCommands], permissions: REQUIRED_PERMISSIONS,
  }));
});
client.on(Events.InteractionCreate, handleInteraction);
client.on(Events.MessageCreate, async (message) => {
  if (message.author.bot || !message.inGuild()) return;
  try {
    if (await handleMusicMessage(message)) return;
    if (await handleTicketMessage(message)) return;
    if (message.channel.name !== ROOMS.helper && !message.mentions.users.has(client.user.id)) return;
    const text = message.content.replace(/<@!?\d+>/g, '').trim();
    if (!text) return;
    await message.reply(answer(text, await getLearned(message.guild)) ?? 'את זה אני עוד לא יודע 🤔 אפשר לנסח אחרת, או לשאול בחדר ❓・שאלות-ועזרה.');
  } catch (error) {
    console.error(error);
  }
});
client.on(Events.VoiceStateUpdate, leaveIfAlone);
client.on(Events.Error, console.error);

await client.login(process.env.DISCORD_TOKEN);
