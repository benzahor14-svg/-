# EGG EMPIRE 🥚

משחק רובלוקס מוכן: `EggEmpire.rbxl`.

## להפעיל
1. במחשב, פותחים את `EggEmpire.rbxl` עם Roblox Studio.
2. לוחצים **Play** (F5). ב-Studio אתם אדמין אוטומטית.

## להעלות לרובלוקס
1. File > Publish to Roblox.
2. בהגדרות המשחק (Creator Dashboard) קובעים **Max Players = 8**. יש 8 בסיסים, ושחקן תשיעי לא ייכנס.
3. File > Game Settings > Security > מדליקים **Enable Studio Access to API Services** (כדי לבדוק שמירה גם ב-Studio).
4. ממלאים את שאלון הגיל (Maturity & Compliance). דירוג הגיל נקבע לפי התשובות, לא בקובץ.

## רובקס
יוצרים כל מוצר ב-Creator Dashboard > Monetization, ומדביקים את ה-Id שלו במקום ה-`0` בקובץ
`ReplicatedStorage > Shared > Config`. `Passes` = Game Pass, `Products` = Developer Product.
מוצר עם `Id = 0` לא מוצג לשחקנים. ב-Studio אפשר ללחוץ עליו ולבדוק בחינם.

## אדמין
יוצר המשחק הוא אדמין אוטומטית. להוספת חברים: `Config.AdminUserIds`.
כפתור 👑: כסף, מהירות, ביצים, מגנים ותעופה, לעצמך, לשחקן אחד או לכולם.
תעופה: כפתור 🕊️ או F. למעלה: רווח / E. למטה: Q / Ctrl.

## למפתחים
`./build.sh` בונה את הקובץ מחדש (צריך `rojo` ו-`lune`), והמפה נוצרת ב-`build/MapBuilder.luau`.
`lune run tests/sim.luau` מריץ את הסקריפטים של המשחק מול תחליף קטן למנוע של רובלוקס.
