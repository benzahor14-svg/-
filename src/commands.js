import {
  EmbedBuilder, InteractionContextType, MessageFlags, PermissionFlagsBits as P, SlashCommandBuilder,
} from 'discord.js';
import { askAi } from './ai.js';
import { answer, isHarmful } from './helper.js';
import { playMusic } from './music.js';
import { addWarning, clearWarnings, forget, getLearned, getWarnings, learn } from './store.js';
import { closeTicket } from './tickets.js';

const COLOR = 0x3498db;
const privately = (content) => ({ content, flags: MessageFlags.Ephemeral });
const embed = (title) => new EmbedBuilder().setColor(COLOR).setTitle(title);

const target = (o) => o.setName('חבר').setDescription('על מי').setRequired(true);
const reason = (o) => o.setName('סיבה').setDescription('למה').setMaxLength(300);

const command = (name, description, run, { permission, options = (b) => b } = {}) => {
  const data = options(new SlashCommandBuilder().setName(name).setDescription(description)
    .setContexts(InteractionContextType.Guild));
  if (permission) data.setDefaultMemberPermissions(permission);
  return { data, run, staff: Boolean(permission) };
};

/** מחזיר חבר שמותר לפעול נגדו, או עונה למה לא. */
async function punishable(interaction, ability) {
  const member = interaction.options.getMember('חבר');
  const { guild, member: actor } = interaction;
  let problem;
  if (!member) problem = 'החבר לא נמצא בשרת.';
  else if (member.id === actor.id) problem = 'אי אפשר לעשות את זה לעצמך.';
  else if (member.id === guild.ownerId
    || (actor.id !== guild.ownerId && actor.roles.highest.comparePositionTo(member.roles.highest) <= 0)) {
    problem = 'לחבר הזה יש רול גבוה או שווה לשלך.';
  } else if (ability && !member[ability]) problem = 'הרול שלי נמוך מדי בשביל זה.';
  if (!problem) return member;
  await interaction.reply(privately(`❌ ${problem}`));
  return null;
}
const why = (interaction) => interaction.options.getString('סיבה') ?? 'לא צוינה סיבה';
const audit = (interaction) => `${interaction.user.tag}: ${why(interaction)}`;

async function setLock(interaction, locked) {
  const { channel, guild } = interaction;
  if (!channel.permissionOverwrites) return interaction.reply(privately('❌ אי אפשר לנעול כאן.'));
  await channel.permissionOverwrites.edit(guild.members.me, { SendMessages: true });
  await channel.permissionOverwrites.edit(guild.roles.everyone, { SendMessages: locked ? false : null });
  return interaction.reply(locked ? '🔒 החדר ננעל.' : '🔓 החדר נפתח.');
}

export async function askBlocky(guild, question) {
  const known = answer(question, await getLearned(guild));
  const reply = known ?? (isHarmful(question) ? null : (await askAi(question))?.replace(/^REFUSE.*/s, 'בזה אני לא יכול לעזור.').slice(0, 1500));
  return `**${question.replace(/\s+/g, ' ')}**\n${reply ?? 'את זה אני עוד לא יודע 🤔 אפשר לנסח אחרת, או לשאול בחדר ❓・שאלות-ועזרה.'}`;
}

export const COMMANDS = [
  // ---- צוות ----
  command('אזהרה', 'נותן אזהרה לחבר', async (i) => {
    const member = await punishable(i);
    if (!member) return;
    await i.deferReply();
    const count = await addWarning(i.guild, member.id, { reason: why(i), by: i.user.tag });
    await i.editReply({ content: `⚠️ ${member} קיבל/ה אזהרה מספר ${count}. סיבה: ${why(i)}`, allowedMentions: { users: [member.id] } });
  }, { permission: P.ModerateMembers, options: (b) => b.addUserOption(target).addStringOption(reason) }),

  command('אזהרות', 'מציג או מנקה אזהרות של חבר', async (i) => {
    const user = i.options.getUser('חבר');
    await i.deferReply({ flags: MessageFlags.Ephemeral });
    if (i.options.getBoolean('ניקוי')) {
      await clearWarnings(i.guild, user.id);
      return i.editReply(`🧹 האזהרות של ${user} נמחקו.`);
    }
    const list = await getWarnings(i.guild, user.id);
    return i.editReply(list.length
      ? `⚠️ ל-${user} יש ${list.length} אזהרות. האחרונות:\n${list.slice(-5).map((w) => `• <t:${Math.floor(w.at / 1000)}:d> ${w.reason} (${w.by})`).join('\n')}`.slice(0, 2000)
      : `✅ ל-${user} אין אזהרות.`);
  }, { permission: P.ModerateMembers, options: (b) => b.addUserOption(target)
    .addBooleanOption((o) => o.setName('ניקוי').setDescription('למחוק את כל האזהרות')) }),

  command('השתקה', 'משתיק חבר לזמן מוגבל', async (i) => {
    const member = await punishable(i, 'moderatable');
    if (!member) return;
    const minutes = i.options.getInteger('דקות');
    await member.timeout(minutes * 60_000, audit(i));
    await i.reply(`🔇 ${member} בהשתקה ל-${minutes} דקות. סיבה: ${why(i)}`);
  }, { permission: P.ModerateMembers, options: (b) => b.addUserOption(target)
    .addIntegerOption((o) => o.setName('דקות').setDescription('כמה דקות (עד 28 ימים)').setMinValue(1).setMaxValue(40320).setRequired(true))
    .addStringOption(reason) }),

  command('ביטול-השתקה', 'מבטל השתקה', async (i) => {
    const member = await punishable(i, 'moderatable');
    if (!member) return;
    await member.timeout(null, audit(i));
    await i.reply(`🔊 ההשתקה של ${member} בוטלה.`);
  }, { permission: P.ModerateMembers, options: (b) => b.addUserOption(target) }),

  command('הרחקה', 'מוציא חבר מהשרת (אפשר לחזור עם הזמנה)', async (i) => {
    const member = await punishable(i, 'kickable');
    if (!member) return;
    await member.kick(audit(i));
    await i.reply(`👢 ${member.user.tag} הורחק/ה. סיבה: ${why(i)}`);
  }, { permission: P.KickMembers, options: (b) => b.addUserOption(target).addStringOption(reason) }),

  command('באן', 'חוסם חבר מהשרת', async (i) => {
    const member = await punishable(i, 'bannable');
    if (!member) return;
    await member.ban({ reason: audit(i) });
    await i.reply(`🔨 ${member.user.tag} נחסם/ה. סיבה: ${why(i)}`);
  }, { permission: P.BanMembers, options: (b) => b.addUserOption(target).addStringOption(reason) }),

  command('ביטול-באן', 'מבטל חסימה', async (i) => {
    const id = i.options.getString('מזהה');
    if (!/^\d{17,20}$/.test(id)) return i.reply(privately('❌ צריך מזהה משתמש (מספר).'));
    try {
      await i.guild.bans.remove(id, i.user.tag);
    } catch (error) {
      if (error.code === 10026) return i.reply(privately('❌ המשתמש הזה לא חסום.'));
      throw error;
    }
    return i.reply(`✅ החסימה של ${id} בוטלה.`);
  }, { permission: P.BanMembers, options: (b) => b
    .addStringOption((o) => o.setName('מזהה').setDescription('מזהה המשתמש').setRequired(true)) }),

  command('ניקוי', 'מוחק הודעות אחרונות בחדר', async (i) => {
    await i.deferReply({ flags: MessageFlags.Ephemeral });
    const deleted = await i.channel.bulkDelete(i.options.getInteger('כמות'), true);
    await i.editReply(`🧹 נמחקו ${deleted.size} הודעות. הודעות בנות יותר משבועיים אי אפשר למחוק ככה.`);
  }, { permission: P.ManageMessages, options: (b) => b
    .addIntegerOption((o) => o.setName('כמות').setDescription('1 עד 100').setMinValue(1).setMaxValue(100).setRequired(true)) }),

  command('נעילה', 'נועל את החדר לכתיבה', (i) => setLock(i, true), { permission: P.ManageChannels }),
  command('פתיחה', 'פותח חדר נעול', (i) => setLock(i, false), { permission: P.ManageChannels }),

  command('הכרזה', 'שולח הודעה מעוצבת בחדר', async (i) => {
    await i.channel.send({ embeds: [embed(i.options.getString('כותרת')).setDescription(i.options.getString('תוכן').replace(/\\n/g, '\n'))] });
    await i.reply(privately('✅ נשלח.'));
  }, { permission: P.MentionEveryone, options: (b) => b
    .addStringOption((o) => o.setName('כותרת').setDescription('כותרת').setMaxLength(256).setRequired(true))
    .addStringOption((o) => o.setName('תוכן').setDescription('התוכן. שורה חדשה: \\n').setMaxLength(4000).setRequired(true)) }),

  command('למד', 'מלמד את בלוקי תשובה חדשה', async (i) => {
    const question = i.options.getString('שאלה');
    await i.deferReply({ flags: MessageFlags.Ephemeral });
    await learn(i.guild, question, i.options.getString('תשובה'));
    await i.editReply(`🧠 למדתי לענות על: ${question}`);
  }, { permission: P.ManageChannels, options: (b) => b
    .addStringOption((o) => o.setName('שאלה').setDescription('מה שואלים').setMaxLength(200).setRequired(true))
    .addStringOption((o) => o.setName('תשובה').setDescription('מה לענות').setMaxLength(800).setRequired(true)) }),

  command('שכח', 'מוחק תשובה שבלוקי למד', async (i) => {
    const question = i.options.getString('שאלה');
    await i.deferReply({ flags: MessageFlags.Ephemeral });
    await i.editReply(await forget(i.guild, question) ? '🗑️ נמחק.' : '❌ לא מצאתי שאלה כזאת. צריך לכתוב אותה בדיוק כמו שנלמדה.');
  }, { permission: P.ManageChannels, options: (b) => b
    .addStringOption((o) => o.setName('שאלה').setDescription('השאלה המדויקת').setRequired(true)) }),

  // ---- לכולם ----
  command('עזרה', 'רשימת הפקודות', async (i) => {
    const list = (staff) => COMMANDS.filter((c) => c.staff === staff
      && (!staff || i.memberPermissions.has(c.data.default_member_permissions)))
      .map((c) => `\`/${c.data.name}\` ${c.data.description}`).join('\n');
    const help = embed('📖 הפקודות של בלוקי').addFields({ name: 'לכולם', value: list(false) });
    if (list(true)) help.addFields({ name: 'לצוות', value: list(true).slice(0, 1024) });
    await i.reply({ embeds: [help], flags: MessageFlags.Ephemeral });
  }),
  command('שאלה', 'שואלים את בלוקי שאלה', async (i) => {
    const question = i.options.getString('שאלה');
    await i.deferReply();
    await i.editReply(await askBlocky(i.guild, question));
  }, { options: (b) => b.addStringOption((o) => o.setName('שאלה').setDescription('מה רוצים לדעת').setMaxLength(300).setRequired(true)) }),
  command('מוזיקה', 'מוצא שיר ביוטיוב ופותח האזנה ביחד', playMusic,
    { options: (b) => b.addStringOption((o) => o.setName('שיר').setDescription('שם השיר או קישור מיוטיוב').setMaxLength(100).setRequired(true)) }),
  command('סגור', 'סוגר את הטיקט שנמצאים בו', (i) => closeTicket(i)),
  command('פינג', 'בודק שהבוט עובד', (i) => i.reply('🏓 פונג! אני עובד.')),
  command('שרת', 'מידע על השרת', (i) => i.reply({ embeds: [embed(i.guild.name).setThumbnail(i.guild.iconURL()).addFields(
    { name: 'חברים', value: String(i.guild.memberCount ?? i.guild.approximateMemberCount), inline: true },
    { name: 'חדרים', value: String(i.guild.channels.cache.size), inline: true },
    { name: 'רולים', value: String(i.guild.roles.cache.size), inline: true },
    { name: 'נוצר', value: `<t:${Math.floor(i.guild.createdTimestamp / 1000)}:D>`, inline: true },
  )] })),
  command('משתמש', 'מידע על חבר בשרת', (i) => {
    const user = i.options.getUser('חבר') ?? i.user;
    const member = i.options.getUser('חבר') ? i.options.getMember('חבר') : i.member;
    const info = embed(user.displayName).setThumbnail(user.displayAvatarURL())
      .addFields({ name: 'נרשם לדיסקורד', value: `<t:${Math.floor(user.createdTimestamp / 1000)}:D>`, inline: true });
    if (member?.joinedTimestamp) {
      const roles = member.roles.cache.filter((r) => r.id !== i.guildId);
      info.addFields({ name: 'הצטרף לשרת', value: `<t:${Math.floor(member.joinedTimestamp / 1000)}:D>`, inline: true },
        { name: 'רולים', value: [...roles.values()].slice(0, 30).join(' ') || 'אין' });
    }
    return i.reply({ embeds: [info] });
  }, { options: (b) => b.addUserOption((o) => o.setName('חבר').setDescription('על מי')) }),
  command('אווטאר', 'מציג תמונת פרופיל', (i) => {
    const user = i.options.getUser('חבר') ?? i.user;
    return i.reply({ embeds: [embed(user.displayName).setImage(user.displayAvatarURL({ size: 512 }))] });
  }, { options: (b) => b.addUserOption((o) => o.setName('חבר').setDescription('של מי')) }),
  command('קובייה', 'מטיל קובייה', (i) => {
    const sides = i.options.getInteger('צדדים') ?? 6;
    return i.reply(`🎲 יצא ${1 + Math.floor(Math.random() * sides)} (מתוך ${sides})`);
  }, { options: (b) => b.addIntegerOption((o) => o.setName('צדדים').setDescription('ברירת מחדל 6').setMinValue(2).setMaxValue(1000)) }),
  command('מטבע', 'עץ או פלי', (i) => i.reply(Math.random() < 0.5 ? '🪙 עץ!' : '🪙 פלי!')),
  command('סקר', 'פותח סקר ל-24 שעות', (i) => {
    const answers = [1, 2, 3, 4].map((n) => i.options.getString(`תשובה${n}`)).filter(Boolean).map((text) => ({ text }));
    return i.reply({ poll: { question: { text: i.options.getString('שאלה') }, answers, duration: 24, allowMultiselect: false } });
  }, { options: (b) => {
    b.addStringOption((o) => o.setName('שאלה').setDescription('השאלה').setMaxLength(300).setRequired(true));
    for (const n of [1, 2, 3, 4]) b.addStringOption((o) => o.setName(`תשובה${n}`).setDescription(`תשובה ${n}`).setMaxLength(55).setRequired(n < 3));
    return b;
  } }),
];
