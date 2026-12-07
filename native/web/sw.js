// STM Digi Gold (/web/) — small service worker so the page can be installed as an app.
// Network first; the last copy of the app shell is used only when the phone is offline.
const C = 'stm-web-v2';
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(
  caches.keys().then((k) => Promise.all(k.filter((x) => x !== C).map((x) => caches.delete(x)))).then(() => self.clients.claim())
));
self.addEventListener('fetch', (e) => {
  const r = e.request;
  if (r.method !== 'GET' || new URL(r.url).origin !== location.origin) return;
  e.respondWith(
    fetch(r).then((res) => {
      if (res.ok && (r.mode === 'navigate' || /\.(js|wasm|json|png|ttf|otf)$/.test(new URL(r.url).pathname))) {
        const copy = res.clone();
        caches.open(C).then((c) => c.put(r, copy));
      }
      return res;
    }).catch(() => caches.match(r).then((m) => m || (r.mode === 'navigate' ? caches.match('./') : undefined)))
  );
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
