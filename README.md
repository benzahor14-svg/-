# סמי עופר – משחק רובלוקס

**להורדה:** `SammyOfer.rbxl` – פותחים עם Roblox Studio (‏File ← Open from File), לוחצים Play.

- הגדרות (מנהלים, צבעים, קריאות, מזהי חולצות): `src/shared/Config.luau`, או `ReplicatedStorage > Config` בתוך Studio.
- בנייה מחדש: `lune run build/build.luau` · בדיקות: `lune run tests/smoke.luau`

## 14 הקבוצות (ליגת העל 2026/27)

| מקור | מה נלקח ממנו |
|---|---|
| [וואלה – טבלת 2026/27](https://mundial.walla.co.il/league/2913), [באולם](https://baolam.co.il/israeli-premier-league-football-2026-27/) | רשימת הקבוצות |
| ויקיפדיה: [נתניה](https://en.wikipedia.org/wiki/Maccabi_Netanya_F.C.), [הפועל חיפה](https://en.wikipedia.org/wiki/Hapoel_Haifa_F.C.), [הפועל ירושלים](https://en.wikipedia.org/wiki/Hapoel_Jerusalem_F.C.), [רמת גן](https://en.wikipedia.org/wiki/Hapoel_Ramat_Gan_Givatayim_F.C.) | כינויים וצבעים |
| ארכיון מדים: [ק. שמונה](https://www.footballkitarchive.com/ironi-kiryat-shmona-2019-20-home-kit), [טבריה](https://www.footballkitarchive.com/ironi-tiberias-2025-26-home-kit/403792/) | צבעים |
| [ספורט 1 – גמר שיר האוהדים](https://sport1.maariv.co.il/israeli-soccer/ligat-haal/article/531961/), [שירים שהפכו להמנוני אוהדים](https://sport1.maariv.co.il/israeli-soccer/ligat-haal/article/874638), [ספורט 5](https://www.sport5.co.il/articles.aspx?FolderID=4440&docID=194453) | שמות שירים מוכרים (`Known`) |

התפאורות ומילות השירים מקוריות.

## סמלים

- מכבי חיפה, הפועל באר שבע, בית"ר ונתניה: תמונות מספריית רובלוקס (`Config.Logos`).
- עשר האחרות: מ-[TheSportsDB](https://www.thesportsdb.com/league/4644), שמורות בתוך הקובץ (`assets/logos`, נוצר עם `python3 build/logos.py`).
- במשחק מפורסם צריך להדליק **Experience Settings > Security > Allow Mesh / Image APIs**. בלי זה מופיע שם הקבוצה.
- הסמלים שייכים למועדונים.

## שירים

- `Config.Music`: הקלטות מהספרייה הרשמית של רובלוקס (APM, Pro Sound Effects).
- השירים האמיתיים של הקהל לא נמצאו בספריית רובלוקס. מי שיש לו זכות לשיר מעלה אותו ל-create.roblox.com, ואז במשחק: אדמין > שירים > קבוצה > מספר > "שמור לקבוצה" (נשמר ב-DataStore), או ב-`Config.RealSongs`.

## שמות הארגונים (`Config.OrgNames`)

| קבוצה | שם | מקור |
|---|---|---|
| מכבי חיפה | הקופים הירוקים | ספורט 5 |
| הפועל באר שבע | אולטרה סאות' | [ספורט 1](https://sport1.maariv.co.il/Tags/אולטרה-סאות/) |
| מכבי תל אביב | מכבי פנאטיקס | [Modern Insurgent](https://www.moderninsurgent.org/news-analysis/war-on-the-terraces:-israel-palestine-in-international-ultras-culture) |
| הפועל תל אביב | אולטראס הפועל | [ספורט 1](https://sport1.maariv.co.il/Tags/אולטראס-הפועל/) |
| מכבי נתניה | דיימונדס ארמי | [ישראל היום](https://www.israelhayom.co.il/article/235001) |
| הפועל חיפה | אולטראס גייט 5 | פורום אוהדים בלבד, לא מאומת |
| בית"ר ירושלים | גוב האריות | [ynet](https://www.ynet.co.il/articles/0,7340,L-4628956,00.html), יוזמה ללא אלימות וגזענות |
| בני סכנין | אולטראס סכנין 03 | [MERIP](https://www.merip.org/2022/11/the-re-politicization-of-palestinian-soccer/), [פייסבוק](https://www.facebook.com/p/Ultras-Sakhnin-03-100063768691007/) |
| קריית שמונה | בלו ליונס 07 | ynet |
| טבריה | אולטראס טבריה | [עלון משחק](https://user-oqw6j7d.cld.bz/tbryh-qryt-shmvnh-25-03-22/20/), מקור יחיד |
| הפועל פתח תקווה | הכחולה | [וואלה](https://sports.walla.co.il/item/3880704), עמותת אוהדים |
| מכבי פתח תקווה | מן אין בלו | [פורום אוהדים](https://www.tapatalk.com/groups/ultrastifosi/ultras-group-names-t25239.html) בלבד, לא מאומת |
| הפועל ירושלים | הבריגדה | [ויקיפדיה](https://he.wikipedia.org/wiki/הפועל_ירושלים_(כדורסל)), מוכר בעיקר מהכדורסל |

להפועל רמת גן לא נמצא שם, ומופיע "ארגון הפועל רמת גן".
