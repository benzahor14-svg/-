# סמי עופר | מכבי חיפה: משחק Roblox

**להפעלה:** פותחים את `SammyOfer.rbxl` ב-Roblox Studio ולוחצים Play (F5). לפרסום: File ואז Publish to Roblox.

**מקשים:** F הנפה, G אבוקה, C מחיאת כף, V מצלמה, Shift ריצה, רווח תיפוף. הכול זמין גם בכפתורים.

**השירים בעברית:** מעלים ל-Roblox את חמשת הקבצים מתיקיית `audio` ומדביקים כל מספר ב-`ReplicatedStorage/Shared/Config`, תחת `ChantAudio`.

## בנייה ובדיקות
- `lune run build/build.luau` בונה את הקובץ מתוך `src`
- `lune run tests/smoke.luau` (ועם `mobile`) מריץ את המשחק בסימולטור. דורש `tests/api.json`, שהוא `API-Dump.json` מהמאגר Roblox-Client-Tracker
- `lune run tests/simgoals.luau` בודק את ממוצע הגולים
