// The bots that should show as online. One small private file, read by the
// always-on worker in presence/. Tokens in it are encrypted (see seal.js).
import { get, put } from '@vercel/blob';

const FILE = 'online.json';
const MAX_BOTS = 100;

async function read() {
  const file = await get(FILE, { access: 'private', useCache: false });
  if (!file) return { bots: {} };
  return { bots: await new Response(file.stream).json(), etag: file.blob.etag };
}

// ifMatch makes a write fail rather than undo someone else's change.
const write = (bots, etag) => put(FILE, JSON.stringify(bots), {
  access: 'private', contentType: 'application/json', allowOverwrite: Boolean(etag), ...(etag && { ifMatch: etag }),
});

// 'on': connected now. 'soon': the worker will connect it. 'bad': its token was
// reset. 'off': not listed.
export async function onlineStates(ids) {
  const [{ bots }, file] = await Promise.all([read(), get('status.json', { access: 'private', useCache: false })]);
  const status = { at: 0, online: [], bad: [], ...(file && await new Response(file.stream).json()) };
  const fresh = Date.now() - status.at < 70 * 60_000;
  return Object.fromEntries(ids.map((id) => [id,
    !Object.hasOwn(bots, id) ? 'off' : status.bad.includes(id) ? 'bad' : fresh && status.online.includes(id) ? 'on' : 'soon']));
}
export const onlineState = async (id) => (await onlineStates([id]))[id];

export const listed = async () => (await read()).bots;

export async function setOnline(id, sealed) {
  const { bots, etag } = await read();
  if (!Object.hasOwn(bots, id) && Object.keys(bots).length >= MAX_BOTS) return false;
  await write({ ...bots, [id]: sealed }, etag);
  return true;
}

export async function setOffline(id) {
  if (!process.env.BLOB_READ_WRITE_TOKEN) return; // nothing was ever stored
  const { bots, etag } = await read();
  if (!Object.hasOwn(bots, id)) return;
  delete bots[id];
  await write(bots, etag);
}
