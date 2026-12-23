// The largest map in a browser (TAD v0.15 section 3): choose it, move, look at the whole map, end turns against five rivals.
// Emulated browsers, not physical devices. The times are written to the report; they depend on the machine and decide nothing.
const { test, expect } = require('@playwright/test');
const { openGame } = require('../helpers/portrait.cjs');
const { controlNames, tapControl } = require('../helpers/menu.cjs');

test('@maps a Large campaign is playable on this screen', async ({ page, request, hasTouch }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const mouse = !hasTouch;
  const frame = await openGame(page, request);
  const mirror = frame.locator('#wotlc-visible-controls');
  const drawn = async (wait, frames = 5) => {
    await page.waitForTimeout(wait);
    await frame.locator('body').evaluate((_body, count) => new Promise(resolve => {
      const next = () => (count-- > 0 ? requestAnimationFrame(next) : resolve());
      next();
    }), frames);
  };
  const press = async (name, wait = 1200) => { await tapControl(page, frame, name, { mouse, wait: 0 }); await drawn(wait); };
  const camera = async () => {
    await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
    const value = (await mirror.getAttribute('data-map-camera')).split(',').map(Number);
    const { width, height } = page.viewportSize();
    return { x: value[0] * width, y: value[1] * height, cell: value[2] * width, squares: value[4], army: { x: value[6], y: value[7] } };
  };
  const point = async tile => {
    const view = await camera();
    const x = view.x + (tile.x + 0.5) * view.cell, y = view.y + (tile.y + 0.5) * view.cell;
    await (mouse ? page.mouse.click(x, y) : page.touchscreen.tap(x, y));
    await drawn(1200);
  };
  const shot = async name => testInfo.attach(`${name}.png`, {
    body: await page.screenshot({ path: testInfo.outputPath(`${name}.png`), scale: 'css' }), contentType: 'image/png' });

  await press('New Campaign');
  await press('Map: Large');
  await shot('new-campaign');
  await press('Start Campaign', 3000);
  await press('Skip Introduction', 3000);
  await press('Aldric · 1');
  const near = await camera();
  expect(near.squares).toBe(96);
  expect(near.cell, 'a square is large enough to tap').toBeGreaterThan(40);
  await shot('large-map');

  await press('Show the whole map', 2500);
  const far = await camera();
  expect(far.cell * 96, 'the whole map is on the screen').toBeLessThanOrEqual(Math.max(...Object.values(page.viewportSize())));
  expect(far.army, 'the selection stays').toEqual(near.army);
  await shot('whole-map');
  await point({ x: 70, y: 70 });
  const there = await camera();
  expect(there.cell, 'a tap goes to that place').toBeCloseTo(near.cell, 1);
  expect(there.army, 'and gives no order').toEqual(near.army);
  await press('Aldric · 1');
  const back = await camera();
  expect(back.cell).toBeCloseTo(near.cell, 1);

  for (const day of [2, 3]) {
    const start = Date.now();
    await press('End Turn', 0);
    const deadline = Date.now() + 90000;
    for (;;) {
      const names = await controlNames(frame);
      if (names.includes('Continue')) break;
      if (names.includes('Continue playing')) await press('End Turn', 0); // the reminder of what is left to do
      expect(Date.now(), `day ${day} begins; the screen shows ${JSON.stringify(names)}`).toBeLessThan(deadline);
      await page.waitForTimeout(250);
    }
    testInfo.annotations.push({ type: 'rivals', description: `day ${day} after ${Date.now() - start} ms` });
    console.log(`${testInfo.project.name}: day ${day} after ${Date.now() - start} ms with five rivals`);
    await shot(`day-${day}`);
    await press('Continue', 1500);
  }
  expect(errors).toEqual([]);
});
