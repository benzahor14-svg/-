import { existsSync } from 'node:fs';
import { Client, Events, GatewayIntentBits, MessageFlags, OAuth2Scopes } from 'discord.js';
import { COMMANDS } from './commands.js';
import { answer } from './helper.js';
import { REQUIRED_PERMISSIONS } from './setup.js';
import { ROOMS } from './template.js';
import { handleTicketButton, handleTicketMessage } from './tickets.js';

if (existsSync('.env')) process.loadEnvFile('.env');
if (!process.env.DISCORD_TOKEN) {
  console.error('חסר DISCORD_TOKEN. מעתיקים את .env.example ל-.env ומדביקים בו את הטוקן.');
  process.exit(1);
}

const client = new Client({
  intents: [GatewayIntentBits.Guilds, GatewayIntentBits.GuildMessages, GatewayIntentBits.MessageContent],
  allowedMentions: { parse: [], repliedUser: true },
});
const commands = new Map(COMMANDS.map((command) => [command.data.name, command]));

client.once(Events.ClientReady, async () => {
  await client.application.commands.set(COMMANDS.map((command) => command.data));
  console.log(`✅ ${client.user.tag} מחובר ל-${client.guilds.cache.size} שרתים, עם ${COMMANDS.length} פקודות.`);
  console.log('הזמנה לשרת:', client.generateInvite({
    scopes: [OAuth2Scopes.Bot, OAuth2Scopes.ApplicationsCommands], permissions: REQUIRED_PERMISSIONS,
  }));
});

client.on(Events.InteractionCreate, async (interaction) => {
  if (!interaction.inCachedGuild()) return;
  try {
    if (interaction.isChatInputCommand()) await commands.get(interaction.commandName)?.run(interaction);
    else if (interaction.isButton()) await handleTicketButton(interaction);
  } catch (error) {
    console.error(error);
    const content = '❌ משהו השתבש. אפשר לנסות שוב, ואם זה ממשיך לפנות לצוות.';
    const reply = interaction.deferred || interaction.replied
      ? interaction.followUp({ content, flags: MessageFlags.Ephemeral })
      : interaction.reply({ content, flags: MessageFlags.Ephemeral });
    await reply.catch(console.error);
  }
});

client.on(Events.MessageCreate, async (message) => {
  if (message.author.bot || !message.inGuild()) return;
  try {
    if (await handleTicketMessage(message)) return;
    const mentioned = message.mentions.users.has(client.user.id);
    if (message.channel.name !== ROOMS.helper && !mentioned) return;
    const text = message.content.replace(/<@!?\d+>/g, '').trim();
    if (!text) return;
    await message.reply(answer(text) ?? 'את זה אני עוד לא יודע 🤔 אפשר לנסח אחרת, או לשאול בחדר ❓・שאלות-ועזרה.');
  } catch (error) {
    console.error(error);
  }
});
client.on(Events.Error, console.error);

await client.login(process.env.DISCORD_TOKEN);
