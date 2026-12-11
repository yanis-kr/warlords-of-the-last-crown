// Retirement shim for the previously deployed Godot PWA worker. Do not register it.
self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil((async () => {
  const keys = await caches.keys();
  await Promise.all(keys.filter(key => key.startsWith('Turn-Based Strat-sw-cache-')).map(key => caches.delete(key)));
  await self.registration.unregister();
})()));
