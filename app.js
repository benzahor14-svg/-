// [מילה, תרגום, ציור, משפט להשלמה, תרגום המשפט]
const words=[
  ['Peace','שלום','🕊️','We want ___ in the world.','אנחנו רוצים שלום בעולם.'],
  ['Chance','הזדמנות','🌟','Please give me one more ___.','תנו לי בבקשה עוד הזדמנות אחת.'],
  ['War','מלחמה','⚔️','A ___ makes people sad.','מלחמה גורמת לאנשים להיות עצובים.'],
  ['Love','אהבה','❤️','I ___ my family.','אני אוהב/ת את המשפחה שלי.'],
  ['People','אנשים','👥','Many ___ live in my city.','הרבה אנשים גרים בעיר שלי.'],
  ['Together','ביחד','🤝','Let\'s play ___!','בואו נשחק ביחד!'],
  ['Hope','תקווה','🌈','There is always ___.','תמיד יש תקווה.'],
  ['Talk','לדבר','💬','Can we ___ about it?','אפשר לדבר על זה?'],
  ['Listen','להקשיב','👂','Please ___ to the teacher.','הקשיבו בבקשה למורה.'],
  ['Respect','כבוד','🙌','Treat everyone with ___.','התייחסו לכולם בכבוד.'],
  ['Fight','לריב','😠','Friends sometimes ___ and then make up.','חברים לפעמים רבים ואז משלימים.'],
  ['World','עולם','🌍','The ___ is big and beautiful.','העולם גדול ויפה.']
];
const CARDS=0,PICTURE=1,LISTEN=2,MATCH=3,MEMORY=4,SPELL=5,SENTENCE=6,REVIEW=7;
const games=[
  ['📖','כרטיסיות','לחצו על כרטיס כדי לשמוע את המילה וחזרו עליה בקול.'],
  ['🖼️','מה בתמונה?','בחרו את המילה באנגלית שמתאימה לציור ולתרגום.'],
  ['🎧','מה שמעתי?','הקשיבו למילה ובחרו את הפירוש שלה בעברית.'],
  ['🧩','התאמה','בחרו מילה באנגלית ואת הפירוש שלה בעברית.'],
  ['🎴','זיכרון','הפכו שני קלפים וחפשו מילה באנגלית ופירוש בעברית.'],
  ['🔤','איות','לחצו על האותיות לפי הסדר או הקלידו אותן, משמאל לימין.'],
  ['✏️','משפטים','בחרו את המילה שחסרה במשפט.'],
  ['🎯','חזרה','כאן מתרגלים רק מילים שטעיתם בהן. בחרו את הפירוש הנכון.']
];
const $=s=>document.querySelector(s),main=$('main'),nav=$('nav');

/* ---------- שמירה והגדרות ---------- */
function load(key,base){try{return {...base,...JSON.parse(localStorage.getItem(key))}}catch{return {...base}}}
function save(key,value){try{localStorage.setItem(key,JSON.stringify(value))}catch{/* אחסון חסום: ממשיכים בלי שמירה */}}
const accessBase={text:'1',theme:'light',spacing:false,still:false};
const settings=load('peace-settings',{volume:100,speed:'1',size:'12',effects:true,auto:false,...accessBase});
let saved=load('peace-progress',{stars:{},hard:[]});

function applySettings(){
  const root=document.documentElement;
  root.style.setProperty('--scale',settings.text);
  root.dataset.text=settings.text;
  root.dataset.colors=settings.theme;
  root.dataset.spacing=settings.spacing;
  root.dataset.still=settings.still;
  document.querySelectorAll('dialog input').forEach(el=>{
    if(el.type==='radio')el.checked=settings[el.name]===el.value;
    else if(el.type==='checkbox')el.checked=settings[el.dataset.set];
    else el.value=settings[el.dataset.set];
  });
  if(player)player.volume=settings.volume/100;
}
document.querySelectorAll('dialog input').forEach(el=>el.addEventListener('input',()=>{
  settings[el.name||el.dataset.set]=el.type==='checkbox'?el.checked:el.type==='range'?+el.value:el.value;
  save('peace-settings',settings);applySettings();
}));
[['#open-settings','#settings'],['#open-access','#access']].forEach(([b,d])=>{
  $(b).onclick=()=>{$('#reset-msg').textContent='';askReset(false);$(d).showModal()};
  $(d+' .go').onclick=()=>$(d).close();
  $(d).addEventListener('click',e=>{if(e.target===$(d))$(d).close()});
});
let resetArmed=false;
function askReset(on){resetArmed=on;$('#reset').textContent=on?'לחצו שוב כדי למחוק':'מחיקת ההתקדמות'}
$('#reset').onclick=()=>{
  if(!resetArmed){askReset(true);return}
  askReset(false);saved={stars:{},hard:[]};save('peace-progress',saved);
  $('#reset-msg').textContent='ההתקדמות נמחקה.';
  if(mode===CARDS||mode===REVIEW)start(mode);
};
$('#reset-access').onclick=()=>{Object.assign(settings,accessBase);save('peace-settings',settings);applySettings()};

/* ---------- קול ---------- */
let player,active,audioCtx;
function stop(){
  if(player)player.pause();
  window.speechSynthesis?.cancel();
  active?.classList.remove('playing');$('#err').textContent='';
}
function play(i,el){
  stop();
  const a=player=new Audio(words[i][0]+'-warm.mp3');
  a.volume=settings.volume/100;a.defaultPlaybackRate=a.playbackRate=+settings.speed;
  active=el;el?.classList.add('playing');
  const end=()=>el?.classList.remove('playing');
  a.onended=end;
  a.play().catch(e=>{
    if(a!==player||e.name==='AbortError')return;
    end();
    // הקובץ לא נטען: משתמשים בקול של הדפדפן
    if(e.name==='NotSupportedError'&&window.speechSynthesis){
      const u=new SpeechSynthesisUtterance(words[i][0]);
      u.lang='en-US';u.rate=+settings.speed;u.volume=settings.volume/100;speechSynthesis.speak(u);
    }else $('#err').textContent='לחצו שוב על הרמקול להשמעה';
  });
}
function effect(ok){
  if(!settings.effects||!settings.volume)return;
  try{
    audioCtx??=new AudioContext();
    const t=audioCtx.currentTime;
    (ok?[660,880]:[220]).forEach((f,k)=>{
      const o=audioCtx.createOscillator(),g=audioCtx.createGain();
      o.frequency.value=f;g.gain.setValueAtTime(.08*settings.volume/100,t+k*.1);
      g.gain.exponentialRampToValueAtTime(.0001,t+k*.1+.18);
      o.connect(g).connect(audioCtx.destination);o.start(t+k*.1);o.stop(t+k*.1+.2);
    });
  }catch{/* אין תמיכה בצלילים */}
}

/* ---------- עזרים ---------- */
let mode,deck,total,count,first,lock,timer,errors,onKey;
const en=t=>'<bdi lang="en" dir="ltr">'+t+'</bdi>';
const pic=t=>'<span aria-hidden="true">'+t+'</span>';
function shuffle(a){a=[...a];for(let i=a.length-1;i>0;i--){let j=Math.floor(Math.random()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}
// aria-disabled במקום disabled, כדי שהמיקוד במקלדת לא יאבד
const off=b=>b.setAttribute('aria-disabled','true'),isOff=b=>b.getAttribute('aria-disabled')==='true';
function button(parent,html,fn,cls=''){
  const b=document.createElement('button');b.type='button';b.innerHTML=html;b.className=cls;
  b.onclick=()=>{if(!isOff(b))fn(b)};parent.append(b);return b;
}
function msg(html,ok=false){$('#msg').innerHTML=html;$('#msg').className=ok?'good':''}
function progress(){$('#bar').innerHTML='<b>'+count+' מתוך '+total+'</b><progress aria-label="התקדמות במשחק" max="'+total+'" value="'+count+'"></progress>'}
function miss(...list){list.forEach(i=>{errors.add(i);if(!saved.hard.includes(i))saved.hard.push(i)});save('peace-progress',saved)}
function correct(i){
  if(!errors.has(i)){
    saved.stars[i]=Math.min(3,(saved.stars[i]||0)+1);
    if(mode===REVIEW)saved.hard=saved.hard.filter(x=>x!==i);
    save('peace-progress',saved);
  }
  count++;progress();play(i);effect(true);
}

/* ---------- מסכים ---------- */
games.forEach(([icon,name],i)=>button(nav,pic(icon)+name,()=>start(i)));
function start(i){
  clearTimeout(timer);stop();mode=i;count=0;errors=new Set();
  deck=i===REVIEW?shuffle(saved.hard):shuffle(words.map((_,j)=>j)).slice(0,+settings.size);
  total=deck.length;
  [...nav.children].forEach((b,j)=>b.setAttribute('aria-pressed',j===i));
  render();
}
function cardsScreen(){
  main.innerHTML='<h2 class="cards-title">'+games[CARDS][1]+'</h2><p>'+games[CARDS][2]+'<br>כל תשובה נכונה בלי טעות מוסיפה למילה כוכב.</p><div class="cards"></div>';
  words.forEach(([w,h,e],i)=>{
    const n=saved.stars[i]||0;
    button($('.cards'),'<span class="pic" aria-hidden="true">'+e+'</span><b lang="en">'+w+'</b><span>'+h+'</span><small><span aria-hidden="true">'+'★'.repeat(n)+'☆'.repeat(3-n)+'</span> 🔊 השמעה</small>',b=>play(i,b))
      .setAttribute('aria-label',w+', '+h+'. '+n+' מתוך 3 כוכבים. השמעה');
  });
}
function resultScreen(){
  const good=total-errors.size;
  main.innerHTML='<section class="panel"><div class="big pop" aria-hidden="true">🏆</div><h2 tabindex="-1">כל הכבוד! סיימתם את המשחק</h2><p>'+good+' מתוך '+total+' מילים בלי טעות ובלי רמז.</p><p>'+(errors.size?'אלה המילים שכדאי לשמוע שוב:':'בואו נשמע שוב מילים שתרגלנו:')+'</p><div class="grid"></div><div id="actions"></div></section>';
  (errors.size?[...errors]:deck.slice(0,4)).forEach(i=>button($('.grid'),'🔊 '+en(words[i][0])+' · '+words[i][1],b=>play(i,b)));
  if(saved.hard.length)button($('#actions'),'🎯 חזרה על מילים קשות',()=>start(REVIEW),'go');
  button($('#actions'),'משחק נוסף',()=>start(mode%SENTENCE+1),'go');
  if(mode!==REVIEW)button($('#actions'),'שוב באותו משחק',()=>start(mode),'hint');
}
function render(moveFocus=false){
  clearTimeout(timer);lock=false;first=null;onKey=null;
  if(mode===CARDS)cardsScreen();
  else if(!total){
    main.innerHTML='<section class="panel"><div class="big" aria-hidden="true">🎯</div><h2>אין כרגע מילים לחזרה</h2><p>מילים שתטעו בהן או תיעזרו ברמז יופיעו כאן.</p><div id="actions"></div></section>';
    button($('#actions'),'למשחק תמונות',()=>start(PICTURE),'go');
  }
  else if(count===total)resultScreen();
  else gameScreen();
  if(moveFocus)$('main h2').focus();
}
function gameScreen(){
  const [icon,name,tip]=games[mode];
  main.innerHTML='<section class="panel"><h2 tabindex="-1">'+pic(icon)+' '+name+'</h2><div id="bar"></div><p>'+tip+'</p><div id="task"></div><div id="msg" role="status"></div><div id="actions"></div></section>';
  progress();
  const t=$('#task');
  if(mode===MATCH||mode===MEMORY){pairs(t);return}
  const i=deck[count],[w,h,e,s,sh]=words[i];
  if(mode===PICTURE||mode===SPELL)t.innerHTML='<div class="big" aria-hidden="true">'+e+'</div><h2>'+h+'</h2>';
  if(mode===REVIEW)t.innerHTML='<div class="big" lang="en" dir="ltr">'+w+'</div>';
  if(mode===SENTENCE)t.innerHTML='<div class="sentence" lang="en" dir="ltr">'+s.replace('___','<span id="gap" aria-label="blank">_____</span>')+'</div><p>'+sh+'</p>';
  let speaker;
  if(mode!==SENTENCE)speaker=button(t,'🔊 '+(mode===LISTEN?'האזנה חוזרת':'השמעה'),b=>play(i,b),'go');
  if(mode===SPELL){spell(t,i);return}
  choose(t,i);
  if(mode===LISTEN)play(i,speaker);
}
function choose(t,i){
  const [w,h,e]=words[i],english=mode===PICTURE||mode===SENTENCE;
  const g=document.createElement('div');g.className='grid';t.append(g);
  const others=shuffle(words.map((_,j)=>j).filter(j=>j!==i)).slice(0,3);
  shuffle([i,...others]).forEach(j=>button(g,english?en(mode===SENTENCE?words[j][0].toLowerCase():words[j][0]):pic(words[j][2])+' '+words[j][1],b=>{
    if(lock)return;
    if(i===j){
      b.className='done pop';
      if(mode===SENTENCE)$('#gap').replaceWith(Object.assign(document.createElement('u'),{textContent:w.toLowerCase()}));
      finish(i);
    }else{miss(i);off(b);b.className='wrong';effect(false);msg('כמעט! נסו שוב או השתמשו ברמז.')}
  }));
  onKey=k=>{if(/^[1-4]$/.test(k))g.children[k-1].click()};
  button($('#actions'),'💡 רמז',()=>{miss(i);msg(english?'האות הראשונה היא '+en(w[0]):mode===LISTEN?en(w)+' '+pic(e):'הפירוש מתחיל באות '+h[0])},'hint');
}
function finish(i){lock=true;correct(i);msg('נכון! '+en(words[i][0])+' · '+words[i][1],true);next()}
function next(){
  onKey=null;
  const a=$('#actions');a.replaceChildren();
  button(a,count===total?'לתוצאות':mode===MATCH||mode===MEMORY?'לסבב הבא':'למילה הבאה',()=>render(true),'go').focus();
  if(settings.auto)timer=setTimeout(function go(){
    // לא מתקדמים כשחלון ההגדרות פתוח
    if($('dialog[open]'))timer=setTimeout(go,1000);else render(true);
  },2500);
}
function pairs(t){
  const memory=mode===MEMORY,group=deck.slice(count,count+4),goal=count+group.length;
  const right=shuffle(group);
  const cards=memory?shuffle(group.flatMap(i=>[[i,0],[i,1]])):right.flatMap((i,k)=>[[i,1],[group[k],0]]);
  t.className='grid';
  const hide=b=>{b.className='back';b.textContent='?';b.setAttribute('aria-label',b.dataset.name)};
  cards.forEach(([i,side],k)=>{
    const label=side?pic(words[i][2])+' '+words[i][1]:en(words[i][0]);
    const b=button(t,label,()=>{
      if(lock)return;
      if(first?.b===b){if(!memory){b.className='';b.removeAttribute('aria-pressed');first=null;msg('')}return}
      if(memory){b.innerHTML=label;b.removeAttribute('aria-label')}
      b.className='selected';if(!memory)b.setAttribute('aria-pressed','true');
      if(!side)play(i);
      if(!first){first={i,b};msg((memory?label+' · ':'')+'בחרו את בן הזוג');return}
      const prev=first,both=[b,prev.b];first=null;
      both.forEach(x=>x.removeAttribute('aria-pressed'));
      if(i===prev.i){
        both.forEach(x=>{off(x);x.className='done pop'});
        correct(i);msg('יפה! '+en(words[i][0])+' · '+words[i][1],true);
        if(count===goal){lock=true;next()}
      }else{
        // בזיכרון ניחוש שגוי הוא חלק מהמשחק, ולכן הוא לא נחשב טעות
        lock=true;effect(false);if(!memory)miss(i,prev.i);
        msg((memory?label+' · ':'')+'נסו זוג אחר');
        timer=setTimeout(()=>{both.forEach(x=>memory?hide(x):x.className='');lock=false},memory?1800:650);
      }
    });
    if(memory){b.dataset.name='קלף '+(k+1);hide(b)}
  });
  button($('#actions'),'💡 רמז',()=>{
    if(lock)return;
    const i=first?.i??cards.find((_,k)=>!isOff(t.children[k]))[0];
    miss(i);msg(en(words[i][0])+' · '+words[i][1]);play(i);
  },'hint');
}
function spell(t,i){
  const w=words[i][0].toLowerCase();let used='';
  const out=document.createElement('output');out.dir='ltr';out.lang='en';t.append(out);
  const g=document.createElement('div');g.dir='ltr';g.lang='en';g.className='letters';t.append(g);
  const draw=()=>{out.textContent=used.padEnd(w.length,'_')};
  const wrong=()=>{miss(i);effect(false);msg('נסו אות אחרת. אפשר ללחוץ על רמז.')};
  draw();
  let tiles=shuffle(w);if(tiles.join('')===w)tiles.push(tiles.shift());
  tiles.forEach(c=>button(g,c,b=>{
    if(lock)return;
    if(w[used.length]!==c){wrong();return}
    off(b);used+=c;draw();
    if(used===w)finish(i);else msg('יפה, המשיכו!',true);
  }));
  onKey=k=>{
    if(!/^[a-z]$/i.test(k))return;
    const b=[...g.children].find(x=>x.textContent===k.toLowerCase()&&!isOff(x));
    if(b)b.click();else wrong();
  };
  button($('#actions'),'💡 האות הבאה',()=>{miss(i);msg('האות הבאה היא '+en(w[used.length]))},'hint');
}
document.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.metaKey||e.altKey||e.repeat||$('dialog[open]'))return;
  onKey?.(e.key);
});

applySettings();
start(CARDS);
