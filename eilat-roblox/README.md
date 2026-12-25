# אילת: משחק רובלוקס

הקובץ המוכן הוא `Eilat.rbxl`.

## להעלות לרובלוקס
1. פותחים את `Eilat.rbxl` ב-Roblox Studio (במחשב) ולוחצים Play כדי לבדוק.
2. File ← Publish to Roblox, ובוחרים את השם "אילת".
3. בשביל שמירת התקדמות: File ← Game Settings ← Security ← להפעיל Enable Studio Access to API Services (נדרש רק לבדיקה בתוך Studio).
4. ב-Creator Hub ממלאים את שאלון הגיל (Maturity) ומסמנים שיש נשקים ואלימות, ואז הופכים את המשחק לציבורי.

## אדמינים
מי שמפרסם את המשחק הוא אדמין אוטומטית. בתוך Studio כולם אדמינים, לצורך בדיקה.
להוספת אדמין: ReplicatedStorage ← Config ← `Config.Admins`.
שם גם משנים שמות רכבים, מחירים, מהירויות, נשקים וסיבות מעצר.

## לבנות מחדש מהקוד
עם [Lune](https://github.com/lune-org/lune) 0.10:

    lune run build/build     # יוצר את Eilat.rbxl
    lune run tests/sim       # בדיקות לוגיקה (בלי פיזיקה)

הבנייה מחדש דורסת שינויים שנעשו ידנית ב-Eilat.rbxl.
