// ההודעות הקבועות שנשלחות פעם אחת לחדרי המידע.
import { AttachmentBuilder, EmbedBuilder } from 'discord.js';
import { fileURLToPath } from 'node:url';
import { buyerPanel, helperPanel, shopPanel } from './tickets.js';
import { ROOMS } from './template.js';

export const BOT_DESCRIPTION = 'היי, אני בלוקי 👋 הבוט של רובלוקס ישראל 🇮🇱\n'
  + '🎮 בונה משחקי רובלוקס ואתרים ועורך סרטונים, לבעלי הרול 🛒 קנו\n🎫 פותח טיקטים\n💬 עונה על שאלות\n🛡️ עוזר לצוות לשמור על השרת\nכל הפקודות: /עזרה';

const embed = (title, description, color = 0x3498db) =>
  new EmbedBuilder().setTitle(title).setDescription(description).setColor(color);
const luaFile = (name) => new AttachmentBuilder(fileURLToPath(new URL(`./builder/lua/${name}.luau`, import.meta.url)), { name: `${name}.lua` });

const example = (file) => new AttachmentBuilder(fileURLToPath(new URL(`../assets/examples/${file}`, import.meta.url)), { name: file });
const picture = (title, description, name, color) => embed(title, description, color).setImage(`attachment://${name}.jpg`);
/** כמה תמונות באותו embed: דיסקורד מחבר embeds עם אותה כתובת לגלריה. */
const gallery = (title, description, names, url) => names.map((name, index) => (index
  ? new EmbedBuilder() : embed(title, description, 0xffb300)).setURL(url).setImage(`attachment://${name}.jpg`));
const GAMES = ['game-obby', 'game-tycoon', 'game-simulator', 'game-survival'];
const SITES = ['site-gaming', 'site-barber', 'site-party'];
const ADDONS = {
  doubleJump: ['🦘 קפיצה כפולה', 'קופצים עוד פעם באוויר.\n`doubleJump.lua` ב-StarterPlayerScripts (LocalScript)'],
  sprint: ['🏃 ריצה', 'מחזיקים Shift ורצים מהר.\n`sprint.lua` ב-StarterPlayerScripts (LocalScript)'],
  dayNight: ['🌗 יום ולילה', 'השמש זזה והלילה יורד לבד.\n`dayNight.lua` ב-ServerScriptService (Script)'],
  pet: ['🐥 חיית מחמד', 'חיה שעפה ליד כל שחקן.\n`pet.lua` ב-ServerScriptService (Script)'],
  coins: ['🪙 מטבעות', 'נוגעים במטבע ומקבלים נקודה.\n`coins.lua` ב-ServerScriptService (Script). צריך תיקייה Coins ב-Workspace, וטבלת מובילים עם Coins'],
};

export const POSTS = {
  '👋・ברוכים-הבאים': [{ embeds: [embed('👋 ברוכים הבאים לרובלוקס ישראל 🇮🇱',
    'כאן משחקים, בונים ומדברים על רובלוקס בעברית.\n\n'
    + '📜 קודם קוראים את **📜・חוקים**\n💬 מדברים ב-**💬・צאט-כללי**\n👥 מוצאים עם מי לשחק ב-**👥・מחפשים-שחקנים**\n'
    + '🎒 לוקחים מדריכים וסקריפטים ב-**משאבים ליוצרים**\n🤖 שואלים את בלוקי ב-**🤖・עוזר-בלוקי**')] }],
  '📜・חוקים': [{ embeds: [embed('📜 חוקי השרת', [
    '**1. מכבדים את כולם.** בלי קללות, השפלות, גזענות, איומים או חרם.',
    '**2. שומרים על הפרטיות.** לא מפרסמים שם מלא, כתובת, טלפון, בית ספר או תמונות, לא שלכם ולא של אחרים.',
    '**3. לא מוסרים סיסמאות או קודים.** גם לא למי שאומר שהוא מהצוות. הצוות לעולם לא יבקש סיסמה.',
    '**4. בלי הונאות.** אסור לפרסם "רובקס בחינם", קישורים חשודים, או לרמות בטריידים.',
    '**5. בלי האקים.** אסור לשתף אקספלויטים, וירוסים, DDoS או כל דבר שפוגע באחרים.',
    '**6. תוכן שמתאים לכולם.** בלי תוכן מיני, אלים או מפחיד, גם בתמונות, בשמות ובחדרי הקול.',
    '**7. בלי ספאם.** לא מציפים הודעות, אימוג\'ים או תיוגים.',
    '**8. בלי פרסום ומכירות** בלי אישור מהצוות, גם לא בהודעות פרטיות.',
    '**9. כותבים בחדר המתאים.**',
    '**10. לא לוקחים קרדיט על עבודה של אחרים.**',
    '**11. קניות רק דרך טיקט.** מתחת לגיל 18 צריך אישור מהורה לפני תשלום.',
    '**12. מקשיבים לצוות.** לא מסכימים עם החלטה? פונים בפרטי ובכבוד.',
    '**13. דיסקורד מיועד לגיל 13 ומעלה**, ותנאי השימוש של דיסקורד ורובלוקס חלים גם כאן.',
  ].join('\n\n') + '\n\n**מה קורה כשעוברים על החוקים:** אזהרה, השתקה, הרחקה או באן, לפי החומרה.\n\n'
    + 'מישהו מציק או מבקש משהו לא נעים? מצלמים מסך, חוסמים, ופונים לצוות ולמבוגר שסומכים עליו.', 0xe74c3c)] }],
  [ROOMS.shop]: [{ embeds: [embed('🛒 רשימת המכירות',
    '**🛒 הרול "קנו": 15 ₪**\n\nמה מקבלים:\n'
    + '🎮 **בוט שבונה לכם משחק רובלוקס** תוך דקות: אובי, טייקון, סימולטור, הישרדות או איסוף מטבעות, עם תוספות שבוחרים\n'
    + '🌐 **בוט שבונה לכם אתר** תוך דקות: עסק, חנות, גיימינג, תיק עבודות או אירוע\n'
    + '🎬 **בוט שעורך לכם סרטונים**: אדיט לפי הקצב, זום, הבזקים, ולוסיטי, צבעי קולנוע, כתוביות בעברית ומוזיקה. עד 40 שניות, מוכן לטיקטוק או ליוטיוב\n'
    + '📁 גישה לאזור הקונים, טיקט פרטי וקבצים להורדה\n\n'
    + 'הבוט בונה לפי הרשימה שלכם. מה שהוא לא הצליח לבנות, הוא יגיד לכם. דוגמאות בהמשך 👇\n\n'
    + '**איך משלמים:** קשקש או PayBox Young, רק דרך טיקט קנייה.\n⚠️ מתחת לגיל 18? צריך אישור מהורה.', 0xffb300)],
    components: [shopPanel()] },
  { embeds: [
    ...gallery('🎮 דוגמאות למשחקים', 'הדמיה של מפות שהבוט בנה. ב-Roblox Studio התאורה והדמות נראות אחרת.', GAMES, 'https://create.roblox.com/'),
    ...gallery('🌐 דוגמאות לאתרים', 'צילומים של אתרים שהבוט בנה. השמות לדוגמה בלבד.', SITES, 'https://roblox-israel-bot.vercel.app/'),
  ], files: [...GAMES, ...SITES].map((name) => example(`${name}.jpg`)) },
  { content: '🎬 **דוגמה לעריכת סרטון** שהבוט עשה (אובי שהבוט בנה, עם ביט מקורי).\n⚠️ יש בסרטון הבזקי אור.', files: [example('video.mp4')] }],
  [ROOMS.buyers]: [{ embeds: [embed('🤖 בונים פרויקט',
    'בוחרים מה לבנות ונפתח לכם טיקט פרטי.\n\n1. בטיקט לוחצים על 📝 וכותבים רשימה של מה שרוצים. לסרטון מעלים שם גם את הקבצים.\n2. הבוט שולח קובץ להורדה. זה יכול לקחת כמה דקות.\n3. לוחצים 🔒 או כותבים `/סגור`, והטיקט נסגר לבד.', 0xffb300)],
    components: [buyerPanel()] }],
  [ROOMS.helper]: [{ embeds: [embed('🤖 שואלים את בלוקי',
    'לוחצים על הכפתור או כותבים `/שאלה`, ואני עונה. למשל:\n• איך מוסיפים מוזיקה למשחק?\n• איך שומרים נתונים?\n• איך קונים?\n\nאני עונה לפי משפטים שלימדו אותי, אז לפעמים לא אדע. הצוות יכול ללמד אותי עוד.')],
    components: [helperPanel()] }],
  '📚・מדריכים': [{ embeds: [
    embed('📚 צעדים ראשונים ב-Roblox Studio',
      '1. מורידים את Studio מ-https://create.roblox.com ופותחים Baseplate.\n2. מפעילים בתפריט Window את Explorer, Properties ו-Output.\n'
      + '3. **Script** ב-ServerScriptService רץ בשרת. **LocalScript** ב-StarterPlayerScripts רץ אצל השחקן.\n4. לוחצים Play כדי לבדוק. שגיאות מופיעות ב-Output.\n\n'
      + 'מדריכים רשמיים: [התחלה](https://create.roblox.com/docs/tutorials) | [Luau](https://create.roblox.com/docs/luau) | [סקריפטים](https://create.roblox.com/docs/scripting) | [שמירת נתונים](https://create.roblox.com/docs/cloud-services/data-stores)'),
    picture('🏆 טבלת מובילים', 'Script בתוך ServerScriptService:\n```lua\ngame.Players.PlayerAdded:Connect(function(player)\n\tlocal stats = Instance.new("Folder")\n\tstats.Name = "leaderstats"\n\tstats.Parent = player\n\n\tlocal coins = Instance.new("IntValue")\n\tcoins.Name = "Coins"\n\tcoins.Parent = stats\nend)\n```', 'leaderboard'),
    picture('🔥 בלוק לבה', 'Script בתוך ה-Part:\n```lua\nscript.Parent.Touched:Connect(function(hit)\n\tlocal humanoid = hit.Parent:FindFirstChildOfClass("Humanoid")\n\tif humanoid then\n\t\thumanoid.Health = 0\n\tend\nend)\n```', 'lava'),
    embed('🛡️ כלל חשוב', 'לעולם לא סומכים על מה שמגיע מהשחקן. מחירים, מטבעות ופרסים מחשבים ובודקים רק בשרת.'),
  ], files: ['leaderboard.jpg', 'lava.jpg'].map(example) }],
  '🧩・תוספות-למשחקים': [{ embeds: [embed('🧩 סקריפטים מוכנים להורדה',
    'מורידים, מעתיקים לתוך סקריפט חדש ב-Studio, ומשנים את המספרים בשורות הראשונות.\n\n'
    + 'התמונות הן הדמיה, כדי שתראו מה כל תוספת עושה.\n\n'
    + 'עוד מודלים: https://create.roblox.com/store/models. לפני שמשתמשים במודל חינמי בודקים אילו סקריפטים יש בו.'),
  ...Object.entries(ADDONS).map(([name, [title, text]]) => picture(title, text, name))],
    files: Object.keys(ADDONS).flatMap((name) => [luaFile(name), example(`${name}.jpg`)]) }],
  '🎵・מוזיקה-וסאונד': [{ embeds: [embed('🎵 מוזיקה וסאונד למשחק',
    '1. מחפשים סאונד ב-https://create.roblox.com/store/audio\n2. מעתיקים את ה-ID (המספר).\n3. שמים אותו ב-`SOUND_ID` בקובץ המצורף, בתוך Script ב-ServerScriptService.\n\n'
    + 'אפשר גם ישר מ-Studio: Toolbox ואז Audio.\n⚠️ לא מעלים שירים של אמנים בלי רישיון, כי רובלוקס מוחקת אותם. [הסבר רשמי](https://create.roblox.com/docs/audio/assets)')],
    files: [luaFile('music')] }],
};

/** שולח את ההודעות הקבועות, או מעדכן אותן אם כבר נשלחו. */
export async function publishContent(guild, onProgress = () => {}) {
  for (const [name, posts] of Object.entries(POSTS)) {
    const channel = guild.channels.cache.find((c) => c.name === name);
    if (!channel) throw new Error(`החדר ${name} לא נמצא`);
    const messages = await channel.messages.fetch({ after: '0', limit: 50 });
    const mine = [...messages.filter((m) => m.author.id === guild.client.user.id && !m.interactionMetadata && !m.reference).values()]
      .sort((a, b) => a.createdTimestamp - b.createdTimestamp);
    for (const [index, post] of posts.entries()) {
      if (mine[index]) await mine[index].edit({ ...post, attachments: [] });
      else await channel.send(post);
    }
    onProgress(`✉️ ${name}`);
  }
}
