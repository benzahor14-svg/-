import assert from 'node:assert/strict';
import { test } from 'node:test';
import { reply } from '../lib/bot.js';
import { parseDate } from '../lib/coupons.js';
import { memoryStore } from '../lib/store.js';

const today = '2027-01-15';
const make = () => memoryStore([
  { names: ['זארה', 'Zara'], code: 'Z10', description: '10%', expires: '2027-01-15' },
  { names: ['זארה', 'Zara'], code: 'ZOLD', description: '', expires: '2027-01-14' },
  { names: ['לימור שופ'], code: 'LIM5', description: '', expires: null },
  { names: ['Foot Locker'], code: 'FOOT', description: '', expires: null },
]);
const ask = (text, store = make(), isAdmin = false) => reply({ text, isAdmin, store, today });

test('finds a store in Hebrew, English, in a sentence and with a typo', async () => {
  for (const q of ['זארה', 'ZARA', 'יש לך קופון לזארה?', 'zarra', 'קוד הנחה של זארה']) assert.match(await ask(q), /Z10/, q);
  assert.match(await ask('לימור'), /LIM5/);
  assert.match(await ask('foot'), /FOOT/);
});

test('hides expired coupons, keeps the last valid day', async () => {
  const answer = await ask('זארה');
  assert.match(answer, /Z10/);
  assert.doesNotMatch(answer, /ZOLD/);
});

test('unknown store, filler only, greeting, media and list', async () => {
  for (const q of ['משהו אחר', 'קופון', 'א']) assert.match(await ask(q), /לא מצאתי/, q);
  assert.match(await ask('שלום!'), /בוט הקופונים/);
  assert.match(await ask(null), /בוט הקופונים/);
  assert.match(await ask('חנויות'), /Foot Locker[\s\S]*זארה|זארה[\s\S]*Foot Locker/);
});

test('admin adds, updates and deletes', async () => {
  const store = memoryStore();
  assert.match(await ask('הוסף קפה, Cafe | A1 | מתנה | 31/12/2027', store, true), /נשמר/);
  assert.match(await ask('cafe', store), /A1[\s\S]*31\/12\/2027/);
  await ask('הוסף קפה | a1 | חדש', store, true);
  assert.equal((await store.list()).length, 1);
  assert.match(await ask('מחק A1', store, true), /נמחק/);
  assert.match(await ask('מחק A1', store, true), /לא מצאתי/);
});

test('rejects bad input', async () => {
  const store = memoryStore();
  for (const t of ['הוסף', 'הוסף קפה', 'הוסף קפה | A B', 'הוסף קפה | A | x | 31/02/2027', 'הוסף קפה | A | x | 1/1/2020']) {
    await ask(t, store, true);
  }
  assert.deepEqual(await store.list(), []);
  assert.equal(parseDate('31/02/2027'), null);
  assert.equal(parseDate('1/2/2027'), '2027-02-01');
});

test('non-admins cannot change coupons', async () => {
  const store = make();
  await ask('הוסף קפה | A1', store);
  await ask('מחק Z10', store);
  assert.equal((await store.list()).length, 4);
  assert.ok((await store.list()).some((c) => c.code === 'Z10'));
});
