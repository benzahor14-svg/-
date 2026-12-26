// Same format as lib/seal.js, which this container can't import.
// test/presence.test.js checks that the two agree.
import { createDecipheriv, createHash } from 'node:crypto';

export function openToken(sealed, secret) {
  const raw = Buffer.from(sealed, 'base64url');
  const key = createHash('sha256').update(secret).digest();
  const decipher = createDecipheriv('aes-256-gcm', key, raw.subarray(0, 12), { authTagLength: 16 });
  decipher.setAuthTag(raw.subarray(12, 28));
  return Buffer.concat([decipher.update(raw.subarray(28)), decipher.final()]).subarray(32).toString('utf8');
}
