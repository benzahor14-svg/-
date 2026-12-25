import { list } from '@vercel/blob';
import { CODE_RE } from '../src/shared.js';

const page = (title, text) => `<!doctype html>
<html lang="he" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title><link rel="stylesheet" href="/build/style.css"></head>
<body><main><h1>${title}</h1><p class="lead">${text}</p>
<p><a class="button" href="/">העלאת קובץ חדש</a></p></main></body></html>`;

const html = (status, title, text) =>
  new Response(page(title, text), {
    status,
    headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' },
  });

// A fixed file at /test, for trying a download without uploading anything.
const sample = () =>
  new Response('\ufeffההורדה עובדת!\r\nהקובץ הזה ירד מהאתר ישירות למחשב שלך.\r\n', {
    headers: {
      'content-type': 'text/plain; charset=utf-8',
      'content-disposition': `attachment; filename="test.txt"; filename*=UTF-8''${encodeURIComponent('קובץ ניסיון.txt')}`,
      'cache-control': 'no-store',
    },
  });

export async function GET(request) {
  const params = new URL(request.url).searchParams;
  const code = (params.get('code') ?? '').toLowerCase();
  if (code === 'test') return sample();
  try {
    const { blobs } = CODE_RE.test(code) ? await list({ prefix: `f/${code}/` }) : { blobs: [] };
    if (!blobs.length) {
      return html(404, 'אין קובץ בקישור הזה', 'בדקו שהקוד הוקלד נכון. ייתכן גם שעברו 7 ימים והקובץ נמחק.');
    }
    // The first upload owns the code, so nobody can later swap the file behind a link.
    const file = blobs.reduce((a, b) => (new Date(b.uploadedAt) < new Date(a.uploadedAt) ? b : a));
    // Lets the page confirm that the link works before it starts the download.
    if (params.has('check')) {
      return Response.json({ size: file.size }, { headers: { 'cache-control': 'no-store' } });
    }
    return new Response(null, {
      status: 302,
      headers: { location: file.downloadUrl, 'cache-control': 'no-store', 'x-robots-tag': 'noindex' },
    });
  } catch (error) {
    console.error(error);
    return html(502, 'ההורדה לא התחילה', 'האחסון לא הגיב. רעננו את הדף כדי לנסות שוב.');
  }
}
