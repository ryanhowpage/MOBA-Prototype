// Relay Design Tools (web / iPad): offline copy of the generated pages.
// Every file listed in manifest.json is cached. Sync downloads only files whose
// sha256 changed, verifies each one, then swaps them in all at once, so a failed
// or half-published update never replaces the working copy.
const CACHE = 'relay-design-pages';
const scope = new URL(self.registration.scope);

function key(url) {
  const u = new URL(url, scope);
  let path = u.pathname.startsWith(scope.pathname) ? u.pathname.slice(scope.pathname.length) : null;
  if (path === null || u.origin !== scope.origin) return null;
  if (path === '' || path.endsWith('/')) path += 'index.html';
  return new URL(path, scope).href;
}

async function sha256(buffer) {
  const digest = await crypto.subtle.digest('SHA-256', buffer);
  return Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, '0')).join('');
}

async function cachedManifest(cache) {
  const response = await cache.match(new URL('manifest.json', scope).href);
  try { return response ? await response.json() : null; } catch { return null; }
}

let running = null;
// One sync at a time: install and Sync presses share the same run.
function sync() {
  if (!running) running = syncOnce().finally(() => { running = null; });
  return running;
}

async function syncOnce() {
  const cache = await caches.open(CACHE);
  const response = await fetch(new URL('manifest.json', scope), {cache: 'no-store'});
  if (!response.ok) throw new Error('Manifest HTTP ' + response.status);
  const text = await response.text();
  const next = JSON.parse(text);
  const old = (await cachedManifest(cache)) || {files: {}};
  const fresh = [];
  for (const [path, info] of Object.entries(next.files)) {
    const url = new URL(path, scope).href;
    if (old.files[path]?.sha256 === info.sha256 && await cache.match(url)) continue;
    const file = await fetch(url, {cache: 'no-store'});
    if (!file.ok) throw new Error(path + ': HTTP ' + file.status);
    const body = await file.arrayBuffer();
    if (body.byteLength !== info.size || await sha256(body) !== info.sha256) {
      throw new Error('DEV update is still publishing (' + path + '). Try Sync again in a few minutes.');
    }
    fresh.push([url, new Response(body, {headers: {'Content-Type': file.headers.get('Content-Type') || ''}})]);
  }
  for (const [url, body] of fresh) await cache.put(url, body);
  await cache.put(new URL('manifest.json', scope).href,
    new Response(text, {headers: {'Content-Type': 'application/json'}}));
  const keep = new Set(Object.keys(next.files).map(p => new URL(p, scope).href));
  keep.add(new URL('manifest.json', scope).href);
  for (const request of await cache.keys()) if (!keep.has(request.url)) await cache.delete(request);
  return {commit: next.commit, built_at: next.built_at, changed: fresh.length > 0};
}

async function status() {
  const manifest = await cachedManifest(await caches.open(CACHE));
  return manifest ? {commit: manifest.commit, built_at: manifest.built_at} : null;
}

self.addEventListener('install', event => {
  event.waitUntil(sync().then(() => self.skipWaiting()));
});
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

self.addEventListener('message', event => {
  const port = event.ports[0];
  if (!port) return;
  const job = event.data === 'sync' ? sync() : status();
  job.then(result => port.postMessage({ok: true, result}),
           error => port.postMessage({ok: false, error: String(error.message || error)}));
});

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = key(event.request.url);
  if (!url || url.endsWith('/manifest.json') || url.endsWith('/sw.js')) return;
  event.respondWith((async () => {
    const hit = await (await caches.open(CACHE)).match(url);
    return hit || fetch(event.request);
  })());
});
