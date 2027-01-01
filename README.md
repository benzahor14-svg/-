# מוריד סרטונים

אתר שמדביקים בו קישור לסרטון ומקבלים קובץ MP4 או MP3.

הרצה במחשב:

```bash
pip install -r requirements.txt
uvicorn app:app --port 8000
```

ואז פותחים את http://localhost:8000

גודל קובץ מרבי נקבע במשתנה הסביבה `MAX_MB` (ברירת מחדל 220).

## גרסה למחשב

לחיצה כפולה על `start-windows.bat` או על `start-mac.command`. אין צורך להתקין כלום מראש.
