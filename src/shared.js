export const MAX_BYTES = 500 * 1024 * 1024;
export const TTL_DAYS = 7;
// Without 0/o, 1/l/i: people type these codes by hand.
export const ALPHABET = 'abcdefghjkmnpqrstuvwxyz23456789';
export const CODE_LENGTH = 6;
export const CODE_RE = new RegExp(`^[${ALPHABET}]{${CODE_LENGTH}}$`);

export function newCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(CODE_LENGTH));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join('');
}

export function cleanName(name) {
  const clean = name.replace(/[\u0000-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069\\/:*?"<>|#%]/g, '_').trim();
  // Keep the end, so that a very long name does not lose its extension.
  const short = Array.from(clean).slice(-150).join('');
  return /^\.*$/.test(short) ? 'file' : short;
}
