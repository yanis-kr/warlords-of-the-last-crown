(() => {
  const commit = document.querySelector('meta[name="game-build"]').content;
  const root = new URL('../../', location.href);
  const notice = document.createElement('div');
  notice.setAttribute('role', 'status');
  notice.style.cssText = 'display:none;position:fixed;z-index:10000;top:8px;left:50%;transform:translateX(-50%);background:#222;color:white;padding:12px;border:1px solid white;font:16px sans-serif;text-align:center';
  notice.textContent = 'A new build is available. Save your game before reloading. ';
  const button = document.createElement('button');
  button.textContent = 'Reload';
  button.addEventListener('click', () => {
    if (document.documentElement.dataset.campaignSave !== 'pending') {
      window.top.location.href = root.href + '?update=' + Date.now();
    }
  });
  notice.appendChild(button);
  document.body.appendChild(notice);
  async function check() {
    try {
      const response = await fetch(new URL('version.json?check=' + Date.now(), root), {cache: 'no-store'});
      if (!response.ok) return;
      const latest = (await response.json()).commit;
      if (/^[a-f0-9]{40}$/.test(latest) && latest !== commit) notice.style.display = 'block';
    } catch (_) { /* Keep playing when offline or during a deployment. */ }
  }
  document.addEventListener('visibilitychange', () => { if (!document.hidden) check(); });
  window.addEventListener('focus', check);
  setInterval(check, 60000);
  check();
})();
