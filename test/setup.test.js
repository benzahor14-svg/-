import assert from 'node:assert/strict';
import test from 'node:test';
import { Collection, PermissionFlagsBits as P } from 'discord.js';
import { setupGuild } from '../src/setup.js';
import { CATEGORIES, ROLES, ROOMS, SERVER_NAME } from '../src/template.js';

function fakeGuild() {
  let next = 1;
  const manager = () => {
    const cache = new Collection();
    return {
      cache,
      fetch: async () => cache,
      create: async (options) => {
        const item = { ...options, id: String(next++), parentId: options.parent ?? null };
        cache.set(item.id, item);
        return item;
      },
    };
  };
  const guild = { id: 'everyone', name: 'ישן', members: { me: { id: 'bot' } }, roles: manager(), channels: manager() };
  guild.channels.setPositions = async () => {};
  guild.setName = async (name) => { guild.name = name; };
  return guild;
}

const channelTotal = CATEGORIES.reduce((n, c) => n + 1 + (c.text?.length ?? 0) + (c.voice?.length ?? 0), 0);

test('יוצר הכול, והרצה שנייה לא יוצרת כפילויות', async () => {
  const guild = fakeGuild();
  assert.deepEqual(await setupGuild(guild),
    { renamed: true, roles: ROLES.length, channels: channelTotal, skipped: 0 });
  assert.equal(guild.name, SERVER_NAME);
  assert.deepEqual(guild.roles.cache.map((r) => r.name), ROLES.map((r) => r.name));
  assert.deepEqual(await setupGuild(guild),
    { renamed: false, roles: 0, channels: 0, skipped: ROLES.length + channelTotal });
});

test('חדרי הצוות חסומים לכולם ופתוחים לצוות ולבוט', async () => {
  const guild = fakeGuild();
  await setupGuild(guild);
  const category = guild.channels.cache.find((c) => c.name === '🔒 צוות');
  const rooms = guild.channels.cache.filter((c) => c.parentId === category.id);
  assert.equal(rooms.size, 5);
  for (const room of [category, ...rooms.values()]) {
    const [everyone, ...allowed] = room.permissionOverwrites;
    assert.equal(everyone.id, guild.id);
    assert.ok(everyone.deny.includes(P.ViewChannel));
    assert.equal(allowed.length, room.name === ROOMS.data ? 1 : ROLES.filter((r) => r.staff).length + 1);
  }
});

test('שמות חדרי הטקסט תקינים בדיסקורד', () => {
  for (const [name, topic] of CATEGORIES.flatMap((c) => c.text ?? [])) {
    assert.ok(!/\s/.test(name) && name.length <= 100 && topic.length <= 1024, name);
  }
});

test('בחדרי המידע אי אפשר לכתוב או לפתוח שרשורים', async () => {
  const guild = fakeGuild();
  await setupGuild(guild);
  const { deny } = guild.channels.cache.find((c) => c.name === '📜・חוקים').permissionOverwrites[0];
  for (const permission of [P.SendMessages, P.CreatePublicThreads, P.CreatePrivateThreads, P.SendMessagesInThreads]) {
    assert.ok(deny.includes(permission));
  }
});
