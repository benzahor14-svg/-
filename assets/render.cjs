// מצייר את המדבקות והאימוג'ים: node assets/render.cjs (דורש Playwright ו-ffmpeg)
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const fs = require('fs'); const os = require('os'); const path = require('path');
const FRAMES = 20;
const blocky = (t, { mouth = 'smile', arm = 0, eyes = 'open' } = {}) => `
  <g stroke="#17233f" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">
  <rect x="-36" y="74" width="28" height="34" rx="5" fill="#17335f"/><rect x="8" y="74" width="28" height="34" rx="5" fill="#17335f"/>
  <rect x="-70" y="22" width="26" height="54" rx="8" fill="#ffd23f"/>
  <g transform="rotate(${arm} 54 28)"><rect x="42" y="22" width="26" height="54" rx="8" fill="#ffd23f"/></g>
  <rect x="-44" y="18" width="88" height="62" rx="8" fill="#2f80ed"/>
  <rect x="-50" y="-66" width="100" height="84" rx="16" fill="#ffd23f"/></g>
  <path d="M0 32l5 11 12 1-9 8 3 12-11-6-11 6 3-12-9-8 12-1z" fill="#fff"/>
  ${eyes === 'open' ? '<circle cx="-20" cy="-30" r="7" fill="#17233f"/><circle cx="20" cy="-30" r="7" fill="#17233f"/>'
    : '<path d="M-31-26l11-9 11 9M9-26l11-9 11 9" fill="none" stroke="#17233f" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'}
  ${mouth === 'smile' ? '<path d="M-20-10q20 18 40 0" fill="none" stroke="#17233f" stroke-width="7" stroke-linecap="round"/>'
    : '<path d="M-23-13h46q-2 26-23 26t-23-26z" fill="#a3203f" stroke="#17233f" stroke-width="6" stroke-linejoin="round"/>'}`;
const word = (text, y = 292, size = 58) => `<text x="160" y="${y}" text-anchor="middle" direction="rtl" font-family="Rubik" font-weight="900" font-size="${size}" fill="#fff" stroke="#17233f" stroke-width="14" stroke-linejoin="round" paint-order="stroke">${text}</text>`;
const heart = (x, y, s) => `<path transform="translate(${x} ${y}) scale(${s})" d="M0 30C-60-8-32-48 0-20 32-48 60-8 0 30z" fill="#ff4d6d" stroke="#17233f" stroke-width="7" stroke-linejoin="round"/>`;
const star = (x, y, s, r = 0, fill = '#ffc21a') => `<path transform="translate(${x} ${y}) rotate(${r}) scale(${s})" d="M0-44l13 28 31 4-23 21 6 31-27-15-27 15 6-31-23-21 31-4z" fill="${fill}" stroke="#17233f" stroke-width="7" stroke-linejoin="round"/>`;
const sin = (t, n = 1) => Math.sin(t * Math.PI * 2 * n);
const at = (x, y, s, r, body) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${s})">${body}</g>`;
const STICKERS = {
  shalom: (t) => at(160, 122, 1.2, sin(t) * 2, blocky(t, { arm: -145 + sin(t, 2) * 22 })) + word('שלום!'),
  toda: (t) => heart(52, 82 - sin(t) * 8, 0.75) + heart(268, 82 + sin(t) * 8, 0.75) + at(160, 122 + sin(t) * 4, 1.15, 0, blocky(t, { eyes: 'happy' })) + word('תודה!'),
  hahaha: (t) => at(160, 120 + Math.abs(sin(t, 2)) * -8, 1.2, sin(t, 2) * 7, blocky(t, { eyes: 'happy', mouth: 'open' })) + word('חחחחח'),
  gg: (t) => star(55, 70, 0.8, sin(t) * 18) + star(265, 70, 0.8, -sin(t) * 18) + at(160, 128 - Math.abs(sin(t)) * 16, 1.15, 0, blocky(t, { arm: -160, mouth: 'open' })) + word('GG', 296, 76),
  nitzachon: (t) => [0, 1, 2, 3, 4, 5, 6, 7].map((i) => `<rect x="${20 + i * 38}" y="${((i * 67) % 240 + t * 240) % 240}" width="13" height="13" fill="${['#ff4d6d', '#2f80ed', '#2ecc71', '#ffc21a'][i % 4]}"/>`).join('')
    + at(160, 134, 1.1, sin(t) * 4, `${blocky(t, { mouth: 'open' })}<path d="M-40-66l-8-44 26 19 22-32 22 32 26-19-8 44z" fill="#ffc21a" stroke="#17233f" stroke-width="7" stroke-linejoin="round"/>`) + word('ניצחון!', 292, 52),
};
const EMOJIS = {
  blocky_jump: (t) => at(160, 145 - Math.abs(sin(t)) * 28, 1.45, 0, blocky(t, { eyes: 'happy' })),
  blocky_lol: (t) => at(160, 205, 2.4, sin(t, 2) * 7, blocky(t, { eyes: 'happy', mouth: 'open' })),
  coin_spin: (t) => `<g transform="translate(160 160) scale(${Math.max(0.08, Math.abs(Math.cos(t * Math.PI * 2)))} 1)"><circle r="125" fill="#ffc21a" stroke="#17233f" stroke-width="16"/><circle r="88" fill="none" stroke="#c98500" stroke-width="12"/><path d="M0-50l15 32 35 4-26 24 7 35-31-17-31 17 7-35-26-24 35-4z" fill="#c98500"/></g>`,
  heart_beat: (t) => heart(160, 170, 2.7 + sin(t, 2) * 0.3),
  star_spin: (t) => star(160, 164, 2.7 + sin(t) * 0.2, t * 72),
  done: (t) => `<circle cx="160" cy="160" r="130" fill="#2ecc71" stroke="#17233f" stroke-width="14"/><path pathLength="1" stroke-dasharray="1" stroke-dashoffset="${1 - Math.min(1, t * 2.2)}" d="M95 165l45 45 88-95" fill="none" stroke="#fff" stroke-width="32" stroke-linecap="round" stroke-linejoin="round"/>`,
};
(async () => {
  const browser = await chromium.launch();
  const render = async ([name, draw], size, extension) => {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'art-'));
    const page = await browser.newPage({ viewport: { width: size, height: size } });
    await page.setContent('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rubik:wght@900&display=block"><style>body{margin:0;background:transparent}svg{display:block}</style><span style="font:900 1px Rubik">אA</span><div id="a" style="position:absolute;inset:0"></div>');
    await page.evaluate(() => document.fonts.load('900 20px Rubik', 'שלום GG'));
    await page.evaluate(() => document.querySelector('span').remove());
    for (let i = 0; i < FRAMES; i++) {
      await page.evaluate(([html, s]) => { document.getElementById('a').innerHTML = `<svg width="${s}" height="${s}" viewBox="0 0 320 320">${html}</svg>`; }, [draw(i / FRAMES), size]);
      await page.screenshot({ path: path.join(dir, `${String(i).padStart(2, '0')}.png`), omitBackground: true });
    }
    await page.close();
    const output = path.join(__dirname, `${name}.${extension}`);
    execFileSync('ffmpeg', ['-v', 'error', '-y', '-framerate', '15', '-i', path.join(dir, '%02d.png'), '-vf',
      `split[a][b];[a]palettegen=reserve_transparent=1[p];[b][p]paletteuse=dither=none${extension === 'gif' ? ':alpha_threshold=128' : ''}`,
      ...(extension === 'gif' ? ['-loop', '0'] : ['-plays', '0', '-f', 'apng']), output]);
    fs.rmSync(dir, { recursive: true });
    console.log(path.basename(output), Math.round(fs.statSync(output).size / 1024), 'KB');
  };
  await Promise.all([
    ...Object.entries(STICKERS).map((entry) => render(entry, 320, 'png')),
    ...Object.entries(EMOJIS).map((entry) => render(entry, 128, 'gif'))]);
  await browser.close();
})();
