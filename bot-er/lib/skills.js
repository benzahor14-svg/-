// Single source for the skills: the site lists them, setup registers their
// commands, and lib/handlers.js answers them.
export const PERM = {
  KICK: 1n << 1n, BAN: 1n << 2n, ADMIN: 1n << 3n, VIEW: 1n << 10n, SEND: 1n << 11n,
  MANAGE_MESSAGES: 1n << 13n, EMBED: 1n << 14n, HISTORY: 1n << 16n, MANAGE_GUILD: 1n << 5n,
  MANAGE_ROLES: 1n << 28n, MANAGE_THREADS: 1n << 34n, PRIVATE_THREADS: 1n << 36n,
  SEND_IN_THREADS: 1n << 38n, TIMEOUT: 1n << 40n,
};

const STRING = 3, INT = 4, USER = 6, ROLE = 8;
const opt = (type, name, description, required = false, extra = {}) => ({ type, name, description, required, ...extra });
const cmd = (name, description, options = [], perm) => ({ name, description, options, perm });

export const SKILLS = [
  {
    id: 'moderation', name: 'ניהול שרת', about: 'מחיקת הודעות, השתקה, הרחקה וחסימה',
    preview: { command: '/timeout user:נועם minutes:10', reply: 'נועם הושתק ל־10 דקות.' },
    bot: [PERM.KICK, PERM.BAN, PERM.TIMEOUT, PERM.MANAGE_MESSAGES, PERM.HISTORY],
    commands: [
      cmd('clear', 'מחיקת הודעות אחרונות בערוץ', [opt(INT, 'amount', 'כמה הודעות למחוק', true, { min_value: 1, max_value: 100 })], PERM.MANAGE_MESSAGES),
      cmd('timeout', 'השתקת משתמש לזמן קצוב', [opt(USER, 'user', 'את מי להשתיק', true), opt(INT, 'minutes', 'לכמה דקות', true, { min_value: 1, max_value: 40320 }), opt(STRING, 'reason', 'סיבה', false, { max_length: 300 })], PERM.TIMEOUT),
      cmd('kick', 'הרחקת משתמש מהשרת', [opt(USER, 'user', 'את מי להרחיק', true), opt(STRING, 'reason', 'סיבה', false, { max_length: 300 })], PERM.KICK),
      cmd('ban', 'חסימת משתמש מהשרת', [opt(USER, 'user', 'את מי לחסום', true), opt(STRING, 'reason', 'סיבה', false, { max_length: 300 })], PERM.BAN),
      cmd('unban', 'ביטול חסימה', [opt(STRING, 'user_id', 'מזהה המשתמש', true, { min_length: 17, max_length: 20 })], PERM.BAN),
    ],
  },
  {
    id: 'tickets', name: 'פניות לצוות', about: 'כפתור שפותח שיחה פרטית עם הצוות',
    preview: { command: '/ticket-panel role:צוות', reply: 'צריכים עזרה? לחצו כדי לפתוח פנייה פרטית לצוות.', button: 'פתיחת פנייה' },
    bot: [PERM.PRIVATE_THREADS, PERM.SEND_IN_THREADS, PERM.MANAGE_THREADS],
    commands: [cmd('ticket-panel', 'פרסום כפתור לפתיחת פניות בערוץ הזה', [opt(ROLE, 'role', 'התפקיד של הצוות שמטפל בפניות', true), opt(STRING, 'text', 'הטקסט מעל הכפתור', false, { max_length: 1000 })], PERM.MANAGE_GUILD)],
  },
  {
    id: 'roles', name: 'תפקידים בלחיצה', about: 'כפתור שנותן או מסיר תפקיד',
    preview: { command: '/role-panel role:גיימרים', reply: 'לחצו כדי לקבל או להסיר את התפקיד גיימרים.', button: 'גיימרים' },
    bot: [PERM.MANAGE_ROLES],
    commands: [cmd('role-panel', 'פרסום כפתור שנותן תפקיד', [opt(ROLE, 'role', 'התפקיד שיינתן בלחיצה', true), opt(STRING, 'text', 'הטקסט מעל הכפתור', false, { max_length: 1000 })], PERM.MANAGE_ROLES)],
  },
  {
    id: 'announce', name: 'הודעות וסקרים', about: 'הכרזות מעוצבות וסקרים מובנים',
    preview: { command: '/announce title:טורניר text:מתחילים בשמונה', reply: 'טורניר\nמתחילים בשמונה' },
    bot: [PERM.EMBED],
    commands: [
      cmd('announce', 'שליחת הכרזה מעוצבת בשם הבוט', [opt(STRING, 'title', 'כותרת', true, { max_length: 200 }), opt(STRING, 'text', 'תוכן ההכרזה', true, { max_length: 3000 })], PERM.MANAGE_MESSAGES),
      cmd('poll', 'פתיחת סקר', [opt(STRING, 'question', 'השאלה', true, { max_length: 300 }), opt(STRING, 'answers', 'תשובות מופרדות בפסיק, בין 2 ל־10', true, { max_length: 600 }), opt(INT, 'hours', 'לכמה שעות', false, { min_value: 1, max_value: 168 })], PERM.MANAGE_MESSAGES),
    ],
  },
  {
    id: 'fun', name: 'משחקים', about: 'הטלת מטבע, קוביות, בחירה וכדור קסם',
    preview: { command: '/choose options:פיצה, סושי, המבורגר', reply: 'בחרתי: סושי' },
    bot: [],
    commands: [
      cmd('coin', 'הטלת מטבע'),
      cmd('dice', 'הטלת קובייה', [opt(INT, 'sides', 'כמה פאות, ברירת מחדל 6', false, { min_value: 2, max_value: 1000 })]),
      cmd('choose', 'הבוט בוחר במקומכם', [opt(STRING, 'options', 'אפשרויות מופרדות בפסיק', true, { max_length: 600 })]),
      cmd('8ball', 'שאלה לכדור הקסם', [opt(STRING, 'question', 'השאלה', true, { max_length: 300 })]),
    ],
  },
  {
    id: 'info', name: 'מידע', about: 'פרטים על השרת, על משתמשים ועל הבוט',
    preview: { command: '/server', reply: 'הקהילה שלנו\n248 חברים, 14 תפקידים' },
    bot: [],
    commands: [
      cmd('ping', 'בדיקה שהבוט פעיל'),
      cmd('server', 'פרטים על השרת'),
      cmd('user', 'פרטים על משתמש', [opt(USER, 'user', 'ברירת מחדל: אתם')]),
      cmd('avatar', 'תמונת הפרופיל בגדול', [opt(USER, 'user', 'ברירת מחדל: אתם')]),
    ],
  },
];

export const COMMANDS = new Map(SKILLS.flatMap((s) => s.commands.map((c) => [c.name, c])));

export function registration(ids) {
  return SKILLS.filter((s) => ids.includes(s.id)).flatMap((s) => s.commands).map(({ name, description, options, perm }) => ({
    type: 1, name, description, options, contexts: [0], integration_types: [0],
    default_member_permissions: perm ? String(perm) : null,
  }));
}

export function invitePermissions(ids) {
  const base = PERM.VIEW | PERM.SEND;
  return String(SKILLS.filter((s) => ids.includes(s.id)).flatMap((s) => s.bot).reduce((a, b) => a | b, base));
}
