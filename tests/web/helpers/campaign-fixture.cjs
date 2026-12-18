const { expect } = require('@playwright/test');
const { decodeCampaignSave } = require('./godot-variant.cjs');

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

async function seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo, expectedCanvasSize = [844, 390], awaitingHandoff = false }) {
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
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  await expect.poll(async () => {
    const box = await canvas.boundingBox();
    return box && [Math.round(box.width), Math.round(box.height)];
  }, { timeout: 45000 }).toEqual(expectedCanvasSize);
  const canvasBox = await canvas.boundingBox();
  expect(canvasBox).toBeTruthy();
  const clickCanvas = (x, y) => page.mouse.click(canvasBox.x + x, canvasBox.y + y);
  const screenAt = (x, y, width, height, threshold = 135) =>
    screenText(page, { x: canvasBox.x + x, y: canvasBox.y + y, width, height }, threshold);

  // Use the ordinary game UI once to initialize Emscripten's IndexedDBFS tree.
  await clickCanvas(423, 173);
  await expect.poll(() => screenAt(325, 139, 196, 22)).toBeGreaterThan(160);
  await page.screenshot({ path: testInfo.outputPath('fixture-title-to-setup.png') });
  await clickCanvas(423, 150);
  // Selecting the campaign opens the introduction screen asynchronously. Wait
  // for its visible Skip Introduction button before sending that input; a
  // fixed short delay races Chromium on the deployed Web export.
  await expect.poll(() => screenAt(428, 264, 165, 50), { timeout: 40000 })
    .toBeGreaterThan(80);
  await page.screenshot({ path: testInfo.outputPath('fixture-introduction.png') });
  await clickCanvas(510, 289);
  const adventure = frame.getByRole('region', { name: 'Adventure map' });
  await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 40000 });

  await clickCanvas(796, 36);
  await expect.poll(() => screenAt(300, 80, 244, 35)).toBeGreaterThan(120);
  await clickCanvas(422, 286);
  await expect.poll(() => screenAt(402, 194, 136, 43)).toBeGreaterThan(100);
  await clickCanvas(470, 216);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');

  // Replace only the save bytes; keep the game's ordinary IDBFS metadata and path.
  const fixtureData = Array.from(fixtureBytes);
  const storedBytes = await frame.locator('body').evaluate(async (_body, { fixtureData, savePath }) => {
    const bytes = Uint8Array.from(fixtureData);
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
      store.put({ ...existing, timestamp: new Date(), contents: bytes }, savePath);
      await new Promise((resolve, reject) => {
        transaction.oncomplete = resolve;
        transaction.onabort = () => reject(transaction.error || new Error('Fixture replacement aborted'));
        transaction.onerror = () => reject(transaction.error);
      });
      return bytes.length;
    } finally { db.close(); }
  }, { fixtureData, savePath: SAVE_PATH });
  expect(storedBytes).toBe(fixtureBytes.length);

  await page.reload();
  await expect(frame.locator('#canvas')).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  await expect.poll(() => screenAt(368, 202, 108, 26), { timeout: 40000 })
    .toBeGreaterThan(110);
  await page.screenshot({ path: testInfo.outputPath('fixture-continue-menu.png') });
  await clickCanvas(422, 215);
  if (awaitingHandoff) {
    // Saves created at a player boundary resume through the normal visible
    // Ready screen before the adventure map is exposed.
    await expect.poll(() => screenAt(332, 185, 184, 76), { timeout: 40000 })
      .toBeGreaterThan(120);
    await page.screenshot({ path: testInfo.outputPath('fixture-resumed-handoff.png') });
    await clickCanvas(356, 222);
    // The generated turn-boundary fixture retains the mandatory daily report.
    await page.screenshot({ path: testInfo.outputPath('fixture-resumed-daily-report.png') });
    await page.keyboard.press('Enter');
  }
  await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 40000 });
  await page.screenshot({ path: testInfo.outputPath('fixture-resumed-map.png') });
  return { frame, errors };
}

// Reads the browser-confirmed campaign save from the game's own IndexedDB file system and
// decodes it, so specs can assert authoritative state instead of canvas pixels.
async function readConfirmedSave(frame) {
  const bytes = await frame.locator('body').evaluate(async (_body, savePath) => {
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open('/userfs');
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      const record = await new Promise((resolve, reject) => {
        const request = db.transaction('FILE_DATA', 'readonly').objectStore('FILE_DATA').get(savePath);
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      return record ? Array.from(record.contents) : null;
    } finally { db.close(); }
  }, SAVE_PATH);
  expect(bytes, 'campaign save must exist in browser storage').toBeTruthy();
  return decodeCampaignSave(Uint8Array.from(bytes));
}

module.exports = { readConfirmedSave, SAVE_PATH, screenText, playerStatus, seedAndResumeRouteConsent };
