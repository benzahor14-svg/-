// node tests/render.js <three package dir> <snapshots dir>
const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');
const [three,snap]=process.argv.slice(2);
(async()=>{const srv=http.createServer((q,r)=>{const u=q.url.split('?')[0];const f=u.startsWith('/three/')?path.join(three,u.slice(7)):u.startsWith('/snap/')?path.join(snap,u.slice(6)):path.join(__dirname,'render.html');
 r.setHeader('content-type',f.endsWith('.js')?'text/javascript':f.endsWith('json')?'application/json':'text/html');fs.existsSync(f)?fs.createReadStream(f).pipe(r):(r.statusCode=404,r.end())}).listen(0);
 const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
 await Promise.all(fs.readdirSync(snap).filter(f=>f.endsWith('.json')).map(async f=>{const n=f.slice(0,-5),vp=JSON.parse(fs.readFileSync(path.join(snap,f))).vp;const p=await b.newPage({viewport:{width:vp[0],height:vp[1]}});p.on('pageerror',e=>{console.log(n,e.message);process.exit(1)});
 await p.goto(`http://localhost:${srv.address().port}/#${n}`);await p.waitForFunction(()=>document.title=='done',null,{timeout:50000});await p.screenshot({path:path.join(snap,n+'.png')})}));
 await b.close();srv.close()})();
