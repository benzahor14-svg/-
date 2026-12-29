const FINALS = { ך: 'כ', ם: 'מ', ן: 'נ', ף: 'פ', ץ: 'צ' };
const FILLER = new Set(
  ['קופון', 'קופונים', 'קוד', 'קודים', 'הנחה', 'הנחות', 'יש', 'לך', 'לי', 'של', 'על', 'אני', 'רוצה', 'צריך', 'צריכה',
    'מחפש', 'מחפשת', 'תביא', 'תן', 'בבקשה', 'לחנות', 'חנות', 'אתר', 'לאתר', 'coupon', 'code', 'for'].map(normalize),
);

export function normalize(text) {
  return text
    .normalize('NFKC')
    .toLowerCase()
    .replace(/[\u0591-\u05c7'"`׳״’]/g, '')
    .replace(/[ךםןףץ]/g, (c) => FINALS[c])
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

export function todayInIsrael(now = new Date()) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Jerusalem' }).format(now);
}

export const isActive = (coupon, today) => !coupon.expires || coupon.expires >= today;

/** Parses DD/MM/YYYY to YYYY-MM-DD; null when it is not a real date. */
export function parseDate(text) {
  const m = /^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$/.exec(text.trim());
  if (!m) return null;
  const iso = `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}`;
  const date = new Date(`${iso}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().startsWith(iso) ? iso : null;
}

export const formatDate = (iso) => iso.split('-').reverse().join('/');

function withinOneEdit(a, b) {
  if (Math.abs(a.length - b.length) > 1) return false;
  let i = 0;
  while (i < a.length && a[i] === b[i]) i++;
  if (a.length === b.length) return a.slice(i + 1) === b.slice(i + 1);
  return a.length > b.length ? a.slice(i + 1) === b.slice(i) : a.slice(i) === b.slice(i + 1);
}

/** Possible store names in a message: as written, and without a leading ל/ב/מ ("לזארה"). */
function queries(text) {
  const words = normalize(text).split(' ').filter((w) => w && !FILLER.has(w));
  const joined = words.join(' ');
  if (!joined) return [];
  return /^[לבמ]./.test(joined) && joined.length > 3 ? [joined, joined.slice(1)] : [joined];
}

export function search(coupons, text) {
  const wanted = queries(text);
  const pick = (matches) =>
    coupons.filter((c) => c.names.some((name) => wanted.some((q) => matches(normalize(name), q))));
  const tiers = [
    (name, q) => name === q,
    (name, q) => ` ${q} `.includes(` ${name} `),
    (name, q) => q.length >= 2 && ` ${name}`.includes(` ${q}`),
    (name, q) => q.length >= 4 && withinOneEdit(name, q),
  ];
  for (const tier of tiers) {
    const found = pick(tier);
    if (found.length) return found;
  }
  return [];
}
