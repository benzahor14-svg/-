// Full flow in a real browser, against an in-memory stand-in for Vercel Blob.
// Needs Playwright with Chromium available on the machine.
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { extname } from 'node:path';

const PORT = 4173;
const base = `http://localhost:${PORT}`;
process.env.BLOB_READ_WRITE_TOKEN = 'vercel_blob_rw_teststore_secret';
process.env.VERCEL_BLOB_API_URL = `${base}/mock`;
process.env.VERCEL_BLOB_RETRIES = '0';
const { chromium } = createRequire(import.meta.url)('playwright');
const upload = await import('../api/upload.js');
const download = await import('../api/download.js');

const store = new Map();
const info = (p) => {
  const url = `${base}/blob/${p.split('/').map(encodeURIComponent).join('/')}`;
  return { url, downloadUrl: `${url}?download=1`, pathname: p, size: store.get(p).data.length, uploadedAt: store.get(p).at };
};
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2' };

const server = createServer(async (req, res) => {
  const url = new URL(req.url, base);
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const data = Buffer.concat(chunks);
  const reply = async (r) => { res.writeHead(r.status, Object.fromEntries(r.headers)); res.end(Buffer.from(await r.arrayBuffer())); };
  try {
    if (url.pathname.startsWith('/mock')) {
      if (req.method === 'PUT') {
        const p = url.searchParams.get('pathname');
        store.set(p, { data, at: new Date().toISOString() });
        return await reply(Response.json({ ...info(p), contentType: '', contentDisposition: '', etag: 'x' }));
      }
      const prefix = url.searchParams.get('prefix');
      return await reply(Response.json({ blobs: [...store.keys()].filter((p) => p.startsWith(prefix)).map(info), hasMore: false }));
    }
    if (url.pathname.startsWith('/blob/')) {
      const p = decodeURIComponent(url.pathname.slice(6));
      res.writeHead(200, { 'content-disposition': `attachment; filename*=UTF-8''${encodeURIComponent(p.split('/').pop())}` });
      return res.end(store.get(p).data);
    }
    if (url.pathname === '/api/upload') return await reply(await upload.POST(new Request(url, { method: 'POST', body: data })));
    if (url.pathname === '/api/download') return await reply(await download.GET(new Request(url)));
    const code = url.pathname === '/test' ? 'test' : url.pathname.match(/^\/([A-Za-z0-9]{6})$/)?.[1];
    if (code) return await reply(await download.GET(new Request(`${base}/api/download?code=${code}`)));
    const path = url.pathname === '/' ? '/index.html' : url.pathname;
    const body = await readFile(new URL(`../public${path}`, import.meta.url));
    res.writeHead(200, { 'content-type': types[extname(path)] ?? 'application/octet-stream' });
    res.end(body);
  } catch (e) { res.writeHead(500); res.end(String(e)); }
}).listen(PORT);

const browser = await chromium.launch({ env: { ...process.env, LC_ALL: 'C.UTF-8' } });
const shots = process.env.SHOTS;
try {
  const page = await browser.newPage({ viewport: { width: 1280, height: 760 } });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.addInitScript((api) => { window.process = { env: { NEXT_PUBLIC_VERCEL_BLOB_API_URL: api } }; }, `${base}/mock`);
  await page.goto(base);
  if (shots) await page.screenshot({ path: `${shots}/idle.png` });

  const content = Buffer.from('שלום עולם');
  await page.setInputFiles('#file', { name: 'מסמך 100% #1.txt', mimeType: 'text/plain', buffer: content });
  await page.locator('#link').waitFor({ timeout: 10000 });
  const link = await page.locator('#link').evaluate((a) => a.href);
  assert.match(link, /\/[a-z2-9]{6}$/);
  if (shots) {
    await page.screenshot({ path: `${shots}/done.png` });
    await page.setViewportSize({ width: 375, height: 700 });
    await page.screenshot({ path: `${shots}/mobile.png` });
  }

  const [checked] = await Promise.all([page.waitForEvent('download'), page.click('#check')]);
  assert.deepEqual(await readFile(await checked.path()), content);
  await page.getByText('הקישור עובד').waitFor();
  assert.equal(await page.locator('#fill').evaluate((el) => el.style.transform), 'scaleX(0)');
  assert.ok(await page.locator('#link').isVisible());
  if (shots) await page.screenshot({ path: `${shots}/checked.png` });
  const [sample] = await Promise.all([page.waitForEvent('download'), page.click('#sample')]);
  assert.equal(sample.suggestedFilename(), 'קובץ ניסיון.txt');
  assert.match(await readFile(await sample.path(), 'utf8'), /ההורדה עובדת/);
  assert.equal((await fetch(`${base}/api/download?code=zzzzzz&check=1`)).status, 404);

  // A different person types the link, in capitals.
  const other = await (await browser.newContext()).newPage();
  const code = link.split('/').pop();
  const [dl] = await Promise.all([
    other.waitForEvent('download'),
    other.goto(`${base}/${code.toUpperCase()}`).catch(() => {}),
  ]);
  assert.equal(dl.suggestedFilename(), 'מסמך 100_ _1.txt');
  assert.deepEqual(await readFile(await dl.path()), content);

  // A later upload under the same code must not replace the file.
  await new Promise((r) => setTimeout(r, 5));
  store.set(`f/${code}/a-evil.exe`, { data: Buffer.from('x'), at: new Date().toISOString() });
  const res = await fetch(link, { redirect: 'manual' });
  assert.equal(res.status, 302);
  assert.ok(!res.headers.get('location').includes('evil'));

  assert.equal((await fetch(`${base}/zzzzzz`)).status, 404);
  for (const pathname of ['x.txt', 'f/abc/x.txt', `f/${code}/a/b`, `f/${code}/..`, `f/${code}/`]) {
    const r = await upload.POST(new Request(`${base}/api/upload`, {
      method: 'POST',
      body: JSON.stringify({ type: 'blob.generate-client-token', payload: { pathname, clientPayload: null, multipart: false } }),
    }));
    assert.equal(r.status, 400, pathname);
  }
  if (shots) { await other.goto(`${base}/zzzzzz`); await other.screenshot({ path: `${shots}/404.png` }); }
  assert.deepEqual(errors, []);
  console.log('PASS');
} finally {
  await browser.close();
  server.close();
}
