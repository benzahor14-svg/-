import { upload } from '@vercel/blob/client';
import { MAX_BYTES, cleanName, newCode } from './shared.js';

const $ = (id) => document.getElementById(id);
const bar = $('bar');
let controller = null;

function say(text, isError = false) {
  $('message').textContent = text;
  $('message').classList.toggle('error', isError);
}

function show(state) {
  bar.dataset.state = state;
  $('file').disabled = state !== 'idle';
  $('pick').hidden = state !== 'idle';
  $('progress').hidden = $('cancel').hidden = state !== 'busy';
  $('link').hidden = $('actions').hidden = state !== 'done';
  $('fill').style.transform = 'scaleX(0)';
}

function formatSize(bytes) {
  const mb = bytes / 1024 / 1024;
  if (mb >= 1) return `${mb.toFixed(1)}MB`;
  return `${Math.max(1, Math.round(bytes / 1024))}KB`;
}

async function send(file) {
  if (file.size > MAX_BYTES) return say('הקובץ גדול מ־500MB. בחרו קובץ קטן יותר.', true);
  if (!file.size) return say('הקובץ ריק. בחרו קובץ אחר.', true);

  const code = newCode();
  controller = new AbortController();
  show('busy');
  say('');
  $('progress').textContent = 'מתחילים להעלות';
  try {
    await upload(`f/${code}/${cleanName(file.name)}`, file, {
      access: 'public',
      handleUploadUrl: '/api/upload',
      multipart: file.size > 10 * 1024 * 1024,
      abortSignal: controller.signal,
      onUploadProgress: ({ percentage }) => {
        // The last event can arrive after the upload has finished.
        if (bar.dataset.state !== 'busy') return;
        $('fill').style.transform = `scaleX(${percentage / 100})`;
        $('progress').textContent = `${Math.floor(percentage)}% הועלו`;
      },
    });
    $('host').textContent = `${location.host}/`;
    $('code').textContent = code;
    $('link').href = `/${code}`;
    show('done');
    // Isolated left-to-right, so a Hebrew name keeps its extension at the end.
    say(`הקישור מוכן: \u2066${file.name}\u2069`);
    $('copy').focus();
  } catch (error) {
    const cancelled = controller.signal.aborted;
    if (!cancelled) console.error(error);
    show('idle');
    say(cancelled ? 'ההעלאה בוטלה.' : 'ההעלאה נכשלה. בדקו את החיבור לאינטרנט ונסו שוב.', !cancelled);
  } finally {
    controller = null;
  }
}

$('file').addEventListener('change', (event) => {
  const [file] = event.target.files;
  event.target.value = '';
  if (file) send(file);
});
$('cancel').addEventListener('click', () => controller?.abort());
$('again').addEventListener('click', () => {
  show('idle');
  say('');
  $('file').focus();
});
$('copy').addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText($('link').href);
    say('הקישור הועתק.');
  } catch {
    say('הדפדפן חסם את ההעתקה. סמנו את הקישור והעתיקו ידנית.', true);
  }
});

$('check').addEventListener('click', async () => {
  const code = $('code').textContent;
  $('check').disabled = true;
  say('בודקים את הקישור');
  try {
    const res = await fetch(`/api/download?code=${code}&check=1`);
    if (!res.ok) throw new Error(`Check returned ${res.status}`);
    const { size } = await res.json();
    $('link').click();
    say(`הקישור עובד. הקובץ (${formatSize(size)}) יורד עכשיו לתיקיית ההורדות.`);
  } catch (error) {
    console.error(error);
    say('הבדיקה נכשלה. חכו כמה שניות ולחצו שוב על "בדיקת ההורדה".', true);
  } finally {
    $('check').disabled = false;
  }
});
$('sample').addEventListener('click', () => {
  // During an upload, the message area belongs to the upload.
  if (!controller) say('קובץ הניסיון יורד עכשיו לתיקיית ההורדות.');
});

// Drops are accepted anywhere, so a near miss does not navigate to the file.
addEventListener('dragover', (event) => {
  event.preventDefault();
  if (bar.dataset.state === 'idle') bar.dataset.state = 'over';
});
addEventListener('dragleave', (event) => {
  if (!event.relatedTarget && bar.dataset.state === 'over') bar.dataset.state = 'idle';
});
addEventListener('drop', (event) => {
  event.preventDefault();
  if (bar.dataset.state !== 'over') return;
  bar.dataset.state = 'idle';
  const { files, items } = event.dataTransfer;
  if (files.length > 1 || items[0]?.webkitGetAsEntry?.()?.isDirectory) {
    return say('אפשר להעלות קובץ אחד בכל פעם. כמה קבצים או תיקייה: דחסו ל־ZIP והעלו אותו.', true);
  }
  if (files[0]) send(files[0]);
});
addEventListener('beforeunload', (event) => {
  if (controller) event.preventDefault();
});
