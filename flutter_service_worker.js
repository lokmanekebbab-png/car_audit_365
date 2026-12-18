// L'application web était servie à la racine avant le 2026-12-17 : ce fichier
// remplace son ancien service worker, se désinstalle et recharge les pages
// ouvertes pour afficher le site vitrine.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) await caches.delete(k);
    await self.registration.unregister();
    for (const c of await self.clients.matchAll({ type: 'window' })) c.navigate(c.url);
  })());
});
