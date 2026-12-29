// Run with node --test tools/design_app/test_sync_and_input.cjs
const assert = require('node:assert/strict');
const {test} = require('node:test');
const {createHash, webcrypto} = require('node:crypto');
const fs = require('node:fs');
const vm = require('node:vm');
const read = path => fs.readFileSync(__dirname + '/' + path, 'utf8').replaceAll('\r\n', '\n');

function worker(stores = new Map()) {
  const scope = 'https://example.invalid/tools/';
  const listeners = {}, downloads = [];
  let files, failure, drops = 0;
  const caches = {
    async open(name) {
      if (!stores.has(name)) {
        const rows = new Map();
        stores.set(name, {
          async match(key) { return rows.get(String(key.url || key))?.clone(); },
          async put(key, response) {
            if (failure === new URL(key).pathname) throw Error('quota');
            rows.set(String(key), response.clone());
          },
          async keys() { return [...rows.keys()].map(url => ({url})); },
          async delete(key) { return rows.delete(key.url || key); }
        });
      }
      return stores.get(name);
    },
    async delete(name) { return stores.delete(name); }
  };
  const ctx = {
    self: {registration: {scope}, addEventListener(type, fn) { listeners[type] = fn; }},
    caches, URL, Response, TextEncoder, crypto: webcrypto,
    async fetch(url) {
      const path = String(url.url || url).slice(scope.length);
      downloads.push(path);
      assert.ok(path in files, path);
      if (drops && path !== 'manifest.json') { drops--; throw TypeError('network'); }
      return new Response(files[path]);
    }
  };
  vm.runInNewContext(read('web/sw.js'), ctx);
  return {
    caches, downloads, scope, sync: ctx.sync, status: ctx.status,
    publish(commit, pages, fail) {
      failure = fail && '/tools/' + fail;
      const entries = {};
      for (const [name, body] of Object.entries(pages)) {
        entries[name] = {size: Buffer.byteLength(body), sha256: createHash('sha256').update(body).digest('hex')};
      }
      files = {...pages, 'manifest.json': JSON.stringify({commit, files: entries})};
      downloads.length = 0;
    },
    replace(path, body) { files[path] = body; },
    drop(count) { drops = count; },
    async page(path) {
      let response;
      listeners.fetch({request: {method: 'GET', url: scope + path}, respondWith(p) { response = p; }});
      return (await response).text();
    }
  };
}

for (const fail of ['b/index.html', 'manifest.json']) {
  test('sync remains atomic on quota failure writing ' + fail, async () => {
    const w = worker();
    const v1 = {'a/index.html': 'a1', 'b/index.html': 'b1', 'same': 'unchanged'};
    const v2 = {...v1, 'a/index.html': 'a2', 'b/index.html': 'b2'};
    w.publish('one', v1);
    await w.sync();
    w.publish('two', v2, fail);
    await assert.rejects(w.sync(), /quota/);
    assert.equal((await w.status()).commit, 'one');
    assert.equal(await w.page('a/'), 'a1');
    assert.equal(await w.page('b/'), 'b1');
    w.publish('one', v1);
    await w.sync();
    assert.equal(await w.page('a/'), 'a1');
    w.publish('two', v2);
    await w.sync();
    assert.equal(await w.page('a/'), 'a2');
    assert.equal(await w.page('b/'), 'b2');
    assert.ok(!w.downloads.includes('same'));
  });
}

test('reject a partial publish and retry without changing the active copy', async () => {
  const w = worker();
  w.publish('one', {'a/index.html': 'a1', 'b/index.html': 'b1'});
  await w.sync();
  w.publish('two', {'a/index.html': 'a2', 'b/index.html': 'b2'});
  w.replace('b/index.html', 'b1');
  await assert.rejects(w.sync(), /still publishing/);
  assert.equal(await w.page('a/'), 'a1');
  assert.equal(await w.page('b/'), 'b1');
  w.replace('b/index.html', 'b2');
  assert.equal((await w.sync()).changed, true);
  assert.equal(await w.page('a/'), 'a2');
  assert.equal(await w.page('b/'), 'b2');
  assert.equal((await w.sync()).changed, false);
});

test('repair a mixed legacy cache even on rollback to the same manifest', async () => {
  const w = worker();
  w.publish('one', {'a/index.html': 'a1'});
  const old = await w.caches.open('relay-design-pages');
  const hash = createHash('sha256').update('a1').digest('hex');
  await old.put(w.scope+'manifest.json', Response.json({commit:'one', files:{'a/index.html':{sha256:hash,size:2}}}));
  await old.put(w.scope+'a/index.html', new Response('a2'));
  await w.sync();
  assert.equal(await w.page('a/'), 'a1');
});

for (const path of ['web/index.html', 'app/shell.html']) {
  test(path + ' waits for load even when the next tab is slow', () => {
    const html = read(path);
    const start = html.indexOf('function reveal(frame)');
    const code = html.slice(start, html.indexOf('\n}\n', html.indexOf('function openTab(button)')) + 2);
    const frames = new Map(), timers = [];
    const tabs = ['a','b','c'].map(path => ({dataset:{path}, setAttribute(){}, removeAttribute(){}}));
    const ctx = {frames, visible:null, stale:new Set(), narrow:{matches:false},
      nav:{children:tabs}, allTabs:tabs, pane:{append(){}},
      setTimeout(fn){ timers.push(fn); }, clearTimeout(){},
      document:{createElement(){
        const f = new EventTarget();
        f.classList = {contains:k=>f.className===k, remove:()=>{ f.className=''; }};
        return f;
      }}
    };
    vm.runInNewContext(code, ctx);
    const load = tab => frames.get(tab).dispatchEvent(new Event('load'));
    const [a,b,c] = tabs;
    ctx.openTab(a); load(a);
    ctx.openTab(b);
    timers.forEach(fn => fn());
    assert.equal(frames.get(a).hidden, false);
    ctx.openTab(c); load(b);
    assert.equal(frames.get(a).hidden, false);
    load(c);
    assert.equal(frames.get(c).hidden, false);
    assert.equal(frames.get(a).hidden, true);
  });
}

test('only the captured finger can move or end a board drag', () => {
  const html = read('pages/board/index.html');
  const listeners = {}, list = [{id:'a',scrap:false},{id:'b',scrap:false}];
  let saves = 0;
  const ctx = {list, hist:[], snap(){}, save(){ saves++; }, render(){}, drainInbox(){}, selectPlan(){}, savePlan(){},
    CSS:{escape:String}, clamp:(x,min,max)=>Math.max(min,Math.min(x,max)), SPAN:100, fmt:String, band:String,
    getComputedStyle:()=>({getPropertyValue:()=> '104'}),
    B:{addEventListener(k,f){listeners[k]=f;}, getBoundingClientRect:()=>({top:0,left:0,height:600,width:800}),
      querySelector:()=>({style:{},focus(){}})}
  };
  vm.runInNewContext(html.slice(html.indexOf('let drag=null;'), html.indexOf('// iPad Safari:')), ctx);
  function send(type,pointerId,y,id='a') {
    const tag = {dataset:{id},classList:{add(){},remove(){},toggle(){}},style:{},setPointerCapture(){}};
    listeners[type]({type,pointerId,clientX:20,clientY:y,target:{closest:()=>tag},preventDefault(){}});
  }
  send('pointerdown',1,20);
  send('pointermove',2,590);
  assert.equal(list[0].scrap,false);
  send('pointerdown',2,50,'b');
  send('pointermove',2,590);
  send('pointerup',2,590);
  send('pointercancel',2,590);
  assert.equal(saves,0);
  assert.equal(list[1].scrap,false);
  send('pointermove',1,590);
  send('pointerup',1,590);
  assert.equal(list[0].scrap,true);
  assert.equal(saves,1);
});

test('a dropped download is tried again, but not forever', async () => {
  const w = worker();
  w.publish('one', {'a/index.html': 'a1', 'b/index.html': 'b1'});
  w.drop(3);
  await assert.rejects(w.sync(), /network/);
  w.drop(2);
  assert.equal((await w.sync()).changed, true);
  assert.equal(await w.page('b/'), 'b1');
});

test('Send To Claude accepts what both request forms write', () => {
  const pattern = read('app/relay_windows.go').match(/var timing = regexp\.MustCompile\(`\(\?m\)(.*?)`\)/)[1];
  for (const form of ['new-item', 'new-voyager']) {
    const html = read(`pages/${form}/index.html`), start = html.indexOf('const text=[');
    const code = html.slice(start, html.indexOf('.join("\\n");', start) + 12);
    const text = vm.runInNewContext(code + ';text', {
      F: [['cat', 'Category'], ['timing', 'Release Timing']], $: id => ({value: id === 'timing' ? 'Two Weeks' : 'Theme'}),
      p: 'Tank', s: 'Mage', t: 'a', t2: 'b', tc: [], tc2: [], q: 'One quirk', rt: 'Two Weeks', big: String, as: () => ''});
    assert.match(text, new RegExp(pattern, 'm'), form);
  }
});

test('the New Voyager form and the Release Board know the same classes', () => {
  const form = read('pages/new-voyager/index.html'), board = read('pages/board/index.html');
  const cut = (html, from, to) => html.slice(html.indexOf(from), html.indexOf(to, html.indexOf(from)) + to.length);
  const {CLASSES, FACE, CT} = vm.runInNewContext(cut(form, 'const CLASSES=[', '};') + cut(form, 'const CT={', ']]};') + ';({CLASSES, FACE, CT})');
  const colors = vm.runInNewContext(cut(board, 'const CLS={', '};') + ';CLS');
  assert.equal(Object.keys(colors).sort().join(), CLASSES.map(c => c[0]).sort().join());
  const game = CLASSES.filter(c => !c[3]).map(c => c[0]);
  assert.equal(game.length, 8);
  for (const [name, , , countsAs] of CLASSES) {
    assert.ok(!countsAs || game.includes(countsAs), name);
    assert.ok(FACE[name], name);
    assert.equal(new Set(CT[name].map(t => t[0])).size, 6, name);
  }
});

test('a poster drag the browser takes over for scrolling changes nothing', () => {
  const html = read('pages/board/index.html'), start = html.indexOf('let slide=null;');
  const listeners = {}, list = [{id: 'a', x: 50, prop: true}];
  let saves = 0;
  const ctx = {list, PX: {total: 100}, SPAN: 100, P: {addEventListener(k, f) { listeners[k] = f; }}, snap() {}, render() {},
    save() { saves++; }, drainInbox() {}, clamp: (x, a, b) => Math.max(a, Math.min(x, b)), day: String, early: () => false, lines() {}};
  vm.runInNewContext(html.slice(start, html.indexOf('P.addEventListener("keydown"', start)), ctx);
  const poster = {dataset: {id: 'a'}, style: {}, classList: {add() {}, toggle() {}}, setPointerCapture() {}, querySelector: () => ({})};
  const send = (type, clientX) => listeners[type]({type, clientX, pointerId: 1, target: {closest: () => poster}});
  send('pointerdown', 0); send('pointermove', 20); assert.equal(list[0].x, 70);
  send('pointercancel', 20);
  assert.deepEqual([list[0].x, list[0].prop, saves], [50, true, 0]);
  send('pointerdown', 0); send('pointermove', 20); send('pointerup', 20);
  assert.deepEqual([list[0].x, saves], [70, 1]);
});

for (const action of ['drag', 'add']) {
  test(action + ' saves an open plan on its original Voyager', () => {
    const html = read('pages/board/index.html');
    const list = [{id:'a'}, {id:'b'}];
    const ctx = {list, selected:'a', dirty:true, currentPlan:()=>({lore:'A only'}),
      snap(){}, save(){}, render(){}, drainInbox(){}, view:'board', SPAN:100, hist:[],
      drag:{pointerId:1, moved:true, o:list[1]}, B:{querySelector:()=>null}, CSS:{escape:String},
      $:()=>({value:'C', setAttribute(){}, addEventListener(k,fn){ctx.submit=fn;}})};
    vm.runInNewContext(html.slice(html.indexOf('function savePlan()'), html.indexOf('function selectPlan(')), ctx);
    const prefix = action === 'drag' ? 'function end(e)' : '$("addf").addEventListener("submit"';
    vm.runInNewContext(html.split('\n').find(line=>line.startsWith(prefix)), ctx);
    if (action === 'drag') ctx.end({pointerId:1,type:'pointerup'});
    else ctx.submit({preventDefault(){}});
    ctx.savePlan();
    assert.equal(list[0].plan?.lore, 'A only');
    assert.equal(list.at(-1).plan, undefined);
  });
}

test('another worker can republish different files at the same commit', async () => {
  const stores = new Map(), a = worker(stores), b = worker(stores);
  a.publish('one', {'a/index.html': 'first'});
  await a.sync();
  assert.equal(await a.page('a/'), 'first');
  b.publish('one', {'a/index.html': 'first', 'b/index.html': 'second'});
  await b.sync();
  assert.equal(await a.page('b/'), 'second');
});

test('hard reload can sync through an active registration without a controller', async () => {
  const html = read('web/index.html');
  const active = {postMessage(message, [port]) {
    assert.equal(message, 'sync');
    port.onmessage({data: {ok: true, result: 'synced'}});
  }};
  const ctx = {
    navigator: {serviceWorker: {controller: null, register: async () => ({active})}},
    MessageChannel: class { constructor() { this.port1 = this.port2 = {}; } }
  };
  vm.runInNewContext(html.slice(html.indexOf('let installing'), html.indexOf('async function syncPages')), ctx);
  assert.equal(await ctx.ask('sync'), 'synced');
});
