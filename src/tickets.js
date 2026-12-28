import {
  ActionRowBuilder, AttachmentBuilder, ButtonBuilder, ButtonStyle, ChannelType, EmbedBuilder,
  MessageFlags, ModalBuilder, OverwriteType, PermissionFlagsBits as P, TextInputBuilder, TextInputStyle,
} from 'discord.js';
import { buildGame, recognizesGame } from './builder/game.js';
import { buildSite, recognizesSite } from './builder/site.js';
import { answer, isCloseRequest, isHarmful } from './helper.js';
import { BUYER_ROLE, BUYERS_CATEGORY, MANAGER_ROLES, ROLES, ROOMS, SHOP_CATEGORY } from './template.js';

const COLOR = 0xffb300;
const button = (id, label, style = ButtonStyle.Primary) =>
  new ButtonBuilder().setCustomId(id).setLabel(label).setStyle(style);
const row = (...buttons) => new ActionRowBuilder().addComponents(buttons);
const listButton = () => button('ticket:list', '📝 שליחת רשימה', ButtonStyle.Success);
const closeButton = () => button('ticket:close', '🔒 סגירת הטיקט', ButtonStyle.Secondary);

export const shopPanel = () => row(button('open:buy', '🛒 פתיחת טיקט קנייה', ButtonStyle.Success));
export const buyerPanel = () => row(button('open:game', '🎮 בניית משחק'), button('open:site', '🌐 בניית אתר'));

export const helperPanel = () => row(button('ask:open', '💬 שואלים את בלוקי'));

export const modal = (id, title, label, options = {}) => new ModalBuilder().setCustomId(id).setTitle(title)
  .addComponents(new ActionRowBuilder().addComponents(new TextInputBuilder().setCustomId('text').setLabel(label)
    .setStyle(options.style ?? TextInputStyle.Paragraph).setMaxLength(options.max ?? 2000)
    .setPlaceholder(options.placeholder ?? '').setRequired(true)));

const KINDS = {
  buy: { prefix: 'קנייה', category: SHOP_CATEGORY },
  game: { prefix: 'משחק', category: BUYERS_CATEGORY, buyersOnly: true },
  site: { prefix: 'אתר', category: BUYERS_CATEGORY, buyersOnly: true },
};

const INTRO = {
  buy: 'כאן קונים את הרול **🛒 קנו** ב-**15 ₪**. הוא פותח גם בניית משחקים וגם בניית אתרים.\n\n'
    + '1. כותבים איך רוצים לשלם: **קשקש** או **PayBox Young**.\n'
    + '2. מחכים שמנהל ישלח כאן את פרטי התשלום. לא משלמים למי שפונה בפרטי.\n'
    + '3. אחרי התשלום שולחים כאן צילום אישור, ומנהל מאשר.\n\n'
    + 'מתחת לגיל 18? צריך אישור מהורה לפני שמשלמים. לא שולחים כאן סיסמאות או מספרי כרטיס.',
  game: 'לוחצים על **📝 שליחת רשימה**, כותבים מה רוצים, ואני שולח קובץ להורדה. לדוגמה:\n'
    + '```\nשם: אובי הקשת\nאובי 20 שלבים\nקפיצה כפולה\nחנות\nשמירה\nכחול\n```\n'
    + '**סוגי משחקים:** אובי, טייקון, סימולטור, הישרדות, איסוף מטבעות\n'
    + '**תוספות:** קפיצה כפולה, ריצה, חנות, חיית מחמד, מתנה יומית, שמירה, יום ולילה, מוזיקה, טרמפולינות, מטבעות\n\n'
    + 'פותחים את הקובץ ב-Roblox Studio דרך File ← Open from File.',
  site: 'לוחצים על **📝 שליחת רשימה**, כותבים מה רוצים, ואני שולח אתר להורדה. לדוגמה:\n'
    + '```\nשם: מספרת רון\nסוג: עסק\nצבע: ירוק\nעלינו: מספרה שכונתית\nמחירים: תספורת - 60, צבע - 150\nטלפון: 050-0000000\n```\n'
    + '**סוגים:** עסק, חנות, גיימינג, תיק עבודות, אירוע\n'
    + 'כל שורה בצורה `כותרת: תוכן` הופכת לחלק באתר, ופסיקים יוצרים כרטיסים. לא כותבים פרטים אישיים שלא רוצים לפרסם.',
};

const parseTopic = (channel) => channel?.topic?.match(/^ticket:(buy|game|site):(\d+)$/);
const hasRole = (member, names) => member.roles.cache.some((r) => names.includes(r.name));
const isManager = (member) => member.permissions.has(P.Administrator) || hasRole(member, MANAGER_ROLES);
const isStaff = (member) => isManager(member) || hasRole(member, ROLES.filter((r) => r.staff).map((r) => r.name));
const privately = (content) => ({ content, flags: MessageFlags.Ephemeral });

const busy = new Set();
const closing = new Set();

async function open(interaction, kind) {
  const { guild, member, user } = interaction;
  const { prefix, category, buyersOnly } = KINDS[kind];
  const shop = guild.channels.cache.find((c) => c.name === ROOMS.shop);
  if (buyersOnly && !hasRole(member, [BUYER_ROLE])) {
    return interaction.reply(privately(`❌ צריך את הרול ${BUYER_ROLE} כדי לפתוח טיקט כזה. קונים אותו ב-${shop ?? ROOMS.shop}.`));
  }
  if (kind === 'buy' && hasRole(member, [BUYER_ROLE])) {
    const room = guild.channels.cache.find((c) => c.name === ROOMS.buyers);
    return interaction.reply(privately(`✅ כבר יש לך את הרול. בונים פרויקט ב-${room ?? ROOMS.buyers}.`));
  }
  const topic = `ticket:${kind}:${user.id}`;
  const parent = guild.channels.cache.find((c) => c.type === ChannelType.GuildCategory && c.name === category);
  if (!parent) return interaction.reply(privately('⏳ יש עומס כרגע. אפשר לנסות שוב בעוד דקה.'));
  // הרשימה השמורה יכולה להיות ישנה, לכן בודקים שהטיקט באמת עוד קיים.
  const known = guild.channels.cache.find((c) => c.topic === topic);
  const existing = known && await guild.channels.fetch(known.id, { force: true }).catch((error) => {
    if (error.code !== 10003) throw error;
    guild.channels.cache.delete(known.id);
  });
  if (existing) return interaction.reply(privately(`כבר יש לך טיקט פתוח: ${existing}`));
  if (busy.has(topic)) return interaction.reply(privately('⏳ הטיקט כבר נפתח.'));

  busy.add(topic);
  try {
    await interaction.deferReply({ flags: MessageFlags.Ephemeral });
    const allow = [P.ViewChannel, P.SendMessages, P.ReadMessageHistory, P.AttachFiles];
    const staff = ROLES.filter((r) => r.staff)
      .map(({ name }) => guild.roles.cache.find((r) => r.name === name)).filter(Boolean);
    const channel = await guild.channels.create({
      name: `${prefix}-${user.username}`, topic, type: ChannelType.GuildText,
      parent,
      permissionOverwrites: [
        { id: guild.id, type: OverwriteType.Role, deny: [P.ViewChannel] },
        { id: user.id, type: OverwriteType.Member, allow },
        { id: guild.members.me.id, type: OverwriteType.Member, allow },
        ...staff.map((role) => ({ id: role.id, type: OverwriteType.Role, allow })),
      ],
    });
    const managers = kind === 'buy' ? staff.filter((r) => MANAGER_ROLES.includes(r.name)) : [];
    await channel.send({
      content: [user, ...managers].join(' '),
      allowedMentions: { users: [user.id], roles: managers.map((r) => r.id) },
      embeds: [new EmbedBuilder().setColor(COLOR).setTitle(`🎫 ${prefix}`).setDescription(INTRO[kind])],
      components: [kind === 'buy' ? row(button('ticket:approve', '✅ אישור תשלום (מנהלים)', ButtonStyle.Success), closeButton()) : row(listButton(), closeButton())],
    });
    await interaction.editReply(`✅ הטיקט נפתח: ${channel}`);
  } finally {
    busy.delete(topic);
  }
}

async function approve(interaction) {
  const { guild, channel, member } = interaction;
  const ticket = parseTopic(channel);
  if (ticket?.[1] !== 'buy') return interaction.reply(privately('❌ זה לא טיקט קנייה.'));
  if (!isManager(member)) return interaction.reply(privately('❌ רק מנהל יכול לאשר תשלום.'));
  await interaction.deferReply();
  const buyer = await guild.members.fetch(ticket[2]).catch(() => null);
  const role = guild.roles.cache.find((r) => r.name === BUYER_ROLE);
  if (!buyer || !role) return interaction.editReply('❌ הקונה או הרול לא נמצאו בשרת.');
  if (buyer.roles.cache.has(role.id)) return interaction.editReply('הקנייה כבר אושרה.');
  await buyer.roles.add(role, `תשלום אושר על ידי ${interaction.user.tag}`);
  const room = guild.channels.cache.find((c) => c.name === ROOMS.buyers);
  await interaction.editReply({
    content: `🎉 ${buyer}, התשלום אושר וקיבלת את הרול ${BUYER_ROLE}! בונים משחק או אתר ב-${room ?? ROOMS.buyers}.`,
    allowedMentions: { users: [buyer.id] },
  });
  await guild.channels.cache.find((c) => c.name === ROOMS.log)
    ?.send(`🧾 ${buyer} (${buyer.user.tag}) | 15 ₪ | אושר על ידי ${interaction.user} | <t:${Math.floor(Date.now() / 1000)}:f>`);
}

async function close(channel, say) {
  if (closing.has(channel.id)) return;
  closing.add(channel.id);
  await say('🔒 הטיקט נסגר ויימחק בעוד 10 שניות. אם יש קובץ, זה הזמן להוריד אותו.');
  // ממתינים כאן, כדי שב-Vercel הפונקציה לא תיעצר לפני המחיקה.
  await new Promise((resolve) => { setTimeout(resolve, 10_000); });
  await channel.delete('הטיקט נסגר').catch((error) => {
    if (error.code !== 10003) throw error; // כבר נמחק
  }).finally(() => closing.delete(channel.id));
}

export async function closeTicket(interaction) {
  const ticket = parseTopic(interaction.channel);
  if (!ticket) return interaction.reply(privately('❌ זה לא טיקט.'));
  if (interaction.user.id !== ticket[2] && !isStaff(interaction.member)) {
    return interaction.reply(privately('❌ רק מי שפתח את הטיקט או הצוות יכולים לסגור.'));
  }
  if (closing.has(interaction.channel.id)) return interaction.reply(privately('הטיקט כבר נסגר.'));
  return close(interaction.channel, (text) => interaction.reply(text));
}

const PLACEHOLDER = {
  game: 'שם: אובי הקשת\nאובי 20 שלבים\nקפיצה כפולה\nחנות',
  site: 'שם: מספרת רון\nסוג: עסק\nצבע: ירוק\nמחירים: תספורת - 60, צבע - 150',
};

async function openListForm(interaction) {
  const ticket = parseTopic(interaction.channel);
  if (!ticket || ticket[1] === 'buy') return interaction.reply(privately('❌ זה לא טיקט בנייה.'));
  if (interaction.user.id !== ticket[2]) return interaction.reply(privately('❌ רק מי שפתח את הטיקט יכול לשלוח רשימה.'));
  return interaction.showModal(modal('ticket:list', KINDS[ticket[1]].prefix === 'משחק' ? 'בניית משחק' : 'בניית אתר',
    'מה לבנות? כל דבר בשורה חדשה', { placeholder: PLACEHOLDER[ticket[1]] }));
}

/** הטופס של הרשימה נשלח. */
export async function handleListForm(interaction) {
  const ticket = parseTopic(interaction.channel);
  if (!ticket || ticket[1] === 'buy' || interaction.user.id !== ticket[2]) {
    return interaction.reply(privately('❌ זה לא טיקט בנייה שלך.'));
  }
  await interaction.deferReply();
  return interaction.editReply(projectReply(ticket[1], interaction.fields.getTextInputValue('text'), interaction.id));
}

export async function handleTicketButton(interaction) {
  const [action, value] = interaction.customId.split(':');
  if (action === 'open' && Object.hasOwn(KINDS, value)) return open(interaction, value);
  if (interaction.customId === 'ticket:approve') return approve(interaction);
  if (interaction.customId === 'ticket:close') return closeTicket(interaction);
  if (interaction.customId === 'ticket:list') return openListForm(interaction);
}

function projectReply(kind, text, id) {
  if (isHarmful(text)) {
    return '❌ אני לא בונה דברים שפוגעים באחרים, כמו DDoS, פישינג, וירוסים או "רובקס בחינם". אפשר לשלוח רשימה אחרת.';
  }
  const looksLikeList = kind === 'game' ? recognizesGame(text) : recognizesSite(text);
  const question = /\?|^(איך|מה|איפה|למה|כמה|מי)(\s|$)/.test(text) && !text.includes('\n') && !text.includes(':');
  if (!looksLikeList || question) return answer(text) ?? 'לא הבנתי 🤔 כתבו רשימה כמו בדוגמה למעלה.';
  const result = kind === 'game' ? buildGame(text) : buildSite(text);
  return {
    content: [
      `✅ **${result.name}** מוכן!`,
      `כלול: ${result.included.join(', ')}`,
      result.missing.length ? `⚠️ את זה אני עוד לא יודע לבנות, אז זה לא נכנס: ${result.missing.join(', ')}` : '',
      kind === 'game' ? 'פותחים ב-Roblox Studio: File ← Open from File, ואז Play.' : 'מורידים ופותחים בדפדפן.',
      'רוצים שינוי? שולחים רשימה מלאה חדשה. סיימתם? לוחצים 🔒 או כותבים `/סגור`.',
    ].filter(Boolean).join('\n').slice(0, 2000),
    files: [new AttachmentBuilder(result.file, { name: `${kind}-${id}.${result.fileName.split('.').pop()}` })],
    components: [row(listButton(), closeButton())],
  };
}

/** מחזיר true אם ההודעה שייכת לטיקט. */
export async function handleTicketMessage(message) {
  const ticket = parseTopic(message.channel);
  if (!ticket) return false;
  const [, kind, ownerId] = ticket;
  const text = message.content;
  const owner = message.author.id === ownerId;
  if (isCloseRequest(text) && (owner || isStaff(message.member))) {
    await close(message.channel, (reply) => message.reply(reply));
    return true;
  }
  if (!owner || !text || closing.has(message.channel.id)) return true;
  if (kind === 'buy') {
    const reply = answer(text);
    if (reply && !/קשקש|paybox|פייבוקס/i.test(text)) await message.reply(reply);
    return true;
  }

  await message.reply(projectReply(kind, text, message.id));
  return true;
}
