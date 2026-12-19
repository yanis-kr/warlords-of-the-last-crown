const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const remote = Boolean(process.env.WARLORDS_WEB_URL);
const commit = remote ? process.env.WARLORDS_EXPECTED_SHA
  : JSON.parse(fs.readFileSync('build/web/version.json')).commit;

test.beforeEach(async ({ request }) => {
  test.skip(remote, 'Service worker migration fixtures use the local simulated server.');
  await request.get('/reset');
});

test('retires legacy worker and caches while preserving saved storage', async ({ page, request }) => {
  await page.goto('/game/');
  await page.evaluate(async () => {
    localStorage.setItem('saved-game', 'keep');
    const db = await new Promise((resolve, reject) => { const r = indexedDB.open('save-test', 1); r.onupgradeneeded = () => r.result.createObjectStore('saves'); r.onsuccess = () => resolve(r.result); r.onerror = reject; });
    await new Promise((resolve, reject) => { const tx = db.transaction('saves', 'readwrite'); tx.objectStore('saves').put('keep', 'slot'); tx.oncomplete = resolve; tx.onerror = reject; });
    await caches.open('unrelated-cache');
    await navigator.serviceWorker.register('/game/index.service.worker.js', {scope:'/game/'});
    await navigator.serviceWorker.ready;
  });
  await request.get('/deploy');
  await page.evaluate(async () => { const r = await navigator.serviceWorker.getRegistration('/game/'); await r.update(); });
  await expect.poll(() => page.evaluate(async () => (await navigator.serviceWorker.getRegistrations()).length)).toBe(0);
  await page.goto('/game/');
  await expect(page.locator('iframe')).toHaveAttribute('src', new RegExp('/builds/' + commit + '/index.html'));
  expect(await page.evaluate(() => localStorage.getItem('saved-game'))).toBe('keep');
  expect(await page.evaluate(() => new Promise((resolve, reject) => { const r = indexedDB.open('save-test'); r.onsuccess = () => { const q = r.result.transaction('saves').objectStore('saves').get('slot'); q.onsuccess = () => resolve(q.result); q.onerror = reject; }; r.onerror = reject; }))).toBe('keep');
  expect(await page.evaluate(() => caches.keys())).toContain('unrelated-cache');
  expect(await page.evaluate(() => caches.keys())).not.toContain('Turn-Based Strat-sw-cache-old');
});

test('detects a newer manifest and reloads into one build', async ({ page, request }) => {
  await request.get('/deploy');
  const assetRequests = [];
  page.on('request', request => { if (/index\.(html|js|wasm|pck)$/.test(new URL(request.url()).pathname)) assetRequests.push(new URL(request.url()).pathname); });
  await page.goto('/game/');
  await expect(page.locator('iframe')).toHaveAttribute('src', new RegExp('/builds/' + commit + '/index.html'));
  await expect.poll(() => assetRequests.some(p => p.endsWith('index.pck'))).toBe(true);
  expect(assetRequests.filter(p => p.includes('/builds/')).every(p => p.includes('/builds/' + commit + '/'))).toBe(true);
  await page.route('**/version.json?*', route => route.fulfill({json: {commit: 'a'.repeat(40)}}));
  await page.frameLocator('iframe').locator('body').evaluate(() => window.dispatchEvent(new Event('focus')));
  await expect(page.frameLocator('iframe').getByRole('button', {name:'Reload'})).toBeVisible();
  await page.unroute('**/version.json?*');
  await page.frameLocator('iframe').getByRole('button', {name:'Reload'}).click();
  await expect(page.locator('iframe')).toHaveAttribute('src', new RegExp('/builds/' + commit + '/index.html'));
});

test('the web game resizes within portrait iPhone safe areas', async ({ page, request }) => {
  test.setTimeout(60000);
  await request.get('/deploy');
  await page.setViewportSize({ width: 375, height: 667 });
  await page.goto('/game/');
  await expect(page.locator('meta[name="viewport"]')).toHaveAttribute('content', /(?:^|,)viewport-fit=cover/);
  const game = page.locator('iframe[title="Game"]');
  const gameDocument = game.contentFrame();
  await expect(gameDocument.locator('#canvas')).toBeVisible();
  await expect(gameDocument.locator('#status')).toBeHidden({ timeout: 45000 });
  const gameBounds = () => game.evaluate(frame => {
    const { x, y, width, height } = frame.getBoundingClientRect();
    return { x, y, width, height };
  });

  await expect.poll(gameBounds).toEqual({ x: 0, y: 0, width: 375, height: 667 });

  async function simulateInsets({ top, right, bottom, left }) {
    await page.evaluate(({ top, right, bottom, left }) => {
      const root = document.documentElement;
      root.style.setProperty('--game-safe-top', top + 'px');
      root.style.setProperty('--game-safe-right', right + 'px');
      root.style.setProperty('--game-safe-bottom', bottom + 'px');
      root.style.setProperty('--game-safe-left', left + 'px');
    }, { top, right, bottom, left });
  }

  await simulateInsets({ top: 20, right: 0, bottom: 0, left: 0 });
  await expect.poll(gameBounds).toEqual({ x: 0, y: 20, width: 375, height: 647 });

  await page.setViewportSize({ width: 430, height: 932 });
  await simulateInsets({ top: 59, right: 0, bottom: 34, left: 0 });
  await expect.poll(gameBounds).toEqual({ x: 0, y: 59, width: 430, height: 839 });
  await expect.poll(() => gameDocument.locator('body').evaluate(() => ({
    width: window.innerWidth,
    height: window.innerHeight,
  }))).toEqual({ width: 430, height: 839 });
  await expect(game).toHaveAttribute('src', new RegExp('/builds/' + commit + '/index.html'));
});
