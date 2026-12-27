import assert from 'node:assert/strict';
import { once } from 'node:events';
import { test } from 'node:test';
import { WebSocketServer } from 'ws';

process.env.BOT_SECRET = 'x'.repeat(40);
const { seal } = await import('../lib/seal.js');
const { openToken } = await import('../presence/open.js');
const { connect } = await import('../presence/gateway.js');

async function fakeDiscord(t, onMessage, hello = 40) {
  const server = new WebSocketServer({ port: 0 });
  await once(server, 'listening');
  const url = `ws://localhost:${server.address().port}`;
  const seen = [];
  server.on('connection', (ws) => {
    const send = (m) => ws.send(JSON.stringify(m));
    send({ op: 10, d: { heartbeat_interval: hello } });
    ws.on('message', (raw) => { const m = JSON.parse(raw); seen.push(m); onMessage(m, { send, ws, url }); });
  });
  t.after(() => { server.clients.forEach((c) => c.terminate()); server.close(); });
  return { url, seen };
}
const until = async (check) => { for (let i = 0; i < 200; i++) { if (check()) return; await new Promise((r) => setTimeout(r, 10)); } assert.fail('timed out'); };
const ready = ({ send, url }) => send({ op: 0, s: 1, t: 'READY', d: { session_id: 'sid', resume_gateway_url: url } });

test('worker opens what the site sealed', () => {
  assert.equal(openToken(seal({ publicKey: 'ab'.repeat(32), token: 'secret-token' }), process.env.BOT_SECRET), 'secret-token');
});

test('identifies as online and keeps sending heartbeats', async (t) => {
  const { url, seen } = await fakeDiscord(t, (m, c) => { if (m.op === 2) ready(c); if (m.op === 1) c.send({ op: 11 }); });
  const stop = connect('tok', { url, log() {} });
  t.after(stop);
  await until(() => seen.filter((m) => m.op === 1).length >= 4);
  assert.equal(seen.find((m) => m.op === 2).d.presence.status, 'online');
  assert.equal(seen.filter((m) => m.op === 2).length, 1);
});

test('resumes when Discord stops answering heartbeats', async (t) => {
  const { url, seen } = await fakeDiscord(t, (m, c) => { if (m.op === 2) ready(c); if (m.op === 6) c.send({ op: 0, s: 2, t: 'RESUMED', d: {} }); });
  const stop = connect('tok', { url, log() {}, retryMs: 5 });
  t.after(stop);
  await until(() => seen.some((m) => m.op === 6));
  assert.deepEqual(seen.find((m) => m.op === 6).d, { token: 'tok', session_id: 'sid', seq: 1 });
});

test('identifies again when the session cannot be resumed', async (t) => {
  let first = true;
  const { url, seen } = await fakeDiscord(t, (m, c) => { if (m.op === 2 && first) { first = false; c.send({ op: 9, d: false }); } });
  const stop = connect('tok', { url, log() {}, retryMs: 5 });
  t.after(stop);
  await until(() => seen.filter((m) => m.op === 2).length === 2);
});

test('gives up on a bad token instead of hammering Discord', async (t) => {
  const { url, seen } = await fakeDiscord(t, (m, { ws }) => { if (m.op === 2) ws.close(4004); });
  const logs = [];
  connect('tok', { url, log: (m) => logs.push(m), retryMs: 5 });
  await until(() => logs.length);
  await new Promise((r) => setTimeout(r, 100));
  assert.match(logs[0], /gave up/);
  assert.equal(seen.filter((m) => m.op === 2).length, 1);
});

test('eilat: a reset token is reported once and not retried', async () => {
  process.env.EILAT_DATA = '{}';
  const { writeFileSync, mkdtempSync } = await import('node:fs');
  const script = `${mkdtempSync('/tmp/eilat-')}/bot.mjs`;
  writeFileSync(script, 'process.exit(1)');
  const { runEilat } = await import('../presence/eilat.js');
  const states = [];
  const stop = runEilat('t', { log() {}, script, retryMs: 5, tokenWorks: async () => false, onState: (s) => states.push(s) });
  await until(() => states.includes('bad'));
  await new Promise((r) => setTimeout(r, 200));
  stop();
  assert.deepEqual(states, [false, 'bad']);
});
