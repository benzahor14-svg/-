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
  clear: () => { try { localStorage.clear(); } catch {} },
};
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
      refresh();
    });
    row.append(text, input);
    $('skills').append(row);
  }
}

function forget() {
  store.clear();
  auth = {};
  bot = null;
  refresh();
}

function refresh() {
  const saved = Boolean(auth.key);
  for (const id of ['token-label', 'token', 'token-note', 'remember-row', 'where']) $(id).hidden = saved;
  $('forget').hidden = !saved;
  document.body.classList.toggle('saved', saved);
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
    soon: 'מתחבר ל־Discord. זה לוקח עד 5 דקות, והסטטוס כאן יתעדכן לבד.',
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
      store.set('key', data.key);
      $('token').value = '';
    }
    if (res.status === 401 && auth.key) forget();
    if (res.ok && action === 'start') store.set('skills', JSON.stringify(chosen()));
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
  }, 8000);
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

const tick = () => ($('clock').textContent = new Date().toLocaleTimeString('he-IL', { hour: '2-digit', minute: '2-digit', hour12: false }));
tick();
setInterval(tick, 5000);

try {
  ({ skills } = await (await fetch('/api/bot')).json());
  drawSkills();
  const key = store.get('key');
  if (key) {
    auth = { key };
    const last = JSON.parse(store.get('skills') ?? 'null');
    if (last) setSkills(last);
    refresh();
    if (await send('check', $('power'), 'טוען…') && bot.running) setSkills(bot.skills);
    watchOnline();
  }
  drawChat();
} catch {
  showError('אין חיבור לשרת. בדקו את האינטרנט ופתחו שוב.');
}
refresh();
