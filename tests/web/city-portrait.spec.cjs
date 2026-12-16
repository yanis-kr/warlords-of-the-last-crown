const { test, expect } = require('@playwright/test');

async function brightness(page, clip) {
  const png = await page.screenshot({ clip, scale: 'css' });
  return page.evaluate(async encoded => {
    const image = new Image(); image.src = 'data:image/png;base64,' + encoded; await image.decode();
    const canvas = document.createElement('canvas'); canvas.width = image.width; canvas.height = image.height;
    const context = canvas.getContext('2d', { willReadFrequently: true }); context.drawImage(image, 0, 0);
    const pixels = context.getImageData(0, 0, image.width, image.height).data;
    let count = 0; for (let i = 0; i < pixels.length; i += 4) if (pixels[i] > 180 && pixels[i + 1] > 180 && pixels[i + 2] > 180) count++;
    return count;
  }, png.toString('base64'));
}

for (const remote of [false, true]) {
test(`portrait ${remote ? 'remote' : 'visited'} city opens an authoritative garrison preview`, async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await request.get('/deploy');
  await page.goto('/game/');
  const frame = page.frameLocator('iframe[title=Game]');
  await expect(frame.locator('#canvas')).toBeVisible({ timeout: 45000 });
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  async function waitText(clip, minimum = 60) {
    await expect.poll(() => brightness(page, clip), { timeout: 20000 }).toBeGreaterThan(minimum);
  }
  await waitText({ x: 145, y: 286, width: 100, height: 30 });
  await page.touchscreen.tap(195, 299);
  await waitText({ x: 110, y: 283, width: 170, height: 25 });
  await page.touchscreen.tap(195, 295);
  await waitText({ x: 210, y: 390, width: 100, height: 30 });
  await page.touchscreen.tap(260, 403);
  await waitText({ x: 235, y: 545, width: 100, height: 30 });
  await page.waitForTimeout(1500);
  if (remote) {
    // Move the starting army away before opening the settlement from Kingdom.
    await page.touchscreen.tap(92, 105);
    await page.waitForTimeout(500);
    await page.touchscreen.tap(314, 438);
    await page.waitForTimeout(1000);
  }
  await page.touchscreen.tap(285, 558);
  await waitText({ x: 25, y: 62, width: 65, height: 25 });
  await page.touchscreen.tap(140, 75);
  await waitText({ x: 25, y: 565, width: 90, height: 30 });
  await page.touchscreen.tap(60, 578);
  await waitText({ x: 145, y: 25, width: 110, height: 30 });
  // The starting visitor's first roster row has bright text here; the empty
  // visitor roster has none. This distinguishes the two deterministic screens.
  const visitorRow = { x: 180, y: 320, width: 90, height: 20 };
  if (remote) {
    await expect.poll(() => brightness(page, visitorRow)).toBeLessThan(20);
  } else {
    await waitText(visitorRow, 60);
  }
  await page.screenshot({ path: testInfo.outputPath('city-iphone-portrait.png') });
  await page.touchscreen.tap(100, 90);
  await waitText({ x: 130, y: 350, width: 130, height: 30 });
  await page.screenshot({ path: testInfo.outputPath('recruitment-iphone-portrait.png') });
  await page.touchscreen.tap(195, remote ? 380 : 364);
  await waitText({ x: 150, y: 15, width: 90, height: 30 });
  await waitText({ x: 20, y: 580, width: 220, height: 30 });
  await page.screenshot({ path: testInfo.outputPath('recruit-all-iphone-portrait.png') });
  const modalHeader = await page.screenshot({ clip: { x: 140, y: 15, width: 110, height: 30 }, scale: 'css' });
  await page.touchscreen.tap(285, 625);
  await expect.poll(async () => (await page.screenshot({ clip: { x: 140, y: 15, width: 110, height: 30 }, scale: 'css' })).equals(modalHeader)).toBe(false);
  await waitText({ x: 130, y: 350, width: 130, height: 30 });
  await page.screenshot({ path: testInfo.outputPath('recruited-iphone-portrait.png') });
  expect(errors).toEqual([]);
});
}


test('portrait city Skip dismisses opportunities until a visitor creates a new one', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await request.get('/deploy');
  await page.goto('/game/');
  const frame = page.frameLocator('iframe[title=Game]');
  await expect(frame.locator('#canvas')).toBeVisible({ timeout: 45000 });
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  const waitText = async (clip, minimum = 60) => expect.poll(() => brightness(page, clip), { timeout: 20000 }).toBeGreaterThan(minimum);
  await waitText({ x: 145, y: 286, width: 100, height: 30 });
  await page.touchscreen.tap(195, 299);
  await waitText({ x: 110, y: 283, width: 170, height: 25 });
  await page.touchscreen.tap(195, 295);
  await waitText({ x: 210, y: 390, width: 100, height: 30 });
  await page.touchscreen.tap(260, 403);
  await waitText({ x: 235, y: 545, width: 100, height: 30 });
  await page.waitForTimeout(1500);
  // Vacate the capital, dismiss its current actions, then return as a new visitor.
  await page.touchscreen.tap(92, 105);
  await page.waitForTimeout(500);
  await page.touchscreen.tap(314, 438);
  await page.waitForTimeout(1000);
  await page.touchscreen.tap(285, 558);
  await waitText({ x: 25, y: 62, width: 65, height: 25 });
  await page.touchscreen.tap(140, 75);
  const skipText = { x: 335, y: 516, width: 35, height: 20 };
  await waitText(skipText, 20);
  await page.screenshot({ path: testInfo.outputPath('opportunities-before-skip.png') });
  await page.touchscreen.tap(350, 528);
  await expect.poll(() => brightness(page, skipText), { timeout: 20000 }).toBeLessThan(3);
  await page.screenshot({ path: testInfo.outputPath('opportunities-dismissed.png') });
  await page.touchscreen.tap(195, 625);
  await waitText({ x: 235, y: 545, width: 100, height: 30 });
  // A wall tap previews the known gate; confirming moves the army into it.
  await page.touchscreen.tap(145, 155);
  await waitText({ x: 175, y: 485, width: 45, height: 25 }, 20);
  await page.screenshot({ path: testInfo.outputPath('gate-wall-preview.png') });
  await page.touchscreen.tap(195, 497);
  await page.waitForTimeout(1000);
  await page.touchscreen.tap(285, 558);
  // Kingdom retains the Settlements tab on return.
  await waitText(skipText, 20);
  await page.screenshot({ path: testInfo.outputPath('opportunities-new-visitor.png') });
  expect(errors).toEqual([]);
});
