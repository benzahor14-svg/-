// קוד המתנה האישי למשחק. אותו חישוב בדיוק נמצא ב-eilat-roblox/src/Codes.luau
import { createHmac } from 'node:crypto';

const LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export function giftCode(key, robloxId) {
  const hash = createHmac('sha256', key).update(`gift:${robloxId}`).digest();
  const out = [...hash.subarray(0, 10)].map((b) => LETTERS[b % 32]).join('');
  return `EILAT-${out.slice(0, 5)}-${out.slice(5)}`;
}
