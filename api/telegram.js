import { reply } from '../lib/bot.js';
import { openStore, redisConfigured } from '../lib/store.js';
import { telegram, toHtml, validSecret, webhookSecret } from '../lib/telegram.js';

const page = (text, status = 200) => new Response(text, { status, headers: { 'Content-Type': 'text/plain; charset=utf-8' } });

/** Opened once in a browser to connect the bot. Safe to repeat: it always points the bot at this site. */
export async function GET(request) {
  const token = process.env.TELEGRAM_BOT_TOKEN?.trim();
  if (!token) return page('עוד לא מחובר: חסר TELEGRAM_BOT_TOKEN ב-Vercel. אחרי שמוסיפים אותו צריך לעשות Redeploy.', 503);
  const host = process.env.VERCEL_PROJECT_PRODUCTION_URL || new URL(request.url).host;
  try {
    const me = await telegram(token, 'getMe');
    await telegram(token, 'setWebhook', {
      url: `https://${host}/api/telegram`,
      secret_token: webhookSecret(token),
      allowed_updates: ['message'],
    });
    const database = redisConfigured() ? 'מסד הנתונים מוגדר.' : 'מסד הנתונים עוד לא מחובר, אז אי אפשר לשמור קופונים.';
    return page(`הבוט מחובר! כתבו לו כאן: https://t.me/${me.username}\n${database}`);
  } catch (error) {
    console.error(error);
    return page('החיבור לטלגרם נכשל. בדקו שהטוקן הועתק במלואו.', 502);
  }
}

async function answer({ text, from }) {
  const message = text?.trim() ?? null;
  if (message === '/id') return `המספר המזהה שלך: ${from.id}`;
  const admins = (process.env.TELEGRAM_ADMIN_IDS ?? '').split(',').map((id) => id.trim());
  const isAdmin = admins.includes(String(from.id));
  if (isAdmin && !redisConfigured() && /^(הוסף|מחק)(\s|$)/.test(message ?? '')) {
    return 'אי אפשר לשמור עדיין: מסד הנתונים לא מחובר ב-Vercel.';
  }
  return reply({ text: message, isAdmin, store: openStore() });
}

export async function POST(request) {
  const token = process.env.TELEGRAM_BOT_TOKEN?.trim();
  if (!token) return page('Not configured', 500);
  if (!validSecret(request.headers.get('x-telegram-bot-api-secret-token'), token)) return page('Bad secret', 401);

  const { update_id: updateId, message } = await request.json();
  if (message?.chat?.type !== 'private' || !message.from) return page('OK');

  const claimId = `telegram:${updateId}`;
  let store;
  let claimed = false;
  try {
    store = openStore();
    claimed = await store.claim(claimId);
    if (!claimed) return page('OK');
    await telegram(token, 'sendMessage', {
      chat_id: message.chat.id,
      text: toHtml(await answer(message)),
      parse_mode: 'HTML',
      link_preview_options: { is_disabled: true },
    });
    return page('OK');
  } catch (error) {
    console.error(error);
    if (error.code === 403) return page('OK'); // The user blocked the bot; retrying cannot help.
    if (claimed) await store.release(claimId).catch(console.error);
    return page('Error', 500);
  }
}
