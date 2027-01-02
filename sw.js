// Relay Design Tools (web / iPad): offline copy of the generated pages.
// Every file listed in manifest.json is cached. Sync downloads only files whose
// sha256 changed, verifies each one, then swaps them in all at once, so a failed
// or half-published update never replaces the working copy.
const LEGACY = 'relay-design-pages';
const CACHE = 'relay-design-pages-v2';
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
  if (!running) {
    // An installing worker and the active one can share this cache. Keep
    // one worker's cleanup from removing the other's staged pages.
    const locks = self.navigator?.locks;
    const job = locks ? locks.request(CACHE, syncOnce) : syncOnce();
    running = job.finally(() => { running = null; });
  }
  return running;
}

// A page's cache key is immutable. Replacing the one manifest entry commits
// all staged pages together, even if the worker stops between writes.
function pageKey(path, info) {
  const url = new URL(path, scope);
  url.searchParams.set('sha256', info.sha256);
  return url.href;
}

// One dropped download must not undo a whole sync, so try each file up to three times.
async function download(url) {
  for (let left = 2; ; left--) {
    try {
      const file = await fetch(url, {cache: 'no-store'});
      if (!left || file.status < 500) return file;
    } catch (error) {
      if (!left) throw error;
    }
  }
}

async function verified(file, info) {
  if (!file?.ok) return null;
  const body = await file.arrayBuffer();
  if (body.byteLength !== info.size || await sha256(body) !== info.sha256) return null;
  return new Response(body, {headers: {'Content-Type': file.headers.get('Content-Type') || ''}});
}

async function prune(cache, files) {
  const keep = new Set([new URL('manifest.json', scope).href]);
  for (const [path, info] of Object.entries(files)) keep.add(pageKey(path, info));
  for (const request of await cache.keys()) if (!keep.has(request.url)) await cache.delete(request);
}

async function syncOnce() {
  const cache = await caches.open(CACHE);
  const response = await fetch(new URL('manifest.json', scope), {cache: 'no-store'});
  if (!response.ok) throw new Error('Manifest HTTP ' + response.status);
  const text = await response.text();
  const next = JSON.parse(text);
  const old = await cachedManifest(cache);
  // The previous worker may have partially overwritten its unversioned
  // cache. Verify the bytes themselves before reusing any of those files.
  const legacy = old ? null : await caches.open(LEGACY);
  let changed = !old || Object.keys(old.files).some(path => !next.files[path]);
  let active = old;
  try {
    for (const [path, info] of Object.entries(next.files)) {
      const target = pageKey(path, info);
      if (old?.files[path]?.sha256 !== info.sha256) changed = true;
      if (await cache.match(target)) continue;
      const url = new URL(path, scope).href;
      let page = legacy && await verified(await legacy.match(url), info);
      if (!page) {
        const file = await download(url);
        if (!file.ok) throw new Error(path + ': HTTP ' + file.status);
        page = await verified(file, info);
        if (!page) throw new Error('DEV update is still publishing (' + path + '). Try Sync again in a few minutes.');
      }
      await cache.put(target, page);
      changed = true;
    }
    await cache.put(new URL('manifest.json', scope).href,
      new Response(text, {headers: {'Content-Type': 'application/json', 'X-Manifest-Id': await sha256(new TextEncoder().encode(text))}}));
    active = next;
  } finally {
    // Reclaim failed staging writes or retired pages. Cleanup failure must
    // not turn a committed sync into a reported failure.
    await prune(cache, active?.files || {}).catch(() => {});
  }
  return {commit: next.commit, built_at: next.built_at, changed};
}

// Always read the committed header: another worker can sync the same cache.
// Older manifests without a content ID must be read on every lookup.
let index;
async function cachedPage(url) {
  const cache = await caches.open(CACHE);
  for (let attempt = 0; attempt < 2; attempt++) {
    const response = await cache.match(new URL('manifest.json', scope).href);
    if (!response) return null;
    const id = response.headers.get('X-Manifest-Id');
    if (!id || index?.id !== id) {
      let manifest;
      try { manifest = await response.json(); } catch { return null; }
      const pages = new Map();
      for (const [path, info] of Object.entries(manifest?.files || {})) {
        pages.set(new URL(path, scope).href, pageKey(path, info));
      }
      index = {id, pages};
    }
    const target = index.pages.get(url);
    if (!target) return null;
    const hit = await cache.match(target);
    if (hit) return hit;
    // A sync may retire a page between reading its key and matching it.
  }
  return null;
}

async function status() {
  const manifest = await cachedManifest(await caches.open(CACHE));
  return manifest ? {commit: manifest.commit, built_at: manifest.built_at} : null;
}

self.addEventListener('install', event => {
  event.waitUntil(sync().then(() => self.skipWaiting()));
});
self.addEventListener('activate', event => event.waitUntil(Promise.all([self.clients.claim(), caches.delete(LEGACY)])));

self.addEventListener('message', event => {
  const port = event.ports[0];
  if (!port) return;
  const job = event.data === 'sync' ? sync() : status();
  event.waitUntil(job.then(
    result => port.postMessage({ok: true, result}),
    error => port.postMessage({ok: false, error: String(error.message || error)})
  ));
});

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET') return;
  const url = key(event.request.url);
  if (!url || url.endsWith('/manifest.json') || url.endsWith('/sw.js')) return;
  event.respondWith((async () => {
    const hit = await cachedPage(url);
    return hit || fetch(event.request);
  })());
});
