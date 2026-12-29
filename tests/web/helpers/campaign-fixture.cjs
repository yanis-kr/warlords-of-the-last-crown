const { chooseSaveSlot, restoreSlot } = require('./menu.cjs');
const { expect } = require('@playwright/test');
const { decodeCampaignSave } = require('./godot-variant.cjs');
const { controlNames, startRetainedCampaign, tapControl } = require('./menu.cjs');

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
  const { width } = page.viewportSize();
  return Math.max(
    await screenText(page, { x: 8, y: 8, width: 190, height: 34 }),
    await screenText(page, { x: width - 230, y: 8, width: 220, height: 34 }),
  );
}

// finalViewport: seed at the standard 390x664 profile, then resume the fixture at another iPhone portrait size.
async function seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo, expectedCanvasSize, awaitingHandoff = false, finalViewport = null, expectMap = true }) {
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
  const viewport = page.viewportSize();
  expect(viewport.height, 'iPhone portrait only').toBeGreaterThan(viewport.width);
  await expect.poll(async () => {
    const box = await canvas.boundingBox();
    return box && [Math.round(box.width), Math.round(box.height)];
  }, { timeout: 45000 }).toEqual(expectedCanvasSize || [viewport.width, viewport.height]);

  // Use the ordinary game UI once to initialize Emscripten's IndexedDBFS tree.
  await page.waitForTimeout(1500);
  await startRetainedCampaign(page, frame);
  const adventure = frame.getByRole('region', { name: 'Adventure map' });
  await expect(adventure.getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 40000 });

  await tapControl(page, frame, 'Menu');
  await tapControl(page, frame, 'Save Campaign', { wait: 600 });
  await chooseSaveSlot(page, frame);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await expect(adventure.getByRole('status'), 'a screen reader hears that the save worked').toHaveText('Campaign saved on this device.');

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

  if (finalViewport) await page.setViewportSize(finalViewport);
  await page.reload();
  await expect(frame.locator('#canvas')).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  await page.waitForTimeout(2500);
  await page.screenshot({ path: testInfo.outputPath('fixture-continue-menu.png') });
  await restoreSlot(page, frame);
  // A campaign two people share resumes through the normal visible Ready screen (#807), wherever it was saved.
  const shared = (await controlNames(frame)).includes('Ready');
  if (awaitingHandoff) expect(shared, 'a save made between two players resumes on the pass screen').toBe(true);
  if (shared) {
    await page.screenshot({ path: testInfo.outputPath('fixture-resumed-handoff.png') });
    await tapControl(page, frame, 'Ready', { wait: 1200 });
  }
  if (awaitingHandoff) {
    await page.screenshot({ path: testInfo.outputPath('fixture-resumed-daily-report.png') });
    await page.keyboard.press('Enter');
  }
  if (expectMap) await expect(adventure.getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 40000 });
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
