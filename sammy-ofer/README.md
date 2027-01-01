# סמי עופר | מכבי חיפה: משחק Roblox

**להפעלה:** פותחים את `SammyOfer.rbxl` ב-Roblox Studio ולוחצים Play (F5). לפרסום: File ואז Publish to Roblox.

**מקשים:** F הנפה, G אבוקה, C מחיאת כף, V מצלמה, Shift ריצה, רווח תיפוף. הכול זמין גם בכפתורים.

**הקלטות אמיתיות של אוהדים:** מעלים ל-Roblox הקלטה שיש לכם רשות להשתמש בה, ומדביקים את המספר ב-`ReplicatedStorage/Shared/Config`, תחת `FanSongs`. השיר מופיע מיד בתפריט השירים.

**השירים בעברית:** מעלים את שבעת הקבצים מתיקיית `audio` ומדביקים כל מספר באותו קובץ, תחת `ChantAudio`.

**דגלים ותפאורות:** הצילומים נמצאים ב-`images/source`, ו-`python3 build/make_photos.py` גוזר אותם לתוך `src/pictures`. המשחק מציג אותם עם EditableImage, בלי העלאה. במשחק מפורסם צריך להפעיל ב-Game Settings את Allow Mesh / Image APIs, ואחרת מוצגת גרסת פיקסלים.

## בנייה ובדיקות
- `lune run build/build.luau` בונה את הקובץ מתוך `src`
- `lune run tests/smoke.luau` (ועם `mobile`) מריץ את המשחק בסימולטור. דורש `tests/api.json`, שהוא `API-Dump.json` מהמאגר Roblox-Client-Tracker
- `lune run tests/simgoals.luau` בודק את ממוצע הגולים
