import { formatDate, isActive, normalize, parseDate, search, todayInIsrael } from './coupons.js';

const MAX_RESULTS = 8;
const GREETINGS = new Set(['היי', 'הי', 'שלום', 'אהלן', 'התחל', 'עזרה', 'תפריט', 'hi', 'hello', 'start', 'help'].map(normalize));

const HELP = `היי! 👋 אני בוט הקופונים.

כתבו לי שם של חנות ואשלח לכם קודי הנחה בתוקף.
לרשימת החנויות כתבו *חנויות*.`;

const ADMIN_HELP = `

*פקודות מנהל*
הוספה או עדכון:
הוסף שם חנות, שם נוסף | קוד | תיאור | תאריך תפוגה
לדוגמה:
הוסף החנות שלי, My Store | SAVE10 | 10% הנחה | 31/12/2027
(התאריך לא חובה)

מחיקה:
מחק SAVE10`;

const ADD_ERROR = 'לא הצלחתי להוסיף. הפורמט:\nהוסף שם חנות | קוד | תיאור | 31/12/2027';

function describe(c) {
  return [`🏷️ *${c.names[0]}*`, c.description, `קוד: *${c.code}*`, c.expires && `בתוקף עד ${formatDate(c.expires)}`]
    .filter(Boolean)
    .join('\n');
}

async function addCoupon(args, store, today) {
  const parts = args.split('|').map((p) => p.trim());
  const [stores, code, description = '', date = ''] = parts;
  const names = stores.split(',').map((n) => n.trim()).filter((n) => normalize(n));
  if (parts.length > 4 || !names.length || !code || /\s/.test(code)) return ADD_ERROR;
  const expires = date ? parseDate(date) : null;
  if (date && !expires) return 'התאריך לא תקין. כתבו אותו כך: 31/12/2027';
  if (expires && expires < today) return 'התאריך הזה כבר עבר, אז לא הוספתי את הקופון.';
  const coupon = { names, code, description, expires };
  await store.add(coupon);
  return `נשמר ✅\n\n${describe(coupon)}`;
}

/** Returns the reply to one message. `text` is null for images, voice notes and so on. */
export async function reply({ text, isAdmin, store, today = todayInIsrael() }) {
  const help = HELP + (isAdmin ? ADMIN_HELP : '');
  const message = (text ?? '').trim();
  const normalized = normalize(message);
  if (!normalized || GREETINGS.has(normalized)) return help;

  if (isAdmin) {
    const command = /^(הוסף|מחק)(?:\s+([\s\S]*))?$/.exec(message);
    if (command) {
      const args = (command[2] ?? '').trim();
      if (command[1] === 'הוסף') return addCoupon(args, store, today);
      if (!args) return 'כתבו איזה קוד למחוק, למשל: מחק SAVE10';
      return (await store.remove(args)) ? `הקוד ${args} נמחק ✅` : `לא מצאתי את הקוד ${args}.`;
    }
  }

  const active = (await store.list()).filter((c) => isActive(c, today));

  if (normalized === normalize('חנויות') || normalized === normalize('רשימה')) {
    const names = [...new Set(active.map((c) => c.names[0]))].sort((a, b) => a.localeCompare(b, 'he'));
    return names.length ? `יש לי קופונים לחנויות האלה:\n\n${names.map((n) => `• ${n}`).join('\n')}` : 'אין לי כרגע קופונים בתוקף.';
  }

  const found = search(active, message);
  if (!found.length) return 'לא מצאתי קופון בתוקף לחיפוש הזה 😕\nכתבו רק את שם החנות, או *חנויות* לרשימה המלאה.';
  const more = found.length > MAX_RESULTS ? `\n\nויש עוד ${found.length - MAX_RESULTS}. נסו חיפוש מדויק יותר.` : '';
  return found.slice(0, MAX_RESULTS).map(describe).join('\n\n') + more;
}
