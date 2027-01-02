// STM Digi Gold (/web/) — service worker (installable app + fast repeat visits).
// 2026-12-21 v3: on weak mobile data the old "always ask the network first" rule made every photo and
// picture wait for the network, even ones already seen. Now:
//   • app pages / code: network first, but give up after 4 s and use the saved copy
//   • pictures + fonts (ours and the shop's photos on Supabase): saved copy first, network only the first time
// 2026-12-22 v4: the cache name now carries the build id (filled in by the build workflow), so every new
// release starts with a fresh cache. Before this, the icon font kept the same file name between releases and the
// old saved copy hid every icon that was added later.
const BUILD = '12815d6e63-53230370879';
const C = 'stm-web-' + BUILD;
// v2 (2027-01-02): fresh photo store on every phone — a bad copy saved in v1 could hide a photo for good
const IMG = 'stm-img-v2';
const IMG_MAX = 400; // keep at most this many saved photos

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(
  caches.keys().then((k) => Promise.all(k.filter((x) => x !== C && x !== IMG).map((x) => caches.delete(x)))).then(() => self.clients.claim())
));

function trim(cache) {
  cache.keys().then((keys) => { if (keys.length > IMG_MAX) Promise.all(keys.slice(0, keys.length - IMG_MAX).map((k) => cache.delete(k))); });
}

function cacheFirst(r, name) {
  return caches.open(name).then((cache) => cache.match(r).then((hit) => hit || fetch(r).then((res) => {
    if (res.ok) { cache.put(r, res.clone()); if (name === IMG) trim(cache); }
    return res;
  })));
}

// a whole JPEG ends with the bytes FF D9; other picture types are trusted as they are
function jpegEnds(buf, res) {
  if (!/jpe?g/.test(res.headers.get('content-type') || '')) return true;
  const b = new Uint8Array(buf, Math.max(0, buf.byteLength - 64));
  for (let i = b.length - 2; i >= 0; i--) if (b[i] === 0xff && b[i + 1] === 0xd9) return true;
  return false;
}

// Shop photos (2027-01-02). The app now shows photos with the browser's own <img>, which asks without CORS;
// we fetch them WITH CORS (Supabase allows it) so the answer is a normal, readable response that can be
// saved and checked. An empty or non-image answer is never saved, and a bad saved copy is thrown away.
function photo(r) {
  const key = r.url;
  return caches.open(IMG).then((cache) => cache.match(key).then((hit) => {
    const ok = (x) => x && x.ok && /^image\//.test(x.headers.get('content-type') || '') && x.headers.get('content-length') !== '0';
    if (ok(hit)) return hit;
    if (hit) cache.delete(key);
    return fetch(key, { mode: 'cors', credentials: 'omit' }).then((res) => {
      if (!ok(res)) return res;
      // keep the photo only if it arrived whole: a half-downloaded photo (weak mobile data) shows as an
      // empty circle / grey box, and a saved half copy would stay broken on that phone for good
      return res.clone().arrayBuffer().then((buf) => {
        const want = Number(res.headers.get('content-length') || 0);
        const whole = buf.byteLength > 0 && (!want || buf.byteLength === want) && jpegEnds(buf, res);
        if (whole) { cache.put(key, new Response(buf, { status: 200, headers: res.headers })); trim(cache); }
        return new Response(buf, { status: 200, headers: res.headers });
      });
    }).catch(() => fetch(r)); // last try: exactly what the page asked for
  }));
}

function networkFirst(r) {
  const net = fetch(r).then((res) => {
    if (res.ok) { const copy = res.clone(); caches.open(C).then((c) => c.put(r, copy)); }
    return res;
  });
  const slow = new Promise((ok) => setTimeout(ok, 4000)).then(() => caches.match(r));
  // whichever comes first: the network, or (after 4 s) a saved copy; if neither, wait for the network
  return Promise.race([net.catch(() => undefined), slow]).then((x) => x || net.catch(() =>
    caches.match(r).then((m) => m || (r.mode === 'navigate' ? caches.match('./') : undefined))));
}

self.addEventListener('fetch', (e) => {
  const r = e.request;
  if (r.method !== 'GET' || r.headers.has('range')) return;
  const u = new URL(r.url);
  // the shop's photos (Supabase storage, public bucket) — they never change at the same address
  if (u.hostname.endsWith('.supabase.co') && u.pathname.includes('/storage/v1/object/public/')) {
    e.respondWith(photo(r));
    return;
  }
  if (u.origin !== location.origin) return;
  if (u.pathname.endsWith('/build.txt')) return; // the update check must always ask the server
  if (/\.(png|jpe?g|webp|gif|ttf|otf|woff2?)$/.test(u.pathname)) {
    e.respondWith(cacheFirst(r, C));
    return;
  }
  e.respondWith(networkFirst(r));
});

// ---- Push notifications (same server + messages as the main website) ----
self.addEventListener('push', (e) => {
  let d = {};
  try { d = e.data ? e.data.json() : {}; } catch (_) { d = { title: e.data ? e.data.text() : '' }; }
  const opt = { body: d.body || '', icon: 'icons/Icon-192.png', data: { url: './' }, tag: d.tag || undefined };
  if (d.image) opt.image = d.image;
  e.waitUntil(self.registration.showNotification(d.title || 'சுப்புலட்சுமி தங்க மாளிகை', opt));
});
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const target = new URL('./', self.registration.scope).href;
  e.waitUntil((async () => {
    const all = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const c of all) { if (c.url.startsWith(self.registration.scope)) { await c.focus(); return; } }
    await self.clients.openWindow(target);
  })());
});
