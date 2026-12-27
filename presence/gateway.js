// A minimal Discord Gateway connection. It only keeps the bot shown as online;
// commands still go to the site over HTTP.
const GATEWAY = 'wss://gateway.discord.gg';
// Bad token, or a setting only the bot's owner can fix: retrying can't help.
const FATAL = new Set([4004, 4010, 4011, 4012, 4013, 4014]);

export function connect(token, { url = GATEWAY, log = console.log, onState = () => {}, retryMs = 5000 } = {}) {
  let ws, beat, retry, seq = null, session = null, stopped = false, failures = 0;

  function open() {
    const socket = new WebSocket(`${session?.url ?? url}/?v=10&encoding=json`);
    ws = socket;
    let acked = true, finished = false;
    const send = (op, d) => socket.readyState === 1 && socket.send(JSON.stringify({ op, d }));

    // close() on a dead connection can take minutes to report back, so
    // reconnecting never waits for the close event.
    const finish = (code) => {
      if (finished) return;
      finished = true;
      clearInterval(beat);
      clearTimeout(beat);
      try { socket.close(4000); } catch {}
      if (stopped) return;
      if (FATAL.has(code)) { onState(code === 4004 ? 'bad' : false); return log(`gave up, Discord closed with ${code}`); }
      // One dropped connection is routine; several in a row is an outage.
      if (failures === 2) onState(false);
      if (code === 4007 || code === 4009) session = null;
      const wait = Math.min(retryMs * 2 ** failures++, 300_000);
      log(`disconnected (${code}), retrying in ${wait}ms`);
      retry = setTimeout(open, wait);
    };
    const heartbeat = () => {
      if (!acked) return finish('no heartbeat reply');
      acked = false;
      send(1, seq);
    };

    socket.onmessage = ({ data }) => {
      const { op, d, s, t } = JSON.parse(data);
      if (s) seq = s;
      if (op === 10) {
        clearInterval(beat);
        beat = setTimeout(() => {
          heartbeat();
          if (!finished) beat = setInterval(heartbeat, d.heartbeat_interval);
        }, d.heartbeat_interval * Math.random());
        if (session) send(6, { token, session_id: session.id, seq });
        else send(2, { token, intents: 0, properties: { os: 'linux', browser: 'bot-er', device: 'bot-er' }, presence: { since: null, activities: [], status: 'online', afk: false } });
      } else if (op === 11) acked = true;
      else if (op === 1) send(1, seq);
      else if (op === 7) finish('reconnect asked');
      else if (op === 9) {
        if (!d) { session = null; seq = null; }
        finish('session ended');
      } else if (op === 0 && (t === 'READY' || t === 'RESUMED')) {
        if (t === 'READY') session = { id: d.session_id, url: d.resume_gateway_url };
        failures = 0;
        onState(true);
        log(t === 'READY' ? 'online' : 'online again');
      }
    };
    socket.onerror = () => finish('error');
    socket.onclose = ({ code }) => finish(code);
  }

  open();
  return () => {
    stopped = true;
    clearInterval(beat);
    clearTimeout(beat);
    clearTimeout(retry);
    try { ws.close(1000); } catch {}
  };
}
