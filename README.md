# בוט קופונים לטלגרם, לאתר ולוואטסאפ

לקוח כותב שם של חנות, והבוט מחזיר קודי הנחה בתוקף. המנהל מוסיף ומוחק קופונים בהודעות לבוט.
הבוט רץ על Vercel ושומר את הקופונים ב-Upstash Redis.

## ניסיון במחשב

דרוש Node.js 20 ומעלה. אין חבילות להתקין.

```
npm run chat
npm test
```

## פקודות

| מי | הודעה | מה קורה |
|---|---|---|
| כולם | `זארה` או `יש קופון לזארה?` | קודים בתוקף |
| כולם | `חנויות` | רשימת החנויות |
| מנהל | `הוסף החנות שלי, My Store \| SAVE10 \| 10% הנחה \| 31/12/2027` | הוספה, או עדכון של קוד קיים |
| מנהל | `מחק SAVE10` | מחיקה |

כל קוד נשמר פעם אחת: הוספה של קוד שכבר קיים מחליפה אותו, גם אם הוא של חנות אחרת.

## חיבור טלגרם

1. בטלגרם כותבים ל-[@BotFather](https://t.me/BotFather) `/newbot`, בוחרים שם ומקבלים טוקן.
2. ב-Vercel מוסיפים משתנה סביבה `TELEGRAM_BOT_TOKEN`, ובלשונית Storage מחברים Upstash Redis. עושים Redeploy.
3. פותחים פעם אחת בדפדפן את `https://<הפרויקט>.vercel.app/api/telegram`. הדף מחבר את הבוט ומציג קישור אליו.
4. שולחים לבוט `/id`, שמים את המספר ב-`TELEGRAM_ADMIN_IDS` ועושים שוב Redeploy. עכשיו אפשר להוסיף קופונים.

## חיבור וואטסאפ (לא חובה)

דרך ה-API הרשמי של וואטסאפ (WhatsApp Cloud API).

1. **Meta:** ב-[developers.facebook.com](https://developers.facebook.com/apps) יוצרים אפליקציה עם WhatsApp. מהמסך API Setup מעתיקים את ה-Access token ואת ה-Phone number ID, ומ-App settings > Basic את ה-App secret.
2. **Vercel:** מייבאים את המאגר כפרויקט חדש (Framework: Other). בלשונית Storage מחברים Upstash Redis.
3. **משתני סביבה:** מזינים ב-Vercel את הערכים שב-`.env.example`, ופורסים מחדש. לא שומרים אותם בקוד.
4. **Webhook:** ב-Meta, במסך WhatsApp > Configuration, מזינים את הכתובת `https://<הפרויקט>.vercel.app/api/webhook` ואת ה-`WHATSAPP_VERIFY_TOKEN`, ונרשמים לשדה `messages`.
5. שולחים לבוט `היי` מהמספר של המנהל.

הטוקן במסך API Setup זמני. לשימוש קבוע יוצרים ב-Meta Business Settings משתמש מערכת (System user) עם טוקן קבוע.
מספר הבדיקה של Meta עונה רק למספרים שאישרתם מראש. כדי לפתוח את הבוט לכולם מחברים מספר משלכם.

הקישור לשיתוף הבוט: `https://wa.me/<המספר בפורמט בינלאומי, בלי +>`
