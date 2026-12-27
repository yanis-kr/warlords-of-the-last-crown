const { restoreSlot } = require('./helpers/menu.cjs');
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { test, expect } = require('@playwright/test');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');
const { tapControl } = require('./helpers/menu.cjs');
const { gesture } = require('./acceptance/helpers.cjs');
const savePath = '/userfs/godot/app_userdata/Turn-Based Strategy — POC/campaign.save';
const fixture = (cls, variant) => fs.readFileSync(path.resolve(__dirname, `../../build/test-fixtures/mounted-${cls}-${variant}.save`));
// The camera as the game reports it, with the selected hero's square in page pixels.
async function heroSquare(page, frame) {
  await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  const [x, y, w, h, , , column, row] = (await frame.locator('#wotlc-visible-controls').getAttribute('data-map-camera')).split(',').map(Number);
  const { width, height } = page.viewportSize();
  const square = { left: (x + column * w) * width, top: (y + row * h) * height, size: w * width };
  return { ...square, x: square.left + square.size / 2, y: square.top + h * height / 2, bottom: square.top + h * height };
}
// The rider must be inside the map area: below the troop strip, above the Heroes and Cities lists, not cut off at a side.
function expectFramed(square, page, label) {
  const { width, height } = page.viewportSize();
  expect(square.left, `${label}: left edge`).toBeGreaterThanOrEqual(0);
  expect(square.left + square.size, `${label}: right edge`).toBeLessThanOrEqual(width);
  expect(square.top, `${label}: below the troop strip`).toBeGreaterThanOrEqual(145);
  expect(square.bottom, `${label}: above the lists`).toBeLessThanOrEqual(height - 160);
}

test('six mounted identities on the map and hero screen', async ({ page, request }, info) => {
  const finalViewport = page.viewportSize();
  const failures = [];
  // The served build must have the scripts and assets of this checkout.
  const { commit } = await (await request.get('version.json')).json();
  execFileSync('git', ['diff', '--quiet', commit, 'HEAD', '--', 'scripts', 'assets', 'scenes', 'project.godot']);
  page.on('response', response => { if (response.status() >= 400) failures.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => failures.push(`${request.failure()?.errorText} ${request.url()}`));
  await page.setViewportSize({ width: 390, height: 664 });
  const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fixture('warlord','male')], testInfo: info, finalViewport });
  let first = true;
  for (const cls of ['warlord','warden','ranger']) for (const variant of ['male','female']) {
    if (!first) {
      await frame.locator('body').evaluate(async (_body, { bytes, savePath }) => {
        const db = await new Promise((resolve, reject) => { const r = indexedDB.open('/userfs'); r.onsuccess = () => resolve(r.result); r.onerror = () => reject(r.error); });
        const tx = db.transaction('FILE_DATA', 'readwrite'); const store = tx.objectStore('FILE_DATA');
        const old = await new Promise((resolve, reject) => { const r = store.get(savePath); r.onsuccess = () => resolve(r.result); r.onerror = () => reject(r.error); });
        store.put({ ...old, timestamp: new Date(), contents: Uint8Array.from(bytes) }, savePath);
        await new Promise((resolve, reject) => { tx.oncomplete = resolve; tx.onerror = () => reject(tx.error); tx.onabort = () => reject(tx.error); }); db.close();
      }, { bytes: [...fixture(cls,variant)], savePath });
      await page.reload(); await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
      await restoreSlot(page, frame);
      await expect(frame.getByRole('region', { name: 'Adventure map' }).getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 40000 });
    }
    first = false;
    await page.waitForTimeout(1500);
    const name = variant === 'male' ? 'Alden' : 'Mara';
    const picture = label => page.screenshot({ path: info.outputPath(`${cls}-${variant}-${label}.png`) });
    await picture('unselected');
    await tapControl(page, frame, `${name} · 1`, { wait: 1000 });
    const before = await heroSquare(page, frame);
    expectFramed(before, page, `${cls} ${variant} map`);
    await picture('map');
    // Zoom around the hero, not the window's middle: on a wide window the hero stands far to the left.
    const anchor = { x: before.x, y: before.y };
    const wheel = delta => frame.locator('#canvas').evaluate((canvas, { delta, anchor }) => {
      canvas.dispatchEvent(new WheelEvent('wheel', { deltaY: delta, clientX: anchor.x, clientY: anchor.y, bubbles: true, cancelable: true }));
    }, { delta, anchor });
    await frame.locator('#canvas').focus();
    const spread = [['touchstart', [[1, anchor.x - 20, anchor.y], [2, anchor.x + 20, anchor.y]]]];
    for (let i = 1; i <= 5; i++) spread.push(['touchmove', [[1, anchor.x - 20 - i, anchor.y], [2, anchor.x + 20 + i, anchor.y]]]);
    spread.push(['touchend', [[1, anchor.x - 25, anchor.y], [2, anchor.x + 25, anchor.y]], 400]);
    await gesture(page, spread);
    await page.waitForTimeout(1000);
    const zoomed = await heroSquare(page, frame);
    expect(zoomed.size).toBeGreaterThan(before.size);
    expectFramed(zoomed, page, `${cls} ${variant} zoom`);
    await picture('zoom');
    let closest;
    for (const [direction, label] of [[-1, 'closest'], [1, 'overview']]) {
      for (let i = 0; i < 16; i++) {
        await wheel(240 * direction);
        await page.waitForTimeout(30);
      }
      await page.waitForTimeout(500);
      const limit = await heroSquare(page, frame);
      const atLimit = limit.size;
      if (direction < 0) {
        closest = atLimit;
        expect(closest).toBeGreaterThan(zoomed.size * 1.05);
      } else expect(atLimit).toBeLessThan(before.size);
      expectFramed(limit, page, `${cls} ${variant} ${label}`);
      await wheel(240 * direction);
      await page.waitForTimeout(150);
      expect((await heroSquare(page, frame)).size).toBeCloseTo(atLimit, 2);
      await picture(label);
    }
    await tapControl(page, frame, 'Hero and army details', { wait: 1200 });
    await picture('hero');
    // Stop at the first browser error: after a lost WebGL context the pictures would be black.
    expect(errors, `${cls} ${variant}`).toEqual([]);
  }
  expect(errors).toEqual([]); expect(failures).toEqual([]);
});


