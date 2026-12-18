const { test, expect } = require('./helpers/test.cjs');
const { screenText } = require('./helpers/campaign-fixture.cjs');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

test('@extended @settlement construction cards expose state and update selection', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('response', response => { if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => errors.push(`${request.failure()?.errorText} ${request.url()}`));
  if (process.env.WARLORDS_WEB_URL) {
    const base = new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`);
    const manifest = await request.get(new URL('version.json', base).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect(manifest.ok()).toBeTruthy();
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else await request.get('/deploy');
  await page.goto(process.env.WARLORDS_WEB_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  const box = await canvas.boundingBox();
  const click = (x, y) => page.mouse.click(box.x + x, box.y + y);
  const screenAt = (x, y, width, height) => screenText(page, { x: box.x + x, y: box.y + y, width, height });
  await click(423, 173);
  await expect.poll(() => screenAt(325, 139, 196, 22)).toBeGreaterThan(160);
  await click(423, 150);
  await expect.poll(() => screenAt(428, 264, 165, 50), { timeout: 15000 }).toBeGreaterThan(80);
  await click(510, 289);
  const map = frame.getByRole('region', { name: 'Adventure map' });
  const city = map.getByRole('button', { name: 'Human Capital', exact: true });
  await city.focus();
  await city.press('Enter');
  // The tab strip is canvas-drawn and not mirrored. Tap once, only after the settlement view has
  // published its mirrored details (proof that it is laid out and accepting input); no retry loop.
  await expect(map.getByRole('region', { name: 'Settlement details' })).toContainText('Garrison');
  // Godot derives the hovered control from motion events: hover first, let a frame render, then press.
  await page.mouse.move(box.x + 220, box.y + 95);
  await page.waitForTimeout(250);
  await page.mouse.down();
  await page.waitForTimeout(80);
  await page.mouse.up(); // Current settlement Construction tab in landscape.
  await expect(map.getByRole('button', { name: 'Barracks · Built', exact: true })).toBeVisible();
  await expect(map.getByRole('button', { name: 'Stables · Locked', exact: true })).toBeVisible();
  const market = map.getByRole('button', { name: 'Market · Available', exact: true });
  await market.focus();
  await market.press('Enter');
  await expect(market).toHaveAttribute('aria-pressed', 'true');
  await expect(market).toBeFocused();
  await market.press('Tab');
  await expect(map.getByRole('button', { name: 'Town Hall · Unaffordable', exact: true })).toBeFocused();
  await page.mouse.move(box.x + 700, box.y + 250);
  await page.mouse.wheel(0, 1100);
  await page.waitForTimeout(300);
  await page.screenshot({ path: testInfo.outputPath('construction-cards-landscape.png') });
  await click(320, 220); // Select the visible Town Hall card on the canvas.
  await expect(map.getByRole('button', { name: 'Town Hall · Unaffordable', exact: true })).toHaveAttribute('aria-pressed', 'true');
  expect(errors).toEqual([]);
});
