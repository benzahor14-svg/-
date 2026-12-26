// כל מה שרוצים לשנות בשרת נמצא כאן: רולים, חדרים וטקסטים.
import { PermissionFlagsBits as P } from 'discord.js';

export const BOT_NAME = 'Eilat City';
export const COLOR = 0x1fa2d6;
// המספר מהקישור של המשחק (roblox.com/games/המספר), למספר השחקנים בפרופיל של הבוט. 0 = עוד לא חובר
export const GAME = { place: 129441376908769 };

// מהגבוה לנמוך. perms = הרשאות בכל השרת.
export const ROLES = [
  { key: 'owner', name: '👑 Owner', color: 0xe02424, perms: [P.Administrator] },
  {
    key: 'coowner', name: '💎 Co-Owner', color: 0x8b3fd9, perms: [
      P.ManageGuild, P.ManageRoles, P.ManageChannels, P.ManageMessages, P.ManageNicknames, P.ManageWebhooks,
      P.ManageGuildExpressions, P.ManageEvents, P.ManageThreads, P.KickMembers, P.BanMembers, P.ModerateMembers,
      P.ViewAuditLog, P.MentionEveryone, P.MuteMembers, P.DeafenMembers, P.MoveMembers,
    ],
  },
  { key: 'management', name: '🛡️ Management', color: 0x1f3a8a, perms: [P.ManageChannels, P.ManageRoles] },
  { key: 'headadmin', name: '⚙️ Head Admin', color: 0xf08a1c, perms: [P.ManageMessages, P.KickMembers, P.BanMembers, P.ModerateMembers, P.ManageNicknames] },
  { key: 'admin', name: '🔨 Admin', color: 0x8f1010, perms: [P.KickMembers, P.BanMembers, P.ManageMessages] },
  { key: 'moderator', name: '🛡️ Moderator', color: 0x2fa84f, perms: [P.ModerateMembers, P.ManageMessages] },
  { key: 'support', name: '🎫 Support Team', color: 0x5cc8f2, perms: [] },
  { key: 'police', name: '👮 Police', color: 0x2f6fed, perms: [] },
  { key: 'ems', name: '🚑 EMS', color: 0xffffff, perms: [] },
  { key: 'taxi', name: '🚕 Taxi Driver', color: 0xf7d21e, perms: [] },
  { key: 'vip', name: '⭐ VIP', color: 0xd4a017, perms: [] },
  { key: 'creator', name: '🎥 Content Creator', color: 0xff6fb5, perms: [] },
  { key: 'bots', name: '🤖 Bots', color: 0x8a9099, perms: [] },
  { key: 'member', name: '👤 Member', color: 0, perms: [] },
];

// הצוות רואה וכותב בכל החדרים
export const STAFF = ['owner', 'coowner', 'management', 'headadmin', 'admin', 'moderator'];

// see: מי רואה ('all' = גם מי שעוד לא אומת). write: מי כותב. הצוות תמיד נכלל.
const M = ['member'];
const read = (key, name, see = M) => ({ key, name, see, write: [] });
const chat = (key, name, see = M) => ({ key, name, see, write: see });
const voice = (key, name, see = M) => ({ key, name, see, write: see, voice: true });
export const CATEGORIES = [
  { name: '📌・INFORMATION', channels: [
    read('announcements', '📢・announcements'),
    read('rules', '📜・server-rules', 'all'),
    read('welcome', '👋・welcome', 'all'),
    chat('verify', '✅・roblox-username', 'all'),
    read('info', '📋・city-information'),
    read('status', '📡・status'),
    read('gift', '🎁・game-code'),
    read('leaks', '🤫・leaks'),
  ] },
  { name: '🏙️・EILAT CITY', channels: [
    chat('general', '💬・general-chat'),
    chat('cars', '🚘・cars'),
    chat('houses', '🏠・houses'),
    chat('police', '👮・police', ['police']),
    chat('ems', '🚑・medical-center', ['ems']),
    chat('jobs', '💼・jobs'),
    chat('screenshots', '📸・game-screenshots'),
    chat('creators', '🎥・content-creators', ['creator']),
    read('creatorinfo', '🎬・become-a-creator'),
  ] },
  { name: '🎮・GAMING', channels: [
    chat('lfp', '🎮・looking-for-players'),
    chat('meetups', '📍・meetups'),
    read('events', '🏆・events'),
    voice('voice', '🔊・voice-chat'),
  ] },
  { name: '🛡️・STAFF', channels: [
    chat('staffchat', '🛡️・staff-chat', []),
    chat('staffreports', '📩・staff-reports', []),
    chat('reports', '📝・player-reports', []),
    chat('staffroom', '🔒・staff-room', []),
    chat('requests', '✅・verify-requests', []),
    chat('logs', '🤖・bot-logs', []),
  ] },
  { name: '🎫・SUPPORT', key: 'support', channels: [
    read('ticket', '🎫・open-a-ticket', ['member', 'support']),
    chat('help', '❓・help', ['member', 'support']),
    chat('contact', '📬・contact-staff', ['member', 'support']),
  ] },
  { name: '💎・VIP', channels: [
    chat('vip', '💎・vip-chat', ['vip']),
    chat('viproom', '👑・vip-room', ['vip']),
  ] },
  { name: '📊・STATS', channels: [
    { key: 'statMembers', name: '👥 חברים', stat: true, voice: true, see: 'all', write: [] },
    { key: 'statVerified', name: '✅ מאומתים', stat: true, voice: true, see: 'all', write: [] },
  ] },
];

export const SECURITY = {
  spamMessages: 6, spamSeconds: 6, // יותר מזה = ספאם
  timeoutMinutes: 5,
  maxMentions: 5,
  newAccountDays: 7, // חשבון צעיר מזה מסומן לצוות
};

export const TEXT = {
  welcomeTitle: '👋 WELCOME TO EILAT CITY! 🏙️',
  welcome: (verify) => `ברוכים הבאים לשרת הרשמי של **Eilat City Roblox**!

כדי לקבל גישה לשרת, יש לבצע אימות:
1. היכנסו לחדר ${verify}.
2. רשמו את שם המשתמש שלכם ברובלוקס.
3. הבוט בודק את השם ונותן לכם מיד את הרול Member.

🎮 Have fun and enjoy Eilat City!`,
  verify: 'כתבו כאן **רק** את שם המשתמש שלכם ברובלוקס (באנגלית, בלי @).\nהבוט יאשר אתכם לבד תוך כמה שניות.',
  rules: `1. מכבדים את כולם. בלי קללות, איומים או גזענות.
2. בלי ספאם ובלי פרסום של שרתים אחרים.
3. לא מפרסמים פרטים אישיים, שלכם או של אחרים.
4. לא מבקשים ולא נותנים סיסמאות. הצוות לעולם לא יבקש סיסמה.
5. מדברים בכל נושא בחדר שלו.
6. יש בעיה? פותחים טיקט, לא רבים בצ'אט.`,
  info: 'Eilat City הוא משחק תפקידים ברובלוקס: תעודת זהות, רכבים, משטרה ועוד.\nעדכונים יתפרסמו בחדר ההודעות.',
  gift: 'מגיעה לכם מתנה במשחק: **₪10,000**!\n\n1. לחצו על הכפתור וקבלו קוד אישי. רק אתם רואים אותו.\n2. במשחק פותחים "הדברים שלי" (B) ומקלידים את הקוד.\n\nלכל אחד יש קוד אחר. הוא עובד רק בחשבון הרובלוקס שלכם, ורק פעם אחת.',
  leaks: 'כאן רואים לפני כולם מה מגיע ל-Eilat City: רכבים חדשים, מקומות חדשים ועדכונים שעוד לא יצאו. 👀\n\nרק הצוות מפרסם כאן, וכולם יכולים לראות.',
  ticket: 'צריכים עזרה? לחצו על הכפתור, ייפתח חדר פרטי שרק אתם והצוות רואים.',
};
