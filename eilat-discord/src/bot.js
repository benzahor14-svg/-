import { ApplicationFlags, Client, Events, GatewayIntentBits as I, MessageFlags, REST, Routes } from 'discord.js';
import fs from 'node:fs';
import { BOT_NAME } from './config.js';
import { COMMANDS, endGiveaways, onInteraction, onJoin, onMessage, updateStats, verifyWaiting } from './features.js';
import { watchGame } from './game.js';
import { updateStatus } from './status.js';
import { data, save } from './store.js';

const env = new URL('../.env', import.meta.url).pathname;
if (fs.existsSync(env)) process.loadEnvFile(env);
const token = process.env.DISCORD_TOKEN;
if (!token) {
  console.error('חסר DISCORD_TOKEN. העתיקו את .env.example לשם .env והדביקו שם את הטוקן.');
  process.exit(1);
}

// הבוט צריך לראות חברים חדשים והודעות. מדליקים את זה לבד, בלי להיכנס לפורטל.
const rest = new REST().setToken(token);
const app = await rest.get(Routes.currentApplication());
const needed = ApplicationFlags.GatewayGuildMembersLimited | ApplicationFlags.GatewayMessageContentLimited;
const verified = ApplicationFlags.GatewayGuildMembers | ApplicationFlags.GatewayMessageContent;
if ((app.flags & needed) !== needed && (app.flags & verified) !== verified) {
  await rest.patch(Routes.currentApplication(), { body: { flags: app.flags | needed } });
}

const client = new Client({
  intents: [I.Guilds, I.GuildMembers, I.GuildMessages, I.MessageContent, I.GuildVoiceStates],
  allowedMentions: { parse: ['users'] },
});
const safe = (fn) => async (...a) => {
  try {
    await fn(...a);
  } catch (e) {
    console.error(fn.name, e);
    const i = a[0];
    if (i?.isRepliable?.() && !i.replied) {
      const body = { content: 'משהו השתבש. נסה שוב.', flags: MessageFlags.Ephemeral };
      await (i.deferred ? i.editReply({ content: body.content }) : i.reply(body)).catch(() => {});
    }
  }
};
client.on(Events.InteractionCreate, safe(onInteraction));
client.on(Events.MessageCreate, safe(onMessage));
client.on(Events.GuildMemberAdd, safe(onJoin));
client.on(Events.Error, (e) => console.error(e));

const every = (ms, fn) => {
  const run = () => client.guilds.cache.forEach((g) => safe(fn)(g));
  run();
  setInterval(run, ms);
};
client.once(Events.ClientReady, safe(async () => {
  // כשהאתר bot-er מקבל את הפקודות, הרשימה שלו קובעת
  if (!app.interactions_endpoint_url) await client.application.commands.set(COMMANDS);
  process.send?.('ready');
  // שם ותמונה: פעם אחת, כי דיסקורד מגביל כמה פעמים משנים
  const me = data('bot');
  if (!me.profile) {
    await client.user.edit({ username: BOT_NAME, avatar: new URL('../logo.png', import.meta.url).pathname })
      .then(() => { me.profile = true; save(); })
      .catch((e) => console.error('שם ותמונה:', e.message));
  }
  console.log(`${client.user.tag} מחובר ל-${client.guilds.cache.size} שרתים`);
  console.log(`קישור להוספה: https://discord.com/oauth2/authorize?client_id=${client.user.id}&scope=bot+applications.commands&permissions=8`);
  const count = watchGame(client.user);
  count();
  for (const g of client.guilds.cache.values()) await g.members.fetch();
  for (const g of client.guilds.cache.values()) await safe(verifyWaiting)(g);
  // קודם סופרים שחקנים, ואז מעדכנים את חדר הסטטוס
  const minute = async () => {
    await count();
    for (const g of client.guilds.cache.values()) await safe(updateStatus)(g);
  };
  await minute();
  setInterval(minute, 60_000);
  every(15_000, endGiveaways);
  every(600_000, updateStats);
}));
client.login(token);
