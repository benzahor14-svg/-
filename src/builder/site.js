// בונה אתר שלם בקובץ HTML אחד, בעברית ומותאם לנייד.
import { fileName, parseList, take } from './parse.js';

const esc = (value) => String(value).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

const TYPES = [
  { label: 'אתר גיימינג', test: /גיימינג|משחק|קלאן|רובלוקס|סטרימר|gaming/i, font: 'Rubik', color: '#7c5cff', dark: true, shape: 'cut', tagline: 'המקום של השחקנים' },
  { label: 'חנות', test: /חנות|מוצרים|shop|store/i, font: 'Assistant', color: '#e4572e', shape: 'round', tagline: 'בואו לראות מה חדש', contact: 'להזמנות' },
  { label: 'תיק עבודות', test: /תיק עבודות|פורטפוליו|portfolio|עליי|אישי/i, font: 'Frank Ruhl Libre', color: '#1f6f5c', shape: 'plain', tagline: 'העבודות שלי במקום אחד' },
  { label: 'אירוע', test: /אירוע|יום הולדת|מסיבה|בר מצווה|בת מצווה|event/i, font: 'Secular One', color: '#d6336c', shape: 'round', tagline: 'מחכים לראות אתכם' },
  { label: 'אתר לעסק', test: /עסק|מספרה|מסעדה|שירות|business/i, font: 'Heebo', color: '#1d5fd1', shape: 'plain', tagline: 'שירות טוב, בגובה העיניים' },
];
const COLORS = [['אדום', '#c92a2a'], ['כחול', '#1d5fd1'], ['ירוק', '#2b8a3e'], ['צהוב', '#b7791f'], ['סגול', '#7c3aed'], ['ורוד', '#d6336c'], ['כתום', '#d9480f'], ['טורקיז', '#0b7285']];

const LIST = /\s*[,،;|]\s*/;

function contacts(items) {
  const links = [];
  const phone = take(items, /טלפון|נייד|phone/i);
  const whatsapp = take(items, /וו?אטסאפ|whatsapp/i);
  const mail = take(items, /מייל|אימייל|דוא|mail/i);
  const instagram = take(items, /אינסטגרם|instagram/i);
  const discord = take(items, /דיסקורד|discord/i);
  const tiktok = take(items, /טיקטוק|tiktok/i);
  const digits = (value) => value.replace(/[^\d+]/g, '');
  if (phone) links.push([`tel:${digits(phone)}`, `טלפון: ${phone}`]);
  if (whatsapp) links.push([`https://wa.me/${digits(whatsapp).replace(/^\+/, '').replace(/^0/, '972')}`, 'וואטסאפ']);
  if (mail) links.push([`mailto:${mail.replace(/\s/g, '')}`, mail]);
  if (instagram) links.push([`https://instagram.com/${encodeURIComponent(instagram.replace(/^@|.*instagram\.com\/|\/.*$/g, ''))}`, 'אינסטגרם']);
  if (tiktok) links.push([`https://www.tiktok.com/@${encodeURIComponent(tiktok.replace(/^@|.*tiktok\.com\/@?|\/.*$/g, ''))}`, 'טיקטוק']);
  if (discord) links.push(/^(https:\/\/)?discord\.(gg|com)\//.test(discord)
    ? [discord.startsWith('https') ? discord : `https://${discord}`, 'דיסקורד'] : [null, `דיסקורד: ${discord}`]);
  return links;
}

function section({ key, value }, index) {
  const parts = value.split(LIST).filter(Boolean);
  let body;
  if (/שאלות|faq/i.test(key) && value.includes('?')) {
    body = parts.map((entry) => {
      const [, question, reply] = entry.match(/^([^?]*\?)\s*(.*)$/) ?? [null, entry, ''];
      return `<details><summary>${esc(question)}</summary><p>${esc(reply)}</p></details>`;
    }).join('');
  } else if (parts.length > 1) {
    const priced = parts.map((entry) => entry.match(/^(.*?)\s*[-–]\s*(\d[\d.,]*\s*(?:₪|ש"?ח|שקל(?:ים)?)?.*)$/));
    body = priced.every(Boolean)
      ? `<dl class="prices">${priced.map(([, title, price]) => `<div><dt>${esc(title)}</dt><dd>${esc(/^\d[\d.,]*$/.test(price) ? `${price} ₪` : price)}</dd></div>`).join('')}</dl>`
      : `<ul class="grid">${parts.map((entry) => {
        const url = /^https:\/\/\S+\.(png|jpe?g|gif|webp)$/i.test(entry);
        return url ? `<li class="photo"><img src="${esc(entry)}" alt="" loading="lazy"></li>` : `<li>${esc(entry)}</li>`;
      }).join('')}</ul>`;
  } else {
    body = `<p class="text">${esc(value)}</p>`;
  }
  return `<section id="s${index}"><h2>${esc(key)}</h2>${body}</section>`;
}

export const recognizesSite = (text) => /:/.test(text) || TYPES.some(({ test }) => test.test(text));

export function buildSite(text) {
  const items = parseList(text);
  const all = items.map((entry) => entry.text).join('\n');
  const typeText = take(items, /^(סוג|סוג האתר|type)$/i) ?? all;
  const type = TYPES.find(({ test }) => test.test(typeText)) ?? TYPES.at(-1);
  const name = (take(items, /^(שם|שם האתר|שם העסק|name)$/i) ?? 'האתר שלי').slice(0, 80);
  const tagline = take(items, /^(סלוגן|משפט|תיאור קצר|כותרת)$/i) ?? type.tagline;
  const colorText = take(items, /^(צבע|צבעים|color)$/i) ?? '';
  const color = COLORS.find(([word]) => colorText.includes(word))?.[1] ?? colorText.match(/#[0-9a-f]{6}\b/i)?.[0] ?? type.color;
  const dark = Boolean(type.dark) || /כהה|שחור|dark/i.test(all);
  const links = contacts(items);
  const sections = items.filter((entry) => entry.key);
  // שורות בלי כותרת, חוץ מהגדרות, מוצגות יחד כדי ששום דבר לא יאבד.
  const loose = items.filter((entry) => !entry.key && !/^(מצב )?(כהה|dark)$/i.test(entry.text) && !(entry.text.length < 25 && type.test.test(entry.text)));
  if (loose.length) sections.unshift({ key: 'עלינו', value: loose.map((entry) => entry.text).join(' | ') });
  const contact = type.contact ?? 'יצירת קשר';
  const target = links.length ? '#contact' : sections.length ? '#s0' : null;

  const html = `<!doctype html>
<html lang="he" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(name)}</title>
<meta name="description" content="${esc(tagline)}">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=${type.font.replace(/ /g, '+')}${type.font === 'Secular One' ? '' : ':wght@400;700'}&display=swap">
<style>
:root{--main:${color};--bg:${dark ? '#12141c' : '#fff'};--soft:${dark ? '#1c202c' : `color-mix(in srgb,${color} 7%,#fff)`};--ink:${dark ? '#f1f2f7' : '#1b1d24'};--mute:${dark ? '#aeb4c5' : '#555b6b'};--r:${type.shape === 'round' ? '20px' : type.shape === 'cut' ? '4px' : '10px'}}
*{box-sizing:border-box;margin:0}
html{scroll-behavior:smooth}
body{font:18px/1.65 "${type.font}",Arial,sans-serif;background:var(--bg);color:var(--ink);overflow-wrap:anywhere}
nav,section,.hero>div,footer{width:min(1040px,100% - 40px);margin-inline:auto}
nav{display:flex;flex-wrap:wrap;gap:8px 24px;align-items:center;padding:18px 0}
nav b{margin-inline-end:auto;font-size:1.15rem}
a{color:inherit}
nav a{text-decoration:none;color:var(--mute)}
nav a:hover{color:var(--ink);text-decoration:underline}
.hero{background:var(--main);color:#fff;padding:clamp(64px,12vw,130px) 0${type.shape === 'cut' ? ';clip-path:polygon(0 0,100% 0,100% 88%,0 100%)' : ''}}
h1{font-size:clamp(2.5rem,8vw,5rem);line-height:1.08;text-wrap:balance}
.hero p{font-size:1.3rem;margin:18px 0 30px;max-width:34ch}
.button{display:inline-block;background:#fff;color:#1b1d24;padding:12px 26px;border-radius:var(--r);text-decoration:none;font-weight:700}
section{padding:60px 0 0}
h2{font-size:1.9rem;line-height:1.2;margin-bottom:22px}
.text{max-width:62ch;font-size:1.1rem}
.grid{list-style:none;padding:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(min(220px,100%),1fr));gap:14px}
.grid li{background:var(--soft);padding:22px;border-radius:var(--r);font-weight:700}
.grid .photo{padding:0;overflow:hidden}
.photo img{display:block;width:100%;aspect-ratio:4/3;object-fit:cover}
.prices div{display:flex;justify-content:space-between;gap:20px;padding:14px 0;border-bottom:1px solid color-mix(in srgb,var(--ink) 18%,transparent)}
.prices dd{font-weight:700;white-space:nowrap}
details{padding:14px 0;border-bottom:1px solid color-mix(in srgb,var(--ink) 18%,transparent)}
summary{cursor:pointer;font-weight:700}
.links{display:flex;flex-wrap:wrap;gap:12px}
.links>*{background:var(--soft);padding:12px 20px;border-radius:var(--r)}
footer{padding:70px 0 30px;color:var(--mute)}
:focus-visible{outline:3px solid var(--main);outline-offset:3px}
.hero :focus-visible{outline-color:#fff}
@media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
</style>
</head>
<body>
<nav><b>${esc(name)}</b>${sections.slice(0, 5).map((s, i) => `<a href="#s${i}">${esc(s.key)}</a>`).join('')}${links.length ? `<a href="#contact">${contact}</a>` : ''}</nav>
<header class="hero"><div><h1>${esc(name)}</h1><p>${esc(tagline)}</p>${target ? `<a class="button" href="${target}">${links.length ? contact : esc(sections[0].key)}</a>` : ''}</div></header>
<main>
${sections.map(section).join('\n')}
${links.length ? `<section id="contact"><h2>${contact}</h2><div class="links">${links.map(([href, label]) => (href ? `<a href="${esc(href)}">${esc(label)}</a>` : `<span>${esc(label)}</span>`)).join('')}</div></section>` : ''}
</main>
<footer>© ${new Date().getFullYear()} ${esc(name)}</footer>
</body>
</html>
`;
  return {
    name, file: Buffer.from(html), fileName: fileName(name, 'html'),
    included: [type.label, ...sections.map((s) => s.key), ...(links.length ? [contact] : [])],
    missing: [],
  };
}
