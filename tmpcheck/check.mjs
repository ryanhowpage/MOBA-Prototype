import http from 'node:http'; import fs from 'node:fs'; import crypto from 'node:crypto'
import {spawn,execSync} from 'node:child_process'; import {setTimeout as sleep} from 'node:timers/promises'
const REAL='https://ewr1.vultrobjects.com/relay-updates/'
const man=await (await fetch(REAL+'channels/main/manifest.json')).json()
const big=man.files.reduce((a,b)=>a.size>b.size?a:b), small=man.files.reduce((a,b)=>a.size<b.size?a:b)
const old={...man,version:'old-test',files:[{...small,path:man.exe}]}
let serveOld=true, bigConns=0; const log=[]; const t0=Date.now()
const say=(...a)=>console.log(((Date.now()-t0)/1000).toFixed(1)+'s',...a)
http.createServer(async(q,s)=>{ try{
  const p=q.url.slice(1).split('?')[0]
  if(p==='channels/main/manifest.json'){s.setHeader('content-type','application/json');return s.end(JSON.stringify(serveOld?old:man))}
  const h={}; for(const k of ['range','if-range']) if(q.headers[k]) h[k]=q.headers[k]
  const r=await fetch(REAL+p,{headers:h})
  const o={}; for(const k of ['etag','content-range','content-length','content-type']) if(r.headers.get(k)) o[k]=r.headers.get(k)
  s.writeHead(r.status,o)
  let crawl=false
  if(p.endsWith(big.sha256)){ bigConns++; crawl=bigConns===1; say('big file request',bigConns,'range',q.headers.range||'none','port',q.socket.remotePort,'status',r.status,crawl?'CRAWLS at 0.4 MB/s':'full speed'); s.on('close',()=>say('request closed')) }
  for await(const c of r.body){ if(s.destroyed) break
    if(crawl){ for(let i=0;i<c.length&&!s.destroyed;i+=40000){ s.write(c.subarray(i,i+40000)); await sleep(100) } }
    else if(!s.write(c)) await new Promise(f=>{s.once('drain',f);s.once('close',f)}) }
  s.end() }catch(e){say('proxy',e.message);s.destroy()} }).listen(8099,'127.0.0.1')
let port=9222
async function launch(dir,url){ port++
  execSync(`reg add HKLM\\Software\\Policies\\Microsoft\\Edge\\WebView2\\AdditionalBrowserArguments /v RelayLauncher.exe /t REG_SZ /d --remote-debugging-port=${port} /f`)
  const env={...process.env,WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS:'--remote-debugging-port='+port}; if(url) env.RELAY_LAUNCHER_URL=url
  const p=spawn(process.cwd()+'\\'+dir+'\\RelayLauncher.exe',['-preview'],{cwd:dir,env}); let ws,id=0; const wait={}
  for(let i=0;i<60&&!ws;i++){ await sleep(500); try{ const l=await (await fetch(`http://127.0.0.1:${port}/json`)).json(); const t=l.find(x=>x.type==='page'); if(t){ws=new WebSocket(t.webSocketDebuggerUrl); await new Promise((a,b)=>{ws.onopen=a;ws.onerror=b})} }catch(e){ws=undefined; if(i%20==19) say('wait',e.message,e.cause?.code)} }
  if(!ws){ say('exit code',p.exitCode); console.log(execSync('powershell -c "Get-CimInstance Win32_Process | ? Name -match \'webview|Relay\' | % CommandLine"').toString().slice(0,3000)); execSync('powershell -File tmpcheck/shot.ps1'); throw Error('no page') } ws.onmessage=m=>{const d=JSON.parse(m.data);wait[d.id]?.(d.result)}
  const send=(method,params={})=>new Promise(a=>{wait[++id]=a;ws.send(JSON.stringify({id,method,params}))})
  const js=async e=>(await send('Runtime.evaluate',{expression:e,awaitPromise:true,returnByValue:true})).result.value
  return {js,button:()=>js("document.getElementById('button').textContent"),
    shot:async n=>fs.writeFileSync('out/'+n+'.png',Buffer.from((await send('Page.captureScreenshot')).data,'base64')),
    close:async()=>{ws.close();p.kill();await sleep(2000)}} }
async function until(a,f,limit,name){ let last=''; for(let i=0;i<limit*2;i++){ const b=await a.button(); if(b!==last){say(name,'button:',b);last=b} if(f(b)) return; await sleep(500) } await a.shot('stuck'); throw Error(name+' stuck at '+last) }
const sha=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex')
const idle=b=>/install|update|play/i.test(b)&&!/%|updating|installing/i.test(b)
let a=await launch('w','http://127.0.0.1:8099/'); await until(a,b=>/install/i.test(b)&&idle(b),30,'old'); await a.js('launcherPress()'); await sleep(1000)
await until(a,b=>/play/i.test(b),60,'old'); await a.close(); serveOld=false
a=await launch('w','http://127.0.0.1:8099/'); await until(a,b=>/update/i.test(b)&&idle(b),30,'crawl'); let s=Date.now(); await a.js('launcherPress()')
await sleep(8000); await a.shot('crawling'); await until(a,b=>/play/i.test(b),150,'crawl'); say('UPDATE WITH A CRAWLING CONNECTION took',(Date.now()-s)/1000,'s, requests',bigConns); await a.shot('done'); await a.close()
if(sha('w/games/main/'+big.path)!==big.sha256) throw Error('wrong file'); if(bigConns!==2) throw Error('requests '+bigConns); say('file right')
a=await launch('d'); await until(a,b=>/install/i.test(b)&&idle(b),30,'direct'); s=Date.now(); await a.js('launcherPress()'); await sleep(1000); await until(a,b=>/play/i.test(b),200,'direct'); say('DIRECT INSTALL took',(Date.now()-s)/1000,'s'); await a.close()
if(sha('d/games/main/'+big.path)!==big.sha256) throw Error('wrong file'); say('ALL OK'); process.exit(0)
