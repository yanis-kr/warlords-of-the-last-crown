const { expect } = require('@playwright/test');

const SAVE_PATH = '/userfs/godot/app_userdata/Turn-Based Strategy — POC/campaign.save';
const REMOTE_URL = process.env.WARLORDS_WEB_URL
  ? new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href
  : null;

async function screenText(page, clip, threshold = 135) {
  const png = await page.screenshot({ clip, scale: 'css' });
  return page.evaluate(async ({ encoded, threshold }) => {
    const image = new Image();
    image.src = `data:image/png;base64,${encoded}`;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = image.width;
    canvas.height = image.height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, 0, 0);
    const pixels = context.getImageData(0, 0, image.width, image.height).data;
    let count = 0;
    for (let index = 0; index < pixels.length; index += 4) {
      if (pixels[index] > threshold) count++;
    }
    return count;
  }, { encoded: png.toString('base64'), threshold });
}

async function playerStatus(page) {
  return Math.max(
    await screenText(page, { x: 8, y: 14, width: 180, height: 42 }),
    await screenText(page, { x: 620, y: 16, width: 212, height: 42 }),
  );
}

async function seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo }) {
  const errors = [];
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('pageerror', error => errors.push(error.message));

  if (REMOTE_URL) {
    const manifest = await request.get(new URL('version.json', REMOTE_URL).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect(manifest.ok()).toBeTruthy();
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else {
    await request.get('/deploy');
  }
  await page.goto(REMOTE_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  await expect(frame.locator('#canvas')).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });

  // Use the ordinary game UI once to initialize Emscripten's IndexedDBFS tree.
  await page.mouse.click(423, 173);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.mouse.click(423, 150);
  // Selecting the campaign opens the introduction screen asynchronously. Wait
  // for its visible Skip Introduction button before sending that input; a
  // fixed short delay races Chromium on the deployed Web export.
  await expect.poll(() => screenText(page, { x: 428, y: 264, width: 165, height: 50 }), { timeout: 15000 })
    .toBeGreaterThan(80);
  await page.mouse.click(510, 289);
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  await expect(frame.getByRole('region', { name: 'Adventure map' })).toBeAttached({ timeout: 15000 });

  await page.mouse.click(796, 36);
  await expect.poll(() => screenText(page, { x: 300, y: 80, width: 244, height: 35 })).toBeGreaterThan(120);
  await page.mouse.click(422, 286);
  await expect.poll(() => screenText(page, { x: 402, y: 194, width: 136, height: 43 })).toBeGreaterThan(100);
  await page.mouse.click(470, 216);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');

  // Replace only the save bytes; keep the game's ordinary IDBFS metadata and path.
  const storedBytes = await frame.locator('body').evaluate(async (_body, { fixtureBytes, savePath }) => {
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open('/userfs');
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      const transaction = db.transaction('FILE_DATA', 'readwrite');
      const store = transaction.objectStore('FILE_DATA');
      const existing = await new Promise((resolve, reject) => {
        const request = store.get(savePath);
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      if (!existing) throw new Error(`Ordinary save did not create ${savePath}`);
      store.put({ ...existing, timestamp: new Date().toISOString(), contents: new Uint8Array(fixtureBytes) }, savePath);
      await new Promise((resolve, reject) => {
        transaction.oncomplete = resolve;
        transaction.onabort = () => reject(transaction.error || new Error('Fixture replacement aborted'));
        transaction.onerror = () => reject(transaction.error);
      });
      return fixtureBytes.length;
    } finally { db.close(); }
  }, { fixtureBytes, savePath: SAVE_PATH });
  expect(storedBytes).toBe(fixtureBytes.length);

  await page.reload();
  await expect(frame.locator('#canvas')).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  await expect.poll(() => screenText(page, { x: 368, y: 202, width: 108, height: 26 }), { timeout: 15000 })
    .toBeGreaterThan(110);
  await page.screenshot({ path: testInfo.outputPath('fixture-continue-menu.png') });
  await page.mouse.click(422, 215);
  await expect.poll(() => playerStatus(page), { timeout: 15000 }).toBeGreaterThan(160);
  await page.screenshot({ path: testInfo.outputPath('fixture-resumed-map.png') });
  return { frame, errors };
}

module.exports = { SAVE_PATH, screenText, playerStatus, seedAndResumeRouteConsent };
