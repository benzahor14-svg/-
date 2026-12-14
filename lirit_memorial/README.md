# לזכרה של לירית בלבן 🤍: פרויקט סרטון הנצחה

## מבנה התיקיות

| תיקייה | תוכן |
|---|---|
| `source/` | חומרי מקור: `lirit_original_photo.jpg` (התמונה המקורית). **הסרטון המקורי עוד לא התקבל.** כשיגיע הוא יישמר כאן בשם `lirit_original_video.mp4` |
| `assets/` | `lirit_cutout.png`: לירית אחרי הסרת רקע (מודל BiRefNet-portrait), ופונטים עבריים (Frank Ruhl Libre, Heebo, רישיון OFL) |
| `audio/` | `music_piano.wav`: פסנתר מקורי שנוצר בסינתזה (בלי זכויות יוצרים של צד שלישי). `narration/`: מקום להקלטות הקריינות. `original_audio.wav` ו-`original_audio_clean.wav` ייווצרו מהסרטון המקורי |
| `project/` | פרויקט העריכה: `timeline.json` (ציר הזמן), `render.py` (מנוע הרינדור), `voice_tools.py` (עיבוד וניתוח הקול המקורי), `make_music.py`, `narration_script_he.txt` |
| `output/` | `lirit_balaban_memorial.mp4` והכתוביות `lirit_balaban_memorial.he.srt` |

## מפרט הסרטון
1080x1920 · 9:16 · 30FPS · H.264 (High) · AAC 48kHz סטריאו 256k · ‎-16 LUFS · כתוביות עבריות צרובות בתמונה, גם כרצועת כתוביות בתוך הקובץ וגם כקובץ SRT נפרד.

## מבנה הסרטון (45.4 שניות)
| זמן | מקטע |
|---|---|
| 0:00–0:07 | פתיחה: מסך לבן, פסנתר, "לזכרה של לירית בלבן 🤍", שתי דמעות זכוכית שקופות |
| 0:07–0:11 | חשיפת התמונה מתוך אור לבן (מטושטש ← חד, זום) |
| 0:11–0:33 | ארבע שורות הקריינות, עם תנועת מצלמה איטית, פרלקסה של עננים ואפקט עומק תלת-ממדי |
| 0:33–0:45 | סיום: התמונה במרכז, "תודה על הכול, לירית." ← "יהי זכרה ברוך 🤍🕯️", ומעבר ללבן |

אפקטים: רקע לבן מואר, קרני אור, שתי שכבות עננים בעומקים שונים, הילת אור חמה סביב לירית, צל מרחף, הטיה פרספקטיבית עדינה, חלקיקי אור, מעברי אור לבן, light leak חם, וויניט עדין וגרעין פילם.

## הוספת הקול המקורי של לירית (כשהסרטון יגיע)
```bash
python3 project/voice_tools.py prepare /path/to/video.mp4   # חילוץ אודיו + עותק מנוקה
python3 project/voice_tools.py analyze                      # מקטעי דיבור, גובה קול, קצב, אינטונציה → project/voice_analysis.md
python3 project/voice_tools.py frames                       # תמונות מכל מקטע דיבור, כדי לוודא שזו לירית שמדברת
python3 project/voice_tools.py transcribe                   # תמלול (faster-whisper, צריך גישה למודל)
```
אחר כך מוסיפים ל-`timeline.json` את הקטעים שנבחרו, למשל:
```json
"voice_clips": [{"id": 1, "src_start": 12.4, "src_end": 19.8, "verified_by_human": true,
                 "cues": [{"s": 0.0, "e": 2.6, "text": "...המילים המדויקות שלה..."}]}]
```
ובתוך `sections` מוסיפים `{"type": "voice", "clip": 1}` במקום הרצוי. אז מריצים `python3 project/render.py`.

הכללים שהכלי אוכף:
- רק ההקלטה המקורית. בלי סינתזה, בלי שיבוט קול, בלי שינוי גובה או גוון.
- הניקוי מוגבל ל: high-pass (רעש נמוך), הפחתת רעש FFT עדינה, נרמול עוצמה.
- הרינדור נעצר אם קטע לא סומן `verified_by_human`, כדי שלא ייכנסו כתוביות שלא נבדקו.
- בזמן שהיא מדברת המוזיקה יורדת בכ-10dB (sidechain ducking) ועולה בחזרה בהדרגה.
- התאורה סביב התמונה "נושמת" עם עוצמת הקול שלה, ומופיעה התווית "לירית, בקולה 🎙️".

## רינדור
```bash
pip install opencv-python-headless pillow numpy scipy
python3 project/render.py                 # סרטון מלא (כ-3.5 דקות על 4 ליבות)
python3 project/render.py --preview 12 40 # תמונות בדיקה מנקודות זמן
```
