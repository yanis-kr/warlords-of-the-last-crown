const { test, expect } = require('./helpers/test.cjs');
const { framePacing } = require('./helpers/frame-pacing.cjs');

// #236: practical render performance and legibility probe. It records frame pacing of the
// illustrated menu, records the browser's reported device scale, and fails only on a
// broken renderer (a frozen page or a canvas that never paints), not on hardware speed.
// Software-rendered CI emulation is NOT a physical-device measurement.
test.setTimeout(120000);

test('@extended @performance illustrated menu renders continuously and fits the viewport', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  if (process.env.WARLORDS_WEB_URL) {
    const manifest = await request.get(new URL('version.json', process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else {
    await request.get('/deploy');
  }
  await page.goto(process.env.WARLORDS_WEB_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible({ timeout: 60000 });
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  await page.waitForTimeout(2000);

  const viewport = page.viewportSize();
  const box = await canvas.boundingBox();
  expect(box.width).toBeLessThanOrEqual(viewport.width + 1);
  expect(box.height).toBeLessThanOrEqual(viewport.height + 1);

  const stats = { profile: testInfo.project.name, viewport, ...await framePacing(page) };
  await testInfo.attach('render-performance.json', { body: JSON.stringify(stats, null, 2), contentType: 'application/json' });
  console.log('render-performance', JSON.stringify(stats));
  expect(stats.frames).toBeGreaterThan(8); // stalled-renderer check only; software CI emulation yields ~14 frames in 3s
  expect(stats.medianMs).toBeLessThan(250); // software-rendered CI is slow; this only catches a stalled renderer

  const shot = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('menu-render.png', { body: shot, contentType: 'image/png' });
  expect(errors).toEqual([]);
});
