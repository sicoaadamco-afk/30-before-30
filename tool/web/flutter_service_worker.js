// Replaces Flutter's offline service worker. Earlier versions cached the app
// offline; a stale or broken cache could stop it from opening. This version
// removes itself and its caches (never IndexedDB or localStorage, where the
// journal lives), then reloads open pages onto the live site.
self.addEventListener('install', function () { self.skipWaiting(); });
self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    try {
      var keys = await caches.keys();
      await Promise.all(keys.map(function (k) { return caches.delete(k); }));
    } catch (e) {}
    await self.registration.unregister();
    var pages = await self.clients.matchAll({ type: 'window' });
    pages.forEach(function (p) { try { p.navigate(p.url); } catch (e) {} });
  })());
});
