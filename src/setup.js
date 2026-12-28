import { ChannelType, PermissionFlagsBits as P, PermissionsBitField } from 'discord.js';
import { CATEGORIES, ROLES, SERVER_NAME } from './template.js';

const WRITE = [P.SendMessages, P.SendMessagesInThreads, P.CreatePublicThreads, P.CreatePrivateThreads];

// בוט יכול להעניק רק הרשאות שיש לו, לכן הוא צריך גם את כל הרשאות הרולים.
export const REQUIRED_PERMISSIONS = new PermissionsBitField([
  P.ManageGuild, P.ManageRoles, P.ManageChannels, P.ViewChannel, P.Connect, ...WRITE,
  ...ROLES.flatMap((role) => role.permissions ?? []),
]);

const REASON = 'הקמת השרת בפקודה';

function overwritesFor(access, guild, staffIds) {
  if (!access) return [];
  const rule = access === 'staff' ? [P.ViewChannel, P.Connect, ...WRITE] : WRITE;
  return [
    { id: guild.id, deny: rule },
    ...[...staffIds, guild.members.me.id].map((id) => ({ id, allow: rule })),
  ];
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

  await onProgress('🎭 יוצר רולים...');
  const staffIds = [];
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

  for (const { name, access, text = [], voice = [] } of CATEGORIES) {
    await onProgress(`📁 יוצר את ${name}...`);
    const permissionOverwrites = overwritesFor(access, guild, staffIds);
    const { id: parent } = await ensureChannel({ name, type: ChannelType.GuildCategory, permissionOverwrites });
    for (const [channelName, topic] of text) {
      await ensureChannel({ name: channelName, topic, type: ChannelType.GuildText, parent, permissionOverwrites });
    }
    for (const [channelName, userLimit = 0] of voice) {
      await ensureChannel({ name: channelName, userLimit, type: ChannelType.GuildVoice, parent, permissionOverwrites });
    }
  }
  return result;
}
