// כל מה שהבוט יוצר מוגדר כאן. אפשר לערוך שמות, צבעים, חדרים והרשאות.
import { PermissionFlagsBits as P } from 'discord.js';

export const BUYER_ROLE = '🛒 קנו';
export const MANAGER_ROLES = ['👑 בעלים', '🛡️ מנהל'];
export const ROOMS = {
  shop: '🛒・מכירות', buyers: '🤖・בניית-פרויקט', helper: '🤖・עוזר-בלוקי', log: '🧾・יומן-מכירות', data: '🗄️・נתוני-בוט',
};
export const SHOP_CATEGORY = '🛒 חנות';
export const BUYERS_CATEGORY = '🤖 אזור הקונים';

export const SERVER_NAME = 'רובלוקס ישראל 🇮🇱';

const MODERATE = [P.ManageMessages, P.ModerateMembers, P.MuteMembers, P.MoveMembers];

// מהרול הגבוה לנמוך. staff = רואה את חדרי הצוות וכותב בחדרי מידע.
export const ROLES = [
  { name: '👑 בעלים', color: 0xf1c40f, hoist: true, staff: true,
    permissions: [...MODERATE, P.KickMembers, P.BanMembers, P.ManageChannels, P.ManageRoles, P.ManageGuild, P.MentionEveryone] },
  { name: '🛡️ מנהל', color: 0xe74c3c, hoist: true, staff: true,
    permissions: [...MODERATE, P.KickMembers, P.BanMembers, P.ManageChannels, P.MentionEveryone] },
  { name: '🔨 מפקח', color: 0xe67e22, hoist: true, staff: true,
    permissions: [...MODERATE, P.KickMembers] },
  { name: '🤝 צוות תמיכה', color: 0x2ecc71, hoist: true, staff: true, permissions: [P.ModerateMembers] },
  { name: BUYER_ROLE, color: 0xffb300, hoist: true },
  { name: '💻 מפתח רובלוקס', color: 0x3498db, hoist: true },
  { name: '🎨 יוצר תוכן', color: 0x9b59b6, hoist: true },
  { name: '💎 בוסטר', color: 0xff73fa, hoist: true },
  { name: '⭐ ותיק', color: 0x1abc9c, hoist: true },
  { name: '🎮 שחקן', color: 0x95a5a6, hoist: true },
  { name: '🔔 עדכונים', color: 0 },
  { name: '🎁 הגרלות', color: 0 },
];

// access: ללא = פתוח לכולם, 'readonly' = רק הצוות כותב, 'staff' = רק הצוות רואה,
// 'buyers' = רק מי שקנה רואה.
// 'bot' = רק הבוט ואדמינים. אפשר לתת גישה אחרת לחדר אחד כפריט שלישי.
// בחדרי טקסט דיסקורד לא מאפשר רווחים, לכן משתמשים במקף.
export const CATEGORIES = [
  { name: '📌 מידע', access: 'readonly', text: [
    ['👋・ברוכים-הבאים', 'ברוכים הבאים לרובלוקס ישראל!'],
    ['📜・חוקים', 'חוקי השרת'],
    ['📢・הודעות', 'הודעות חשובות מהצוות'],
    ['🆕・עדכוני-רובלוקס', 'חדשות ועדכונים מעולם רובלוקס'],
    ['🎁・הגרלות', 'הגרלות ופרסים'],
  ] },
  { name: SHOP_CATEGORY, access: 'readonly', text: [
    [ROOMS.shop, 'רשימת המכירות ופתיחת טיקט קנייה'],
  ] },
  { name: BUYERS_CATEGORY, access: 'buyers', text: [
    [ROOMS.buyers, 'פותחים כאן טיקט, והבוט בונה משחק או אתר ושולח קובץ להורדה'],
  ] },
  { name: '💬 קהילה', text: [
    [ROOMS.helper, 'שואלים את בלוקי שאלות על השרת ועל רובלוקס'],
    ['💬・צאט-כללי', 'מדברים על הכול'],
    ['🙋・הכירו-אותי', 'ספרו קצת על עצמכם, בלי פרטים אישיים'],
    ['📸・תמונות-וסרטונים', 'צילומי מסך וקליפים'],
    ['😂・ממים', 'ממים מצחיקים'],
    ['🤖・פקודות-בוטים', 'משתמשים כאן בפקודות של בוטים'],
  ] },
  { name: '🎮 רובלוקס', text: [
    ['🎮・צאט-רובלוקס', 'הכול על רובלוקס'],
    ['👥・מחפשים-שחקנים', 'מוצאים עם מי לשחק'],
    ['🕹️・המלצות-למשחקים', 'משחקים שווים שכדאי לנסות'],
    ['👕・אווטארים-וסקינים', 'מראים את האווטאר שלכם'],
    ['🔄・טריידים', 'החלפות בין שחקנים. לא מוסרים סיסמאות לאף אחד!'],
  ] },
  { name: '🛠️ פיתוח', text: [
    ['💻・סקריפטים', 'עזרה ב-Lua וב-Roblox Studio'],
    ['🏗️・בנייה-ועיצוב', 'מפות, מודלים וממשקים'],
    ['🚀・המשחקים-שלכם', 'מפרסמים משחקים שיצרתם'],
  ] },
  { name: '🎒 משאבים ליוצרים', access: 'readonly', text: [
    ['📚・מדריכים', 'מדריכים לסקריפטרים ולבונים'],
    ['🧩・תוספות-למשחקים', 'סקריפטים מוכנים שאפשר להוסיף למשחק שלכם'],
    ['🎵・מוזיקה-וסאונד', 'איפה מוצאים מוזיקה ואיך מוסיפים אותה למשחק'],
  ] },
  { name: '🆘 עזרה', text: [
    ['❓・שאלות-ועזרה', 'שואלים והקהילה עונה'],
    ['💡・הצעות', 'רעיונות לשיפור השרת'],
  ] },
  { name: '🔊 חדרי קול', voice: [
    ['🔊 כללי'], ['🎮 משחקים 1'], ['🎮 משחקים 2'], ['👥 זוג', 2], ['👥 רביעייה', 4], ['🎵 מוזיקה'],
  ] },
  { name: '🔒 צוות', access: 'staff', text: [
    ['🔒・צאט-צוות', 'דיונים פנימיים של הצוות'],
    [ROOMS.log, 'כל קנייה שאושרה נרשמת כאן'],
    [ROOMS.data, 'הבוט שומר כאן אזהרות ותשובות שלמד. לא למחוק.', 'bot'],
    ['📋・דיווחים', 'מעקב אחרי דיווחים ועונשים'],
  ], voice: [['🔒 ישיבת צוות']] },
];
