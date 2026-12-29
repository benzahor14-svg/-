import { reply } from '../lib/bot.js';
import { normalize } from '../lib/coupons.js';
import { openStore } from '../lib/store.js';

const MAX_TEXT = 300;
const GREETINGS = new Set(['היי', 'הי', 'קופון', 'קופונים'].map(normalize));
const STORES = normalize('חנויות');
const ABOUT_COUPONS = /(^| )[הולבמש]?קופונ|(^| )קוד(י)? הנחה/;

/** The phone also receives personal chats, so stay silent unless a message is clearly for the bot. */
async function answer(text, store) {
  const message = normalize(text);
  if (GREETINGS.has(message)) return reply({ text: 'היי', isAdmin: false, store });
  const forBot =
    message === STORES ||
    ABOUT_COUPONS.test(message) ||
    (message && (await store.list()).some((c) => c.names.some((name) => normalize(name) === message)));
  return forBot ? reply({ text, isAdmin: false, store }) : null;
}

/** Called by the AutoResponder for WA app for each message. An empty list means no reply. */
export async function POST(request) {
  const query = (await request.json().catch(() => null))?.query;
  const text = query?.message;
  if (typeof text !== 'string' || text.length > MAX_TEXT || query.isGroup === true || query.isGroup === 'true') {
    return Response.json({ replies: [] });
  }
  try {
    const message = await answer(text, openStore());
    return Response.json({ replies: message ? [{ message }] : [] });
  } catch (error) {
    console.error(error);
    return Response.json({ replies: [] }); // An error page could end up in someone's chat.
  }
}

/** For someone who opens the address in a browser. */
export function GET() {
  return new Response('הכתובת הזו תקינה, אבל היא לא דף שפותחים בדפדפן.\nמעתיקים אותה לאפליקציית AutoResponder, בסוג התשובה Web server.', {
    headers: { 'Content-Type': 'text/plain; charset=utf-8' },
  });
}
