const { test, expect } = require('./helpers/test.cjs');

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

  const frames = await page.evaluate(() => new Promise(resolve => {
    const deltas = [];
    let last = performance.now();
    const end = last + 3000;
    const tick = now => {
      deltas.push(now - last); last = now;
      if (now < end) requestAnimationFrame(tick); else resolve(deltas);
    };
    requestAnimationFrame(tick);
  }));
  const sorted = [...frames].sort((a, b) => a - b);
  const median = sorted[Math.floor(sorted.length / 2)];
  const p95 = sorted[Math.floor(sorted.length * 0.95)];
  const stats = { profile: testInfo.project.name, viewport, frames: frames.length, medianMs: +median.toFixed(1), p95Ms: +p95.toFixed(1), emulation: true };
  await testInfo.attach('render-performance.json', { body: JSON.stringify(stats, null, 2), contentType: 'application/json' });
  console.log('render-performance', JSON.stringify(stats));
  expect(frames.length).toBeGreaterThan(8); // stalled-renderer check only; software CI emulation yields ~14 frames in 3s
  expect(median).toBeLessThan(250); // software-rendered CI is slow; this only catches a stalled renderer

  const shot = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('menu-render.png', { body: shot, contentType: 'image/png' });
  expect(errors).toEqual([]);
});
