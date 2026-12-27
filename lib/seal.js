// The bot token is never stored in a database. It is encrypted into the
// interactions URL that Discord calls, and only this server can open it.
import { createCipheriv, createDecipheriv, createHash, createPublicKey, randomBytes, verify } from 'node:crypto';

function key() {
  const secret = process.env.BOT_SECRET;
  if (!secret || secret.length < 32) throw new Error('BOT_SECRET is missing or too short');
  return createHash('sha256').update(secret).digest();
}

// `purpose` keeps the two kinds apart: an interactions URL can't be used as a
// device key, and a device key can't be used as an interactions URL.
export function seal({ publicKey, token }, purpose = '') {
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key(), iv).setAAD(Buffer.from(purpose));
  const body = Buffer.concat([cipher.update(Buffer.from(publicKey, 'hex')), cipher.update(token, 'utf8'), cipher.final()]);
  return Buffer.concat([iv, cipher.getAuthTag(), body]).toString('base64url');
}

export function open(sealed, purpose = '') {
  try {
    const raw = Buffer.from(sealed, 'base64url');
    const decipher = createDecipheriv('aes-256-gcm', key(), raw.subarray(0, 12), { authTagLength: 16 }).setAAD(Buffer.from(purpose));
    decipher.setAuthTag(raw.subarray(12, 28));
    const body = Buffer.concat([decipher.update(raw.subarray(28)), decipher.final()]);
    return { publicKey: body.subarray(0, 32), token: body.subarray(32).toString('utf8') };
  } catch {
    return null;
  }
}

const ED25519_DER = Buffer.from('302a300506032b6570032100', 'hex');

export function validSignature(publicKey, signature, timestamp, body) {
  if (!timestamp || !/^[0-9a-f]{128}$/i.test(signature ?? '')) return false;
  try {
    const pub = createPublicKey({ key: Buffer.concat([ED25519_DER, publicKey]), format: 'der', type: 'spki' });
    return verify(null, Buffer.from(timestamp + body), pub, Buffer.from(signature, 'hex'));
  } catch {
    return false;
  }
}
