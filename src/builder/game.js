// בונה קובץ rbxlx שנפתח ב-Roblox Studio: מפה, סקריפטים ותוספות לפי הרשימה.
import { readFileSync } from 'node:fs';
import { fileName, parseList, take } from './parse.js';

const xml = (value) => String(value).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

function lua(name, config = {}) {
  let source = readFileSync(new URL(`./lua/${name}.luau`, import.meta.url), 'utf8');
  for (const [key, value] of Object.entries(config)) {
    const pattern = new RegExp(`^local ${key} = .*$`, 'm');
    if (!pattern.test(source)) throw new Error(`${name}.luau: אין הגדרה ${key}`);
    source = source.replace(pattern, () => `local ${key} = ${value}`);
  }
  return source;
}

const item = (className, name, properties = '', children = []) =>
  ({ className, name, properties, children });
const script = (name, source, className = 'Script') =>
  item(className, name, `<ProtectedString name="Source">${xml(source)}</ProtectedString>`);
const folder = (name, children) => item('Folder', name, '', children);

const MATERIAL = { smooth: 272, neon: 288, grass: 1280 };
function part(name, [x, y, z], [sx, sy, sz], color, { material = 'smooth', className = 'Part', collide = true } = {}) {
  return item(className, name, `<bool name="Anchored">true</bool><bool name="CanCollide">${collide}</bool>`
    + `<CoordinateFrame name="CFrame"><X>${x}</X><Y>${y}</Y><Z>${z}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>`
    + `<Vector3 name="size"><X>${sx}</X><Y>${sy}</Y><Z>${sz}</Z></Vector3>`
    + `<Color3uint8 name="Color3uint8">${(0xff000000 + color)}</Color3uint8><token name="Material">${MATERIAL[material]}</token>`
    + '<token name="TopSurface">0</token><token name="BottomSurface">0</token>');
}
const spawn = (position, color) => part('SpawnLocation', position, [12, 1, 12], color, { className: 'SpawnLocation' });

function serialize(root) {
  let id = 0;
  const write = ({ className, name, properties, children }) =>
    `<Item class="${className}" referent="RBX${id++}"><Properties><string name="Name">${xml(name)}</string>${properties}</Properties>${children.map(write).join('')}</Item>`;
  return `<roblox version="4">${root.map(write).join('')}</roblox>`;
}

const RAINBOW = [0xe74c3c, 0xe67e22, 0xf1c40f, 0x2ecc71, 0x3498db, 0x9b59b6];
const COLORS = [
  [/אדו[םמ]/, 0xe74c3c], [/כחו[ל]/, 0x3498db], [/ירו[ק]/, 0x2ecc71], [/צהו[ב]/, 0xf1c40f],
  [/סגו[ל]/, 0x9b59b6], [/ורו[ד]/, 0xff6fb5], [/כתו[ם]/, 0xe67e22], [/שחו[ר]/, 0x2c3e50], [/לב[ן]/, 0xecf0f1],
];

const GENRES = {
  obby: {
    label: 'אובי', test: /אובי|obby|פרקור|parkour|מסלול|שלבים/i,
    stats: [['Stage', 0], ['Coins', 0]],
    build({ stages, theme }) {
      const world = [spawn([0, 0, 0], theme)];
      const checkpoints = [];
      const traps = [];
      let z = -6;
      for (let i = 1; i <= stages; i++) {
        const color = RAINBOW[i % RAINBOW.length];
        const hard = Math.min(1, i / stages);
        const kind = i % 4;
        if (kind === 0) {
          // רצפה ארוכה עם פסי לבה
          world.push(part('Bridge', [0, 0, z - 17], [10, 1, 28], color));
          for (let n = 0; n < 3; n++) traps.push(part('Lava', [0, 1, z - 9 - n * 8], [10, 1, 1.5], 0xff3b00, { material: 'neon' }));
          z -= 31;
        } else {
          for (let n = 1; n <= 3; n++) {
            z -= 7 + hard * 2;
            const size = 6 - hard * 2.5;
            const x = kind === 1 ? 0 : (n % 2 ? 4 : -4);
            world.push(part('Step', [x, kind === 3 ? n * 1.5 : 0, z], [size, 1, size], color));
          }
        }
        z -= 11;
        checkpoints.push(part(String(i), [0, 0, z], [12, 1, 12], i === stages ? 0xffd700 : 0xffffff));
        z -= 6;
      }
      return { world: [...world, folder('Checkpoints', checkpoints), folder('Traps', traps)], server: [script('Obby', lua('obby'))] };
    },
  },
  tycoon: {
    label: 'טייקון', test: /טייקון|tycoon|מפעל/i, stats: [['Coins', 0]],
    build({ theme }) {
      const plots = [[-60, -60], [60, -60], [-60, 60], [60, 60]].map(([x, z], n) => {
        const pads = []; const machines = [];
        for (let i = 0; i < 6; i++) {
          const px = x - 25 + i * 10;
          pads.push(part(String(i + 1), [px, 1.3, z + 8], [6, 0.6, 6], 0x2ecc71, { material: 'neon' }));
          machines.push(part(String(i + 1), [px, 5 + i, z - 8], [7, 8 + i * 2, 7], RAINBOW[i]));
        }
        return folder(`Plot${n + 1}`, [
          part('Floor', [x, 0.5, z], [70, 1, 50], theme),
          part('Claim', [x, 1.3, z + 20], [8, 0.6, 6], 0xf1c40f, { material: 'neon' }),
          folder('Buttons', pads), folder('Machines', machines)]);
      });
      return { world: [part('Ground', [0, -0.5, 0], [260, 1, 240], 0x4b974b, { material: 'grass' }), spawn([0, 0.5, 0], 0xffffff), folder('Plots', plots)],
        server: [script('Tycoon', lua('tycoon'))] };
    },
  },
  simulator: {
    label: 'סימולטור', test: /סימולטור|simulator|קליקר|clicker|לחיצות/i, stats: [['Coins', 0], ['Power', 1], ['Rebirths', 0]],
    remotes: ['Click', 'Upgrade', 'Rebirth'],
    build({ theme }) {
      const world = [part('Ground', [0, -0.5, 0], [200, 1, 200], 0x4b974b, { material: 'grass' }), spawn([0, 0.5, 0], theme)];
      for (let i = 0; i < 12; i++) {
        const a = (i / 12) * Math.PI * 2;
        const [x, z] = [Math.cos(a) * 60, Math.sin(a) * 60].map(Math.round);
        world.push(part('Trunk', [x, 5, z], [3, 10, 3], 0x8d5524), part('Leaves', [x, 13, z], [11, 9, 11], RAINBOW[i % 6]));
      }
      return { world, server: [script('Clicker', lua('clicker'))], client: [script('ClickerGui', lua('clickerGui'), 'LocalScript')] };
    },
  },
  survival: {
    label: 'הישרדות', test: /הישרדות|לשרוד|אסון|אסונות|survival|disaster/i, stats: [['Coins', 0]], status: true,
    build({ theme }) {
      const world = [part('Arena', [0, 0, 0], [120, 2, 120], theme), spawn([0, 1.5, 0], 0xffffff)];
      for (const [n, [x, z]] of [[-35, -35], [35, -35], [-35, 35], [35, 35]].entries()) {
        for (let i = 0; i < 5; i++) world.push(part('Tower', [x + (i % 2) * 7, 3 + i * 4, z + (i > 2 ? 7 : 0)], [12, 1, 12], RAINBOW[(n + i) % 6]));
      }
      return { world, server: [script('Rounds', lua('survival'))], client: [script('StatusGui', lua('statusGui'), 'LocalScript')] };
    },
  },
  collect: {
    label: 'איסוף מטבעות', test: /איסוף|לאסוף/i, stats: [['Coins', 0]], coins: true,
    build({ theme }) {
      const world = [part('Ground', [0, -0.5, 0], [200, 1, 200], 0x4b974b, { material: 'grass' }), spawn([0, 0.5, 0], theme)];
      for (let i = 0; i < 16; i++) world.push(part('Platform', [((i * 47) % 160) - 80, 3 + (i % 4) * 3, ((i * 83) % 160) - 80], [14, 1, 14], RAINBOW[i % 6]));
      return { world, server: [] };
    },
  },
};

// בסיס ריק למשחקים שה-AI מתכנן בעצמו
const EMPTY = {
  label: 'משחק בהתאמה אישית', test: /$^/, stats: [['Coins', 0]],
  build: ({ theme }) => ({ world: [part('Ground', [0, -0.5, 0], [200, 1, 200], 0x4b974b, { material: 'grass' }), spawn([0, 0.5, 0], theme)], server: [] }),
};

const FEATURES = {
  doubleJump: { label: 'קפיצה כפולה', test: /קפיצ.*כפול|כפול.*קפיצ|double ?jump/i, client: ['doubleJump'] },
  sprint: { label: 'ריצה עם Shift', test: /ריצה|לרוץ|ספרינט|sprint/i, client: ['sprint'] },
  dayNight: { label: 'יום ולילה', test: /יום ו?לילה|day.*night/i, server: ['dayNight'] },
  music: { label: 'מוזיקה (צריך להוסיף ID של שיר)', test: /מוזיקה|מוסיקה|שיר|music/i, server: ['music'] },
  shop: { label: 'חנות', test: /חנות|shop|לקנות מהירות/i, server: ['shop'], client: ['shopGui'], remotes: ['Buy'] },
  pet: { label: 'חיית מחמד', test: /פטים|^פט$|חי(ה|ית|ות) מחמד|pets?\b/i, server: ['pet'] },
  daily: { label: 'מתנה יומית', test: /מתנ.*יומי|פרס יומי|daily/i, server: ['dailyGift'], save: true },
  save: { label: 'שמירת נתונים', test: /שמיר|לשמור|save|datastore/i, save: true },
  trampoline: { label: 'טרמפולינות', test: /טרמפולינ|trampoline/i, client: ['trampoline'], pads: true },
  coins: { label: 'מטבעות לאיסוף', test: /מטבע|כסף|coins?/i, coins: true },
  leaderboard: { label: 'טבלת מובילים', test: /לידרבורד|מובילים|leader/i },
};

export const recognizesGame = (text) =>
  [...Object.values(GENRES), ...Object.values(FEATURES)].some(({ test }) => test.test(text));

export const GENRE_KEYS = Object.keys(GENRES);
export const FEATURE_KEYS = Object.keys(FEATURES);

/** חלקים וסקריפטים מה-AI. כל ערך נבדק, כדי שהקובץ תמיד ייפתח. */
function customParts(list) {
  const vector = (v, min, max) => Array.isArray(v) && v.length === 3 && v.every(Number.isFinite) && v.map((n) => Math.min(max, Math.max(min, n)));
  const folders = new Map([['', []]]);
  for (const raw of Array.isArray(list) ? list.slice(0, 300) : []) {
    const position = vector(raw?.position, -5000, 5000);
    const size = vector(raw?.size, 0.05, 2000);
    if (!position || !size) continue;
    const key = String(raw.folder ?? '').slice(0, 50);
    if (!folders.has(key)) folders.set(key, []);
    folders.get(key).push(part(String(raw.name ?? 'Part').slice(0, 50), position, size, /^#[0-9a-f]{6}$/i.test(raw.color) ? parseInt(raw.color.slice(1), 16) : 0xa3a2a5,
      { material: Object.hasOwn(MATERIAL, raw.material) ? raw.material : 'smooth', collide: raw.collide !== false }));
  }
  return [...folders].flatMap(([key, parts]) => (key ? [folder(key, parts)] : parts));
}

/** plan (לא חובה): תוכנית מה-AI, ראו gameFromAi. */
export function buildGame(text, plan) {
  const items = parseList(text);
  const name = String(take(items, /^(שם|שם המשחק|name)$/i) ?? plan?.name ?? 'המשחק שלי').slice(0, 60);
  const wanted = items.map((entry) => entry.text);
  const all = wanted.join('\n');
  const genre = plan ? (Object.hasOwn(GENRES, plan.genre) ? GENRES[plan.genre] : EMPTY)
    : Object.values(GENRES).find((g) => g.test.test(all)) ?? GENRES.collect;
  const stages = Math.min(60, Math.max(3, Number(all.match(/(\d+)\s*(?:שלבים|שלב|stages?)/i)?.[1] ?? all.match(/שלבים:?\s*(\d+)/)?.[1] ?? plan?.stages ?? 15) || 15));
  const theme = COLORS.find(([test]) => test.test(all))?.[1] ?? 0x3498db;

  const features = Object.entries(FEATURES).filter(([key, f]) => (Array.isArray(plan?.features) ? plan.features.includes(key) : f.test.test(all))).map(([, f]) => f);
  const has = (key) => Boolean(genre[key]) || features.some((f) => f[key]);
  const matched = (line) => genre.test.test(line) || features.some((f) => f.test.test(line))
    || COLORS.some(([test]) => test.test(line)) || /\d+\s*שלב/.test(line);

  const built = genre.build({ stages, theme });
  const world = [...built.world];
  const server = [script('PlayerData', lua('core', {
    SAVE: has('save'),
    STATS: `{ ${genre.stats.map(([stat, start]) => `{ "${stat}", ${start} }`).join(', ')} }`,
  })), ...built.server];
  const client = [...(built.client ?? [])];
  for (const feature of features) {
    for (const file of feature.server ?? []) server.push(script(file, lua(file)));
    for (const file of feature.client ?? []) client.push(script(file, lua(file), 'LocalScript'));
  }
  world.push(...customParts(plan?.parts));
  const custom = (Array.isArray(plan?.scripts) ? plan.scripts : []).filter((s) => typeof s?.source === 'string' && s.source.length < 60_000).slice(0, 15);
  for (const { name: label, side, source } of custom) {
    const className = side === 'client' ? 'LocalScript' : 'Script';
    (side === 'client' ? client : server).push(script(String(label ?? className).slice(0, 50), source.replace(/[^\P{Cc}\n\t]/gu, ''), className));
  }
  // באובי המטבעות והטרמפולינות נמצאים ליד ההתחלה, כי אין שם רצפה גדולה.
  const spread = genre === GENRES.obby ? 5 : 45;
  if (has('coins')) {
    server.push(script('Coins', lua('coins')));
    world.push(folder('Coins', Array.from({ length: genre === GENRES.obby ? 4 : 24 }, (_, i) => {
      const a = i * 2.4; const r = genre === GENRES.obby ? 4.5 : 12 + (i / 24) * spread;
      return part('Coin', [Math.round(Math.cos(a) * r), 3, Math.round(Math.sin(a) * r)], [2, 2, 0.5], 0xffd700, { material: 'neon', collide: false });
    })));
  }
  if (has('pads')) {
    const at = genre === GENRES.obby ? [[14, 0], [-14, 0]] : [[20, 0], [-20, 0], [0, 24]];
    world.push(folder('Trampolines', at.map(([x, z]) => part('Trampoline', [x, genre === GENRES.survival ? 1.5 : 0.5, z], [8, 1, 8], 0xff6fb5, { material: 'neon' }))));
  }
  const remotes = [...(genre.remotes ?? []), ...features.flatMap((f) => f.remotes ?? [])];
  const shared = [];
  if (remotes.length) shared.push(folder('Remotes', remotes.map((remote) => item('RemoteEvent', remote))));
  if (genre.status) shared.push(item('StringValue', 'Status', '<string name="Value"></string>'));

  const file = serialize([
    item('Workspace', 'Workspace', '', world),
    item('Lighting', 'Lighting', '<float name="ClockTime">15</float><float name="Brightness">2.5</float>', [
      item('Atmosphere', 'Atmosphere', '<float name="Density">0.28</float><float name="Haze">1.2</float>'),
      item('BloomEffect', 'Bloom', '<float name="Intensity">0.6</float><float name="Size">24</float><float name="Threshold">1.4</float>'),
      item('ColorCorrectionEffect', 'Colors', '<float name="Contrast">0.08</float><float name="Saturation">0.18</float>'),
    ]),
    item('ReplicatedStorage', 'ReplicatedStorage', '', shared),
    item('ServerScriptService', 'ServerScriptService', '', server),
    item('StarterPlayer', 'StarterPlayer', '', [item('StarterPlayerScripts', 'StarterPlayerScripts', '', client)]),
  ]);
  return {
    name, file: Buffer.from(file), fileName: fileName(name, 'rbxlx'),
    included: [genre === GENRES.obby ? `אובי עם ${stages} שלבים` : genre.label, ...features.map((f) => f.label), ...custom.map((s) => String(s.name ?? 'סקריפט').slice(0, 50))],
    notes: plan?.notes ? String(plan.notes).slice(0, 300) : undefined,
    missing: plan ? [] : wanted.filter((line) => !matched(line)),
  };
}
