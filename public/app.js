const $ = (id) => document.getElementById(id);
const DEFAULTS = ['moderation', 'fun', 'info'];
let skills = [];
let bot = null;
let auth = {}; // { token } as typed, or { key } saved on this device
let last = 'fun';

const make = (tag, className, text) => {
  const el = document.createElement(tag);
  if (className) el.className = className;
  if (text !== undefined) el.textContent = text;
  return el;
};
// Storage can be blocked, for example in a private window.
const store = {
  get: (k) => { try { return localStorage.getItem(k); } catch { return null; } },
  set: (k, v) => { try { localStorage.setItem(k, v); } catch {} },
  json: (k, otherwise) => { try { return JSON.parse(localStorage.getItem(k)) ?? otherwise; } catch { return otherwise; } },
};
// Everything the app remembers: { botId: { key, name, avatar, skills } }
let saved = store.json('bots', {});
let current = null; // ID of the saved bot on screen; null while adding one
let states = {};
let pushKey;
const save = () => store.set('bots', JSON.stringify(saved));
const installed = matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
const chosen = () => [...document.querySelectorAll('#skills input:checked')].map((x) => x.value);

const setSkills = (ids) => document.querySelectorAll('#skills input').forEach((x) => (x.checked = ids.includes(x.value)));

function showError(message) {
  $('error').textContent = message ?? '';
  $('error').hidden = !message;
}

function drawChat() {
  const on = skills.filter((s) => chosen().includes(s.id));
  const chat = $('chat');
  chat.replaceChildren();
  if (!on.length) return chat.append(make('p', 'empty', 'בחרו יכולת כדי לראות איך הבוט עונה.'));
  // The skill just switched on goes first, so it is always in view.
  on.sort((a, b) => (b.id === last) - (a.id === last));
  for (const s of on) {
    const msg = make('div', s.id === last ? 'msg last' : 'msg');
    msg.append(make('div', 'used', s.preview.command));
    const reply = make('div', 'reply', s.preview.reply);
    if (s.preview.button) reply.append(document.createElement('br'), make('span', 'press', s.preview.button));
    msg.append(reply);
    chat.append(msg);
  }
}

function drawSkills() {
  for (const s of skills) {
    const row = make('label', 'skill');
    const text = make('span');
    text.append(make('b', '', s.name), make('small', '', s.about));
    const input = make('input');
    input.type = 'checkbox';
    input.setAttribute('role', 'switch');
    input.value = s.id;
    input.checked = DEFAULTS.includes(s.id);
    input.addEventListener('change', () => {
      if (input.checked) last = s.id;
      drawChat();
      remember();
      refresh();
    });
    row.append(text, input);
    $('skills').append(row);
  }
}

function drawBots() {
  const ids = Object.keys(saved);
  $('bots').hidden = !ids.length;
  $('add').hidden = !current;
  $('bot-list').replaceChildren(...ids.map((id) => {
    const row = make('button', 'pick');
    row.type = 'button';
    row.setAttribute('aria-pressed', id === current);
    const face = make('img');
    face.src = saved[id].avatar ?? '/icon.svg';
    face.alt = '';
    const state = states[id] ?? '';
    const status = make('small', '', { on: 'מחובר', soon: 'מתחבר', off: 'לא מחובר', bad: 'צריך טוקן חדש' }[state] ?? '');
    status.dataset.state = state;
    row.append(face, make('b', '', saved[id].name), status);
    row.addEventListener('click', () => select(id));
    const li = make('li');
    li.append(row);
    return li;
  }));
}

async function select(id) {
  current = id;
  bot = null;
  auth = { key: saved[id].key };
  $('replace').checked = false;
  $('token').value = '';
  setSkills(saved[id].skills ?? DEFAULTS);
  drawChat();
  refresh();
  if (await send('check', $('power'), 'טוען…') && bot.running) {
    setSkills(bot.skills);
    drawChat();
    remember();
  }
  watchOnline();
}

function addAnother() {
  current = null;
  bot = null;
  auth = {};
  showError();
  setSkills(DEFAULTS);
  $('replace').checked = false;
  $('remember').checked = installed || Object.keys(saved).length > 0;
  drawChat();
  refresh();
}

// Skills are remembered as soon as they are touched, not only when saved.
function remember() {
  if (!current || !saved[current]) return;
  saved[current].skills = chosen();
  if (bot) Object.assign(saved[current], { name: bot.name, avatar: bot.avatar });
  save();
}

async function forget() {
  const gone = saved[current];
  await syncAlerts([gone.key], false).catch(() => {});
  delete saved[current];
  save();
  const next = Object.keys(saved)[0];
  if (next) select(next); else addAnother();
}

async function loadStates() {
  if (!Object.keys(saved).length) return;
  try {
    const res = await fetch('/api/bot', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'states', keys: Object.values(saved).map((b) => b.key) }) });
    if (res.ok) ({ states } = await res.json());
    drawBots();
  } catch {}
}

const subscription = async () => (await navigator.serviceWorker?.getRegistration())?.pushManager?.getSubscription();

async function syncAlerts(keys, on, greet = false) {
  const sub = await subscription();
  if (!sub || !keys.length) return;
  const res = await fetch('/api/bot', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'notify', keys, subscription: sub, on, greet }) });
  if (!res.ok) throw new Error((await res.json()).error);
}

async function drawAlerts(note) {
  $('alerts').textContent = await subscription().catch(() => null) ? 'כיבוי התראות' : 'הפעלת התראות';
  if (note !== undefined) $('alerts-note').textContent = note;
  $('alerts-note').hidden = !$('alerts-note').textContent;
}

async function toggleAlerts() {
  const keys = Object.values(saved).map((b) => b.key);
  if (!('PushManager' in window) || !('Notification' in window)) {
    return drawAlerts(installed ? 'המכשיר הזה לא תומך בהתראות.' : 'באייפון ההתראות עובדות רק אחרי התקנה: כפתור השיתוף, ואז "הוספה למסך הבית".');
  }
  $('alerts').disabled = true;
  try {
    const old = await subscription();
    if (old) {
      await syncAlerts(keys, false);
      await old.unsubscribe();
      return await drawAlerts('');
    }
    if (await Notification.requestPermission() !== 'granted') return await drawAlerts('ההתראות חסומות. מאשרים אותן בהגדרות של הטלפון עבור האפליקציה.');
    const worker = await navigator.serviceWorker.ready;
    const sub = await worker.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: pushKey });
    try { await syncAlerts(keys, true, true); } catch (err) { await sub.unsubscribe(); throw err; }
    await drawAlerts('נעדכן כשבוט מתנתק, חוזר, או כשנפתחת פנייה.');
  } catch (err) {
    console.warn(err);
    await drawAlerts('לא הצלחנו להפעיל התראות. נסו שוב.');
  } finally {
    $('alerts').disabled = false;
  }
}

function refresh() {
  const known = Boolean(auth.key);
  for (const id of ['token-label', 'token', 'token-note', 'remember-row', 'where']) $(id).hidden = known;
  $('forget').hidden = !current;
  document.body.classList.toggle('saved', Object.keys(saved).length > 0);
  if (current && bot) states[current] = bot.online;
  drawBots();
  const { endpoint, commands } = bot?.replaces ?? { endpoint: false, commands: [] };
  const replacing = Boolean(bot && (endpoint || commands.length));
  $('replace-row').hidden = !replacing;
  if (replacing) {
    $('replace-text').textContent = commands.length
      ? `לבוט כבר יש פקודות (${commands.slice(0, 6).map((c) => `/${c}`).join(', ')}${commands.length > 6 ? ' ועוד' : ''}). להחליף אותן ביכולות מכאן, והקוד הקיים יפסיק לקבל פקודות.`
      : 'הבוט כבר מחובר לשירות אחר. להעביר אותו לכאן.';
  }
  $('power').textContent = bot?.running ? 'כיבוי הבוט' : 'הדלקת הבוט';
  $('power').className = bot?.running ? 'secondary' : 'primary';
  $('save').hidden = !bot?.running;
  $('save').disabled = !chosen().length;
  $('bot').hidden = !bot;
  if (!bot) return;
  $('bot-name').textContent = bot.name;
  $('bot-avatar').src = bot.avatar ?? '/icon.svg';
  const where = bot.servers === 0 ? 'עוד לא נוסף לשרת.' : bot.servers === 1 ? 'נמצא בשרת אחד.' : `נמצא ב־${bot.servers} שרתים.`;
  $('bot-state').textContent = `${bot.running ? 'פועל 24/7.' : 'כבוי.'} ${where}`;
  $('dot').hidden = !bot.running;
  $('dot').dataset.state = bot.online;
  $('dot').textContent = {
    on: 'מחובר עכשיו ומופיע ירוק ב־Discord.',
    soon: 'מתחבר ל־Discord. זה לוקח עד 7 דקות, והסטטוס כאן יתעדכן לבד.',
    bad: 'הטוקן הוחלף ב־Discord. הדביקו את הטוקן החדש.',
    off: 'עונה לפקודות, אבל לא הצלחנו להדליק את הנקודה הירוקה. כבו והדליקו שוב.',
  }[bot.online];
  $('invite').hidden = !bot.running;
  $('invite').href = bot.invite;
}

async function send(action, button, busy) {
  const label = button.textContent;
  showError();
  document.querySelectorAll('button').forEach((b) => (b.disabled = true));
  button.textContent = busy;
  try {
    const res = await fetch('/api/bot', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ action, ...auth, skills: chosen(), replace: $('replace').checked, remember: $('remember').checked && !auth.key }),
    });
    const data = await res.json().catch(() => ({ error: 'השרת לא ענה כמו שצריך. נסו שוב.' }));
    if (data.bot) bot = data.bot;
    if (data.key) {
      auth = { key: data.key };
      current = bot.id;
      saved[current] = { ...saved[current], key: data.key };
      $('token').value = '';
      navigator.storage?.persist?.();
      syncAlerts([data.key], true).catch(() => {});
    }
    // The bot stays in the list; it only needs its new token.
    if (res.status === 401 && auth.key) {
      states[current] = 'bad';
      auth = {};
      $('remember').checked = true;
    }
    if (data.bot && action === 'start') remember();
    if (data.error) showError(data.error);
    return res.ok;
  } catch {
    showError('אין חיבור לשרת. בדקו את האינטרנט ונסו שוב.');
    return false;
  } finally {
    button.textContent = label;
    document.querySelectorAll('button').forEach((b) => (b.disabled = false));
    refresh();
  }
}

// After switching on, keep asking until Discord really shows the bot as online.
let watch;
function watchOnline(tries = 40) {
  clearTimeout(watch);
  if (!tries || !bot?.running || bot.online !== 'soon') return;
  const watched = auth;
  watch = setTimeout(async () => {
    try {
      const res = await fetch('/api/bot', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'check', ...watched }) });
      const data = await res.json();
      // Only the connection state: skills being edited must not jump back.
      if (bot && auth === watched && data.bot) { bot.online = data.bot.online; refresh(); }
    } catch {}
    watchOnline(tries - 1);
  }, 12_000);
}

async function switchOn() {
  if (!auth.key) auth = { token: $('token').value.trim() };
  if (!auth.key && !auth.token) return showError('הדביקו כאן את הטוקן של הבוט.');
  if (!bot) {
    if (!await send('check', $('power'), 'מדליק…')) return;
    if (bot.running) {
      setSkills(bot.skills);
      drawChat();
    }
    if ((bot.replaces.endpoint || bot.replaces.commands.length) && !$('replace').checked) {
      return showError('סמנו את האישור למטה ולחצו שוב על "הדלקת הבוט".');
    }
  }
  if (!chosen().length) return showError('צריך לבחור לפחות יכולת אחת.');
  await send('start', $('power'), 'מדליק…');
  watchOnline();
}

$('form').addEventListener('submit', (e) => {
  e.preventDefault();
  if (bot?.running) send('stop', $('power'), 'מכבה…');
  else switchOn();
});
// A loaded bot belongs to the token that was used, not to a new one.
$('token').addEventListener('input', () => {
  if (!bot) return;
  bot = null;
  $('replace').checked = false;
  refresh();
});
$('replace').addEventListener('change', refresh);
$('save').addEventListener('click', async () => { await send('start', $('save'), 'שומר…'); watchOnline(); });

$('forget').addEventListener('click', forget);
$('add').addEventListener('click', () => { addAnother(); $('token').focus(); });
$('alerts').addEventListener('click', toggleAlerts);

$('remember').checked = installed;
$('install').hidden = installed;
let prompt;
addEventListener('beforeinstallprompt', (e) => {
  e.preventDefault();
  prompt = e;
  $('install-now').hidden = false;
});
$('install-now').addEventListener('click', () => { prompt.prompt(); $('install-now').hidden = true; });
addEventListener('appinstalled', () => ($('install').hidden = true));
navigator.serviceWorker?.register('/sw.js').catch(() => {});

document.addEventListener('visibilitychange', () => { if (!document.hidden) loadStates(); });

const tick = () => ($('clock').textContent = new Date().toLocaleTimeString('he-IL', { hour: '2-digit', minute: '2-digit', hour12: false }));
tick();
setInterval(tick, 5000);

try {
  ({ skills, push: pushKey } = await (await fetch('/api/bot')).json());
  drawSkills();
  drawAlerts();
  loadStates();
  const asked = new URLSearchParams(location.search).get('bot');
  const first = saved[asked] ? asked : Object.keys(saved)[0];
  if (first) select(first);
  drawChat();
} catch {
  showError('אין חיבור לשרת. בדקו את האינטרנט ופתחו שוב.');
}
refresh();
