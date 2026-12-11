// Only the historical Godot registration and its named caches belong to this game.
(async () => {
  const base = new URL('.', location.href);
  try {
    if ('serviceWorker' in navigator) {
      const registrations = await navigator.serviceWorker.getRegistrations();
      for (const registration of registrations) {
        const worker = registration.active || registration.waiting || registration.installing;
        if (registration.scope === base.href && worker && worker.scriptURL === new URL('index.service.worker.js', base).href) {
          await registration.unregister();
        }
      }
    }
    if ('caches' in window) {
      const keys = await caches.keys();
      await Promise.all(keys.filter(key => key.startsWith('Turn-Based Strat-sw-cache-')).map(key => caches.delete(key)));
    }
    const response = await fetch(new URL('version.json?check=' + Date.now(), base), {cache: 'no-store'});
    if (!response.ok) throw new Error('Version manifest unavailable');
    const {commit} = await response.json();
    if (!/^[a-f0-9]{40}$/.test(commit)) throw new Error('Invalid build version');
    const frame = document.createElement('iframe');
    frame.src = new URL('builds/' + commit + '/index.html', base).href;
    frame.title = 'Game';
    frame.allow = 'fullscreen; gamepad';
    frame.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;border:0';
    document.body.appendChild(frame);
    document.getElementById('status').remove();
  } catch (error) {
    console.error(error);
    document.getElementById('status').textContent = 'Unable to load the latest build. Check your connection and reload.';
  }
})();
