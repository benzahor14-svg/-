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

export async function GET(request) {
  const code = (new URL(request.url).searchParams.get('code') ?? '').toLowerCase();
  try {
    const { blobs } = CODE_RE.test(code) ? await list({ prefix: `f/${code}/` }) : { blobs: [] };
    if (!blobs.length) {
      return html(404, 'אין קובץ בקישור הזה', 'בדקו שהקוד הוקלד נכון. ייתכן גם שעברו 7 ימים והקובץ נמחק.');
    }
    // The first upload owns the code, so nobody can later swap the file behind a link.
    const file = blobs.reduce((a, b) => (new Date(b.uploadedAt) < new Date(a.uploadedAt) ? b : a));
    return new Response(null, {
      status: 302,
      headers: { location: file.downloadUrl, 'cache-control': 'no-store', 'x-robots-tag': 'noindex' },
    });
  } catch (error) {
    console.error(error);
    return html(502, 'ההורדה לא התחילה', 'האחסון לא הגיב. רעננו את הדף כדי לנסות שוב.');
  }
}
