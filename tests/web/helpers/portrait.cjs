// iPhone portrait helpers (TAD v0.10 section 1). Taps use CSS pixels on the 390x844 iPhone 13 profile;
// semantic controls are located through the accessibility mirror wherever possible.
const { expect } = require('@playwright/test');

async function openGame(page, request) {
  if (!process.env.WARLORDS_WEB_URL) await request.get('/deploy');
  await page.goto(process.env.WARLORDS_WEB_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  // A deployed build streams its assets; give the menu time to settle before the first tap.
  await page.waitForTimeout(process.env.WARLORDS_WEB_URL ? 5000 : 1500);
  return frame;
}

// Menu -> New Game -> New Small Campaign -> Skip Introduction, then wait for the adventure map.
async function startSmallCampaign(page, frame) {
  await page.touchscreen.tap(195, 298);
  await page.waitForTimeout(1200);
  await page.touchscreen.tap(195, 327);
  await page.waitForTimeout(1500);
  await page.touchscreen.tap(260, 403);
  const region = frame.getByRole('region', { name: 'Adventure map' });
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 40000 });
  return region;
}

async function centerOf(locator) {
  const box = await locator.boundingBox();
  expect(box, 'control must be laid out').toBeTruthy();
  return { x: box.x + box.width / 2, y: box.y + box.height / 2, box };
}

async function tap(page, locator) {
  const c = await centerOf(locator);
  await page.touchscreen.tap(c.x, c.y);
  return c;
}

async function doubleTap(page, locator) {
  const c = await centerOf(locator);
  await page.touchscreen.tap(c.x, c.y);
  await page.waitForTimeout(100);
  await page.touchscreen.tap(c.x, c.y);
  return c;
}

module.exports = { openGame, startSmallCampaign, centerOf, tap, doubleTap };
