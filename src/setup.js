import { ChannelType, OverwriteType, PermissionFlagsBits as P, PermissionsBitField } from 'discord.js';
import { BUYER_ROLE, CATEGORIES, ROLES, SERVER_NAME } from './template.js';

const WRITE = [P.SendMessages, P.SendMessagesInThreads, P.CreatePublicThreads, P.CreatePrivateThreads];

// בוט יכול להעניק רק הרשאות שיש לו, לכן הוא צריך גם את כל הרשאות הרולים.
export const REQUIRED_PERMISSIONS = new PermissionsBitField([
  P.ManageGuild, P.ManageRoles, P.ManageChannels, P.ViewChannel, P.Connect, ...WRITE,
  P.ReadMessageHistory, P.AttachFiles, P.EmbedLinks, P.CreateGuildExpressions,
  ...ROLES.flatMap((role) => role.permissions ?? []),
]);

const REASON = 'הקמת השרת';

function overwritesFor(access, guild, staffIds, buyerId) {
  if (!access) return [];
  const rule = access === 'readonly' ? WRITE : [P.ViewChannel, P.Connect, ...WRITE];
  const overwrites = [
    { id: guild.id, type: OverwriteType.Role, deny: rule },
    ...(access === 'bot' ? [] : staffIds).map((id) => ({ id, type: OverwriteType.Role, allow: rule })),
    { id: guild.members.me.id, type: OverwriteType.Member, allow: rule },
  ];
  if (access === 'buyers') {
    overwrites.push({ id: buyerId, type: OverwriteType.Role, allow: [P.ViewChannel] });
  }
  return overwrites;
}

/** יוצר רק מה שחסר. לא מוחק ולא משנה רולים או חדרים קיימים. */
export async function setupGuild(guild, onProgress = () => {}) {
  const result = { renamed: false, roles: 0, channels: 0, skipped: 0 };
  await guild.roles.fetch();
  await guild.channels.fetch();

  if (guild.name !== SERVER_NAME) {
    await guild.setName(SERVER_NAME, REASON);
    result.renamed = true;
  }

  await onProgress('🎭 רולים');
  const staffIds = [];
  let buyerId;
  // כל רול חדש נכנס בתחתית, לכן יצירה מהגבוה לנמוך שומרת על הסדר.
  for (const { name, color, hoist = false, staff, permissions = [] } of ROLES) {
    let role = guild.roles.cache.find((r) => r.name === name && !r.managed);
    if (role) {
      result.skipped++;
    } else {
      role = await guild.roles.create({
        name, hoist, permissions, colors: { primaryColor: color }, reason: REASON,
      });
      result.roles++;
    }
    if (staff) staffIds.push(role.id);
    if (name === BUYER_ROLE) buyerId = role.id;
  }

  const ensureChannel = async (options) => {
    const existing = guild.channels.cache.find((c) =>
      c.name === options.name && c.type === options.type && (c.parentId ?? null) === (options.parent ?? null));
    if (existing) {
      result.skipped++;
      return existing;
    }
    const channel = await guild.channels.create({ ...options, reason: REASON });
    result.channels++;
    return channel;
  };

  const categoryIds = [];
  for (const { name, access, text = [], voice = [] } of CATEGORIES) {
    await onProgress(`📁 ${name}`);
    const permissionOverwrites = overwritesFor(access, guild, staffIds, buyerId);
    const { id: parent } = await ensureChannel({ name, type: ChannelType.GuildCategory, permissionOverwrites });
    categoryIds.push(parent);
    for (const [channelName, topic, own] of text) {
      await ensureChannel({
        name: channelName, topic, type: ChannelType.GuildText, parent,
        permissionOverwrites: own ? overwritesFor(own, guild, staffIds, buyerId) : permissionOverwrites,
      });
    }
    for (const [channelName, userLimit = 0] of voice) {
      await ensureChannel({ name: channelName, userLimit, type: ChannelType.GuildVoice, parent, permissionOverwrites });
    }
  }
  if (result.channels) {
    await guild.channels.setPositions(categoryIds.map((channel, position) => ({ channel, position })));
  }
  return result;
}
