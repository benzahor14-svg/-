// Try the bot in the terminal, as an admin. Nothing is sent or saved.
import { createInterface } from 'node:readline';
import { reply } from '../lib/bot.js';
import { memoryStore } from '../lib/store.js';

const store = memoryStore([
  { names: ['חנות לדוגמה', 'Demo'], code: 'DEMO10', description: '10% הנחה (קופון לדוגמה)', expires: null },
]);
const rl = createInterface({ input: process.stdin, output: process.stdout, prompt: '\nאתה: ' });
console.log('כתבו הודעה. ליציאה: Ctrl+C');
rl.prompt();
for await (const text of rl) {
  console.log(`\nבוט: ${await reply({ text, isAdmin: true, store })}`);
  rl.prompt();
}
