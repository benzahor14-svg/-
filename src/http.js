// דיסקורד שולח כל לחיצה כבקשת HTTP. כאן בודקים חתימה ומריצים את אותו קוד של הבוט.
import { createPublicKey, verify } from 'node:crypto';
import { Client, ClientApplication, ClientUser, Events, RateLimitError } from 'discord.js';
import { handleInteraction } from './interactions.js';

export function isSigned(body, signature, timestamp, publicKey) {
  if (!/^[0-9a-f]{128}$/i.test(signature ?? '') || !timestamp) return false;
  const key = createPublicKey({
    key: Buffer.concat([Buffer.from('302a300506032b6570032100', 'hex'), Buffer.from(publicKey, 'hex')]), format: 'der', type: 'spki',
  });
  return verify(null, Buffer.from(timestamp + body), key, Buffer.from(signature, 'hex'));
}

const REFRESH_MS = 60_000;
let session;

// ה-client נשמר בין בקשות, כי דיסקורד מגביל את קריאת רשימת החדרים לכ-10 בדקה.
function connect(applicationId, token, restOptions) {
  const client = new Client({
    intents: [], allowedMentions: { parse: [], repliedUser: true },
    rest: { rejectOnRateLimit: ({ route, method }) => method === 'GET' && route === '/guilds/:id/channels', ...restOptions },
  });
  client.rest.setToken(token);
  client.token = token;
  client.user = new ClientUser(client, { id: applicationId, username: 'בלוקי', discriminator: '0', bot: true });
  client.application = new ClientApplication(client, { id: applicationId });
  return { client, refreshedAt: new Map() };
}

async function refresh({ refreshedAt }, guild) {
  if (Date.now() - (refreshedAt.get(guild.id) ?? 0) < REFRESH_MS) return;
  const [channels] = await Promise.all([
    guild.channels.fetch().catch((error) => {
      if (!(error instanceof RateLimitError)) throw error;
      console.warn('רשימת החדרים מוגבלת כרגע, ממשיכים עם מה שיש');
    }),
    guild.members.fetchMe({ force: true }),
  ]);
  if (!channels) return;
  guild.channels.cache.sweep((channel) => !channels.has(channel.id));
  refreshedAt.set(guild.id, Date.now());
}

export async function runInteraction(data, token, restOptions = {}) {
  if (!data.guild_id) return;
  session ??= connect(data.application_id, token, restOptions);
  const { client } = session;
  const guild = await client.guilds.fetch({ guild: data.guild_id, withCounts: true, force: true });
  await refresh(session, guild);
  const interaction = await new Promise((resolve, reject) => {
    client.once(Events.InteractionCreate, resolve);
    client.actions.InteractionCreate.handle(data); // שולח את האירוע מיד
    client.off(Events.InteractionCreate, resolve);
    reject(new Error(`סוג אינטראקציה לא מוכר: ${data.type}`));
  });
  await handleInteraction(interaction);
}

export async function handleRequest(request, { publicKey, token, background }) {
  const body = await request.text();
  if (!isSigned(body, request.headers.get('x-signature-ed25519'), request.headers.get('x-signature-timestamp'), publicKey)) {
    return new Response('invalid request signature', { status: 401 });
  }
  const data = JSON.parse(body);
  if (data.type === 1) return Response.json({ type: 1 });
  background(runInteraction(data, token).catch(console.error));
  return new Response(null, { status: 202 });
}
