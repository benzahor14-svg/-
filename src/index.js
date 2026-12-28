import { existsSync } from 'node:fs';
import {
  Client, Events, GatewayIntentBits, InteractionContextType, MessageFlags, OAuth2Scopes,
  PermissionFlagsBits, SlashCommandBuilder,
} from 'discord.js';
import { REQUIRED_PERMISSIONS, setupGuild } from './setup.js';

if (existsSync('.env')) process.loadEnvFile('.env');
if (!process.env.DISCORD_TOKEN) {
  console.error('חסר DISCORD_TOKEN. מעתיקים את .env.example ל-.env ומדביקים בו את הטוקן.');
  process.exit(1);
}

const command = new SlashCommandBuilder()
  .setName('הקמה')
  .setDescription('יוצר את הרולים והחדרים ומשנה את שם השרת לרובלוקס ישראל 🇮🇱')
  .setDefaultMemberPermissions(PermissionFlagsBits.Administrator)
  .setContexts(InteractionContextType.Guild);

const client = new Client({ intents: [GatewayIntentBits.Guilds] });
const running = new Set();

client.once(Events.ClientReady, async () => {
  await client.application.commands.set([command]);
  console.log(`✅ ${client.user.tag} מחובר ל-${client.guilds.cache.size} שרתים. הפקודה: /הקמה`);
  console.log('הזמנה לשרת:', client.generateInvite({
    scopes: [OAuth2Scopes.Bot, OAuth2Scopes.ApplicationsCommands],
    permissions: REQUIRED_PERMISSIONS,
  }));
});

async function handleSetup(interaction) {
  const { guild } = interaction;
  const refuse = (content) => interaction.reply({ content, flags: MessageFlags.Ephemeral });

  if (!guild) return refuse('❌ צריך להזמין את הבוט עצמו לשרת.');
  if (!interaction.memberPermissions.has(PermissionFlagsBits.Administrator)) {
    return refuse('❌ רק אדמין יכול להשתמש בפקודה.');
  }
  if (running.has(guild.id)) return refuse('⏳ ההקמה כבר רצה.');

  running.add(guild.id);
  try {
    await interaction.deferReply({ flags: MessageFlags.Ephemeral });
    const me = await guild.members.fetchMe();
    const missing = me.permissions.missing(REQUIRED_PERMISSIONS);
    if (missing.length) {
      await interaction.editReply(`❌ חסרות לבוט הרשאות: ${missing.join(', ')}`);
      return;
    }
    const result = await setupGuild(guild, (message) => interaction.editReply(message));
    await interaction.editReply([
      '✅ השרת מוכן!',
      `🎭 רולים חדשים: ${result.roles}`,
      `💬 חדרים וקטגוריות חדשים: ${result.channels}`,
      `⏭️ כבר היו קיימים: ${result.skipped}`,
      result.renamed ? '🏷️ שם השרת עודכן' : '🏷️ שם השרת כבר היה נכון',
    ].join('\n'));
  } catch (error) {
    console.error(error);
    if (interaction.deferred) {
      await interaction.editReply(`❌ ההקמה נעצרה באמצע: ${error.message}\nאחרי התיקון אפשר להריץ שוב, והבוט ישלים רק את מה שחסר.`);
    }
  } finally {
    running.delete(guild.id);
  }
}

client.on(Events.InteractionCreate, (interaction) => {
  if (interaction.isChatInputCommand() && interaction.commandName === command.name) {
    handleSetup(interaction).catch(console.error);
  }
});
client.on(Events.Error, console.error);

await client.login(process.env.DISCORD_TOKEN);
