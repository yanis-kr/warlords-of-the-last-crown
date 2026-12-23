// The menu on an emulated iPhone, not a physical one.
const { test, expect } = require('./helpers/test.cjs');
const { checkMenu } = require('./helpers/blocking-menu.cjs');

test('@fast @mobile the menu blocks the game behind it', async ({ page, request }, testInfo) => {
  await checkMenu(page, request, { mouse: false, testInfo });
});

test('@mobile the game ends where the visible part of the page ends', async ({ page, request }, testInfo) => {
  // Emulated: the browser reports that its own controls cover the lowest 80 points of the page.
  await page.addInitScript(() => {
    if (window !== window.top) return;
    const real = window.visualViewport;
    const view = new EventTarget();
    window.coveredHeight = 80;
    for (const key of ['width', 'offsetTop', 'offsetLeft', 'scale']) Object.defineProperty(view, key, { get: () => real[key] });
    Object.defineProperty(view, 'height', { get: () => real.height - window.coveredHeight });
    Object.defineProperty(window, 'visualViewport', { value: view });
  });
  await checkMenu(page, request, { mouse: false, testInfo });
  const bottom = async () => { const box = await page.locator('iframe[title="Game"]').boundingBox(); return box.y + box.height; };
  const { height } = page.viewportSize();
  expect(await bottom()).toBeCloseTo(height - 80, 0);
  await page.evaluate(() => { window.coveredHeight = 0; window.visualViewport.dispatchEvent(new Event('resize')); });
  await expect.poll(bottom).toBeCloseTo(height, 0);
});
