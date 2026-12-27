// Phone notifications. Used by both the site and the always-on worker.
import { get, put } from '@vercel/blob';
import webpush from 'web-push';

const FILE = 'push.json'; // { botId: [subscription, ...] }
const MAX_PHONES = 10;
// The address comes from the browser, so only real push services are accepted.
const SERVICES = /^https:\/\/(fcm\.googleapis\.com|updates\.push\.services\.mozilla\.com|[\w.-]+\.push\.apple\.com|[\w.-]+\.notify\.windows\.com)\//;

export const validSubscription = (s) => typeof s?.endpoint === 'string' && s.endpoint.length < 1000 && SERVICES.test(s.endpoint)
  && /^[\w-]{80,100}=*$/.test(s.keys?.p256dh ?? '') && /^[\w-]{20,30}=*$/.test(s.keys?.auth ?? '');

async function read() {
  const file = await get(FILE, { access: 'private', useCache: false });
  return file ? { phones: await new Response(file.stream).json(), etag: file.blob.etag } : { phones: {} };
}

async function change(edit) {
  for (let attempt = 0; ; attempt++) {
    const { phones, etag } = await read();
    edit(phones);
    try {
      await put(FILE, JSON.stringify(phones), { access: 'private', contentType: 'application/json', allowOverwrite: Boolean(etag), ...(etag && { ifMatch: etag }) });
      return;
    } catch (err) {
      if (attempt === 2) throw err; // someone else wrote at the same moment
    }
  }
}

export const subscribe = (botIds, { endpoint, keys }, on) => change((phones) => {
  for (const id of botIds) {
    const others = (phones[id] ?? []).filter((s) => s.endpoint !== endpoint);
    phones[id] = on ? [...others, { endpoint, keys: { p256dh: keys.p256dh, auth: keys.auth } }].slice(-MAX_PHONES) : others;
    if (!phones[id].length) delete phones[id];
  }
});

const deliver = (subscription, message) => webpush.sendNotification(subscription, JSON.stringify(message), {
  vapidDetails: { subject: `https://${process.env.SITE_HOST}`, publicKey: process.env.VAPID_PUBLIC, privateKey: process.env.VAPID_PRIVATE },
  TTL: 86400, urgency: 'high', timeout: 10_000,
});
export const deliverTo = deliver;

// Never throws: a failed notification must not break what caused it.
export async function notify(botId, title, body) {
  if (!process.env.VAPID_PRIVATE || !process.env.BLOB_READ_WRITE_TOKEN) return;
  try {
    const list = (await read()).phones[botId] ?? [];
    const gone = [];
    await Promise.all(list.map((s) => deliver(s, { title, body, bot: botId }).catch((err) => {
      if (err.statusCode === 404 || err.statusCode === 410) gone.push(s.endpoint);
      else console.error('notification failed', err.statusCode ?? err.message);
    })));
    if (gone.length) await change((phones) => { phones[botId] = (phones[botId] ?? []).filter((s) => !gone.includes(s.endpoint)); });
  } catch (err) {
    console.error('notifications', err.message);
  }
}
