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

// Menu taps land on a canvas with no accessibility tree, so a tap that arrives while the screen is still
// transitioning (or before the menu is interactive) is silently lost. That made the first-touch
// menu flow intermittently fail under CI load (#464). Each menu tap now verifies that the screen changed
// and retries a lost tap instead of relying on fixed sleeps alone.
async function tapUntilScreenChanges(page, x, y, settleMs) {
  for (let attempt = 0; attempt < 4; attempt++) {
    const before = await page.screenshot();
    await page.touchscreen.tap(x, y);
    const deadline = Date.now() + 5000;
    while (Date.now() < deadline) {
      await page.waitForTimeout(300);
      if (!before.equals(await page.screenshot())) {
        await page.waitForTimeout(settleMs);
        return;
      }
    }
  }
}

// Menu -> New Game -> New Small Campaign -> Skip Introduction, then wait for the adventure map.
async function startSmallCampaign(page, frame) {
  await tapUntilScreenChanges(page, 195, 298, 800);
  await tapUntilScreenChanges(page, 195, 327, 1000);
  // Skip Introduction: retry only while the introduction screen is unchanged, never once the map is loading
  // (a stray second tap would select the hero).
  await tapUntilScreenChanges(page, 260, 403, 0);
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
