// /setup: בונה רולים, חדרים וגישות. אפשר להריץ שוב: מה שקיים מתעדכן, ושום דבר לא נמחק.
import { ActionRowBuilder, ButtonBuilder, ButtonStyle, ChannelType, EmbedBuilder, OverwriteType, PermissionFlagsBits as P } from 'discord.js';
import { CATEGORIES, COLOR, ROLES, STAFF, TEXT } from './config.js';
import { data, save } from './store.js';

const WRITE = [P.SendMessages, P.AddReactions, P.AttachFiles, P.EmbedLinks];
const NO_WRITE = [P.SendMessages, P.SendMessagesInThreads, P.CreatePublicThreads, P.CreatePrivateThreads];
const role = (id, allow, deny = []) => ({ id, type: OverwriteType.Role, allow, deny });

export function overwrites(channel, roles, everyoneId, botId) {
  const open = channel.see === 'all';
  const anyoneWrites = channel.write === 'all';
  const base = channel.voice ? [P.Connect] : NO_WRITE;
  const list = [role(everyoneId, open ? [P.ViewChannel, P.ReadMessageHistory] : [], [
    ...(open ? [] : [P.ViewChannel]), ...(anyoneWrites ? [] : base),
  ])];
  const write = channel.voice ? [P.Connect, P.Speak] : WRITE;
  for (const key of open ? [] : channel.see) {
    if (STAFF.includes(key)) continue;
    list.push(role(roles[key], [P.ViewChannel, P.ReadMessageHistory, ...(channel.write.includes(key) ? write : [])]));
  }
  for (const key of STAFF) list.push(role(roles[key], [P.ViewChannel, P.ReadMessageHistory, ...(channel.stat ? [] : write)]));
  list.push({ id: botId, type: OverwriteType.Member, allow: [P.ViewChannel, P.ReadMessageHistory, ...WRITE, P.Connect, P.Speak], deny: [] });
  return list;
}

async function buildRoles(guild, saved, report) {
  for (const r of ROLES) {
    const wanted = { name: r.name, colors: { primaryColor: r.color }, permissions: r.perms, hoist: r.key !== 'member', reason: 'Eilat City setup' };
    const old = guild.roles.cache.get(saved.roles[r.key]) ?? guild.roles.cache.find((x) => x.name === r.name && !x.managed);
    if (old && !old.editable) {
      report.problems.push(`הרול ${r.name} גבוה מהרול של הבוט, אז לא עדכנתי אותו.`);
      saved.roles[r.key] = old.id;
      continue;
    }
    const made = old ? await old.edit(wanted) : await guild.roles.create(wanted);
    saved.roles[r.key] = made.id;
    old ? report.updated++ : report.created++;
  }
  await guild.roles.fetch();
  const mine = ROLES.map((r) => guild.roles.cache.get(saved.roles[r.key])).filter((x) => x?.editable);
  if (mine.every((x, i) => !i || mine[i - 1].comparePositionTo(x) > 0)) return; // כבר בסדר הנכון
  const highest = guild.members.me.roles.highest.position;
  try {
    await guild.roles.setPositions(mine.map((x, i) => ({ role: x.id, position: Math.max(1, highest - 1 - i) })));
  } catch (e) {
    report.problems.push(`לא הצלחתי לסדר את הרולים (${e.message}). גררו את הרול של הבוט לראש הרשימה והריצו שוב.`);
  }
}

async function buildChannels(guild, saved, report) {
  const all = guild.channels.cache;
  const me = guild.members.me.id;
  for (const c of CATEGORIES) {
    const ckey = 'cat:' + c.name;
    let cat = all.get(saved.channels[ckey]) ?? all.find((x) => x.type === ChannelType.GuildCategory && x.name === c.name);
    if (!cat) {
      cat = await guild.channels.create({ name: c.name, type: ChannelType.GuildCategory });
      report.created++;
    }
    saved.channels[ckey] = cat.id;
    if (c.key) saved.channels[c.key] = cat.id;
    for (const ch of c.channels) {
      const type = ch.voice ? ChannelType.GuildVoice : ChannelType.GuildText;
      const permissionOverwrites = overwrites(ch, saved.roles, guild.id, me);
      const old = all.get(saved.channels[ch.key]) ?? all.find((x) => x.type === type && x.name === ch.name);
      if (old) {
        await old.edit({ parent: cat.id, permissionOverwrites, reason: 'Eilat City setup' });
        report.updated++;
      } else report.created++;
      const made = old ?? await guild.channels.create({ name: ch.name, type, parent: cat.id, permissionOverwrites, reason: 'Eilat City setup' });
      saved.channels[ch.key] = made.id;
      save();
    }
  }
}

export const embed = (title, text) => new EmbedBuilder().setColor(COLOR).setTitle(title).setDescription(text);

export const leaksPost = () => ({ embeds: [embed('🤫 הדלפות', TEXT.leaks)] });

export const giftPost = () => ({
  embeds: [embed('🎁 קוד מתנה למשחק', TEXT.gift)],
  components: [new ActionRowBuilder().addComponents(
    new ButtonBuilder().setCustomId('gift:get').setLabel('לקבל קוד').setEmoji('🎁').setStyle(ButtonStyle.Success))],
});

// הודעה קבועה בחדר: בהרצה חוזרת עורכים אותה במקום לשלוח עוד אחת
export async function post(guild, saved, key, body) {
  const channel = guild.channels.cache.get(saved.channels[key]);
  const old = saved.posts[key] && await channel.messages.fetch(saved.posts[key]).catch(() => null);
  if (old) return old.edit(body);
  saved.posts[key] = (await channel.send(body)).id;
}

export async function buildServer(guild) {
  const saved = data(guild.id);
  const report = { created: 0, updated: 0, problems: [] };
  await guild.roles.fetch();
  await guild.channels.fetch();
  await buildRoles(guild, saved, report);
  save();
  await buildChannels(guild, saved, report);
  const at = (key) => `<#${saved.channels[key]}>`;
  await post(guild, saved, 'welcome', { embeds: [embed(TEXT.welcomeTitle, TEXT.welcome(at('verify')))] });
  await post(guild, saved, 'verify', { embeds: [embed('✅ אימות', TEXT.verify)] });
  await post(guild, saved, 'rules', { embeds: [embed('📜 חוקי השרת', TEXT.rules)] });
  await post(guild, saved, 'info', { embeds: [embed('📋 מידע על העיר', TEXT.info)] });
  await post(guild, saved, 'ticket', {
    embeds: [embed('🎫 תמיכה', TEXT.ticket)],
    components: [new ActionRowBuilder().addComponents(
      new ButtonBuilder().setCustomId('ticket:open').setLabel('פתיחת טיקט').setEmoji('🎫').setStyle(ButtonStyle.Primary))],
  });
  await post(guild, saved, 'gift', giftPost());
  await post(guild, saved, 'leaks', leaksPost());
  save();
  const owner = await guild.fetchOwner();
  for (const [member, keys] of [[owner, ['owner', 'member']], [guild.members.me, ['bots']]]) {
    await member.roles.add(keys.map((k) => saved.roles[k])).catch((e) => report.problems.push(`לא הצלחתי לתת רולים ל-${member.displayName}: ${e.message}`));
  }
  return report;
}
