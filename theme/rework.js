/* What the Voyager and Item Rework Sheets share. Each page loads this first, then adds
   its own rowsFor, secIcon, jumpName, mk, open, render, drawRoster and sugShow. */
const $=id=>document.getElementById(id);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const store={get(k){try{return JSON.parse(localStorage.getItem(k))}catch(e){return null}},set(k,v){try{localStorage.setItem(k,JSON.stringify(v));return true}catch(e){return false}},del(k){try{localStorage.removeItem(k)}catch(e){}}};

/* ---------- .tres parser ---------- */
function balanced(v){let d=0,s=false;for(let i=0;i<v.length;i++){const c=v[i];if(s){if(c==='\\')i++;else if(c==='"')s=false}else if(c==='"')s=true;else if('([{'.includes(c))d++;else if(')]}'.includes(c))d--}return !s&&d<=0}
function val(v){v=v.trim();let m;
 if(v[0]==='"'){try{return JSON.parse(v.replace(/\n/g,'\\n').replace(/\t/g,'\\t'))}catch(e){return v.slice(1,-1)}}
 if(/^-?\d+(\.\d+)?(e[-+]?\d+)?$/i.test(v))return Number(v);
 if(v==='true'||v==='false')return v==='true';
 if(m=v.match(/^SubResource\("([^"]+)"\)$/))return{sub:m[1]};
 if(m=v.match(/^ExtResource\("([^"]+)"\)$/))return{ext:m[1]};
 if(m=v.match(/^Color\(([^)]*)\)$/))return{color:m[1].split(',').map(Number)};
 if(m=v.match(/^Packed\w+Array\(([\s\S]*)\)$/)){try{return JSON.parse('['+m[1]+']')}catch(e){return v}}
 if(/^[\[{]/.test(v)){try{return JSON.parse(v.replace(/SubResource\("([^"]+)"\)/g,'{"sub":"$1"}').replace(/ExtResource\("([^"]+)"\)/g,'{"ext":"$1"}'))}catch(e){return v}}
 return v}
function parseTres(txt){const L=txt.split(/\r?\n/),ext={},subs={};let cur=null,res=null,cls='';
 for(let i=0;i<L.length;){const line=L[i++];let m;
  if(line[0]==='['){cur=null;
   if(m=line.match(/^\[gd_resource[^\]]*script_class="(\w+)"/))cls=m[1];
   else if(/^\[ext_resource/.test(line)){const p=line.match(/path="([^"]+)"/),id=line.match(/ id="([^"]+)"/);if(p&&id)ext[id[1]]=p[1]}
   else if(m=line.match(/^\[sub_resource[^\]]*id="([^"]+)"/))cur=subs[m[1]]={};
   else if(/^\[resource\]/.test(line))cur=res={};
   continue}
  if(!cur||!(m=line.match(/^([\w\/]+) = ([\s\S]*)$/)))continue;
  let v=m[2];while(!balanced(v)&&i<L.length)v+='\n'+L[i++];
  cur[m[1]]=val(v)}
 return{cls,ext,subs,res}}

/* ---------- state ---------- */
let SRC='',cur=null,ICONS={},marks={};

/* ---------- sheet ---------- */
function face(src,alt=''){return src?`<img class="pic" src="${esc(src)}" alt="${alt}" loading="lazy">`:'<span class="pic"></span>'}
/* One line of the sheet. The note box only shows while the line is set to Change. */
function row(it){const on=marks[it.id]?.c==='Change',long=!it.head&&(/^T\d/.test(it.id)||String(it.val).length>60),code=it.k&&(it.head||long);
 return`<div class="f${it.head?' head':''}${long?' long':''}${on?' chg':''}" data-id="${esc(it.id)}"><div class="l"${it.k&&!code?` title="${esc(it.k)}"`:''}><div class="n${/[{]/.test(it.label)?' raw':''}">${esc(it.label)}</div>${it.val===''?'':`<div class="${it.head?'d':'v'}">${esc(it.val)}</div>`}${code?`<code>${esc(it.k)}</code>`:''}</div><div class="call" role="group" aria-label="${esc(it.label)}: keep or change"><button type="button" data-call="Keep" aria-pressed="${!on}">Keep</button><button type="button" data-call="Change" aria-pressed="${on}">Change</button></div><div class="why"${on?'':' hidden'}><textarea rows="1" aria-label="${esc(it.label)}: notes" placeholder="What to change, or ask for suggestions">${esc(marks[it.id]?.n)}</textarea><button type="button" class="sm" data-ask>Ask For Suggestions</button></div></div>`}
function drawJump(){$('jump').innerHTML=cur.secs.map((s,i)=>{const n=s.items.filter(x=>marks[x.id]?.c==='Change').length;return`<button type="button" data-sec="${i}" title="${esc(s.title)}">${secIcon(s)}${esc(jumpName(s))}<b>${n||''}</b></button>`}).join('')}
function lev(a,b){const d=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){let p=d[0];d[0]=i;for(let j=1;j<=b.length;j++){const t=d[j];d[j]=Math.min(d[j]+1,d[j-1]+1,p+(a[i-1]===b[j-1]?0:1));p=t}}return d[b.length]}
function grow(t){t.style.height='auto';t.style.height=Math.max(40,t.scrollHeight+3)+'px'}
function save(){if(!cur)return;const clean={};for(const[k,v]of Object.entries(marks))if(v.c==='Change'||(v.n||'').trim())clean[k]=v;marks=clean;store.set(mk(cur.name),clean);render();drawJump()}

/* ---------- events ---------- */
let sugIdx=-1,sugItems=[];
function sugHide(){$('sugg').hidden=true;$('who').setAttribute('aria-expanded','false');sugIdx=-1}
function sugMark(){[...$('sugg').children].forEach((li,i)=>{li.classList.toggle('on',i===sugIdx);li.setAttribute('aria-selected',i===sugIdx)});const li=$('sugg').children[sugIdx];if(li)li.scrollIntoView({block:'nearest'})}
$('sugg').addEventListener('mousedown',e=>{const li=e.target.closest('li');if(!li)return;e.preventDefault();const v=sugItems[+li.dataset.i];sugHide();if(v)open(v.name)});
$('who').addEventListener('keydown',e=>{const vis=!$('sugg').hidden;
 if(e.key==='ArrowDown'){e.preventDefault();if(!vis)sugShow();else{sugIdx=Math.min(sugItems.length-1,sugIdx+1);sugMark()}return}
 if(e.key==='ArrowUp'){if(vis){e.preventDefault();sugIdx=Math.max(0,sugIdx-1);sugMark()}return}
 if(e.key==='Escape'){sugHide();return}
 if(e.key==='Enter'){e.preventDefault();const v=vis&&sugIdx>=0?sugItems[sugIdx]:null;sugHide();open(v?v.name:$('who').value)}});
$('sheet').addEventListener('click',e=>{const g=e.target.closest('[data-go]');if(g){open(g.dataset.go);return}
 const j=e.target.closest('[data-sec]');if(j){$('s'+j.dataset.sec).scrollIntoView({block:'start',behavior:'smooth'});return}
 const f=e.target.closest('.f'),c=e.target.closest('[data-call]');if(!f)return;const ta=f.querySelector('textarea');
 if(c){(marks[f.dataset.id]??={}).c=c.dataset.call;const on=c.dataset.call==='Change';f.classList.toggle('chg',on);f.querySelector('.why').hidden=!on;for(const b of f.querySelectorAll('[data-call]'))b.setAttribute('aria-pressed',b===c);if(on){grow(ta);ta.focus()}save();return}
 if(e.target.closest('[data-ask]')){if(!/suggest/i.test(ta.value))ta.value=(ta.value.trim()?ta.value.trim()+' ':'')+'Suggestions please.';ta.dispatchEvent(new Event('input',{bubbles:true}));ta.focus()}});
$('sheet').addEventListener('error',e=>{if(e.target.tagName==='IMG')e.target.style.visibility='hidden'},true);
$('sugg').addEventListener('error',e=>{if(e.target.tagName==='IMG')e.target.style.visibility='hidden'},true);
$('sheet').addEventListener('input',e=>{if(e.target.tagName!=='TEXTAREA')return;const id=e.target.closest('.f').dataset.id;(marks[id]??={c:'Change'}).n=e.target.value;grow(e.target);save()});
$('copy').onclick=async()=>{try{await navigator.clipboard.writeText($('out').textContent);$('status').textContent='Copied. Paste it into the project chat.'}catch(e){selectOut();$('status').textContent='Your browser blocked copying. The text is selected: press Ctrl+C.'}};
function selectOut(){const r=document.createRange();r.selectNodeContents($('out'));const s=getSelection();s.removeAllRanges();s.addRange(r)}
$('selall').onclick=selectOut;
let armed=false;$('reset').onclick=()=>{if(!cur)return;if(!armed){armed=true;$('reset').textContent='Press Again To Clear';setTimeout(()=>{armed=false;$('reset').textContent='Clear Marks'},3000);return}armed=false;$('reset').textContent='Clear Marks';store.del(mk(cur.name));open(cur.name);$('status').textContent='Marks cleared.'};
