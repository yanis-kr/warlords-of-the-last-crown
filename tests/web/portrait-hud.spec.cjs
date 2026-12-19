const { test, expect } = require('./helpers/test.cjs');
const { openGame, startSmallCampaign } = require('./helpers/portrait.cjs');

// Ribbon cards beside the dial on the 390x664 iPhone 13 Safari viewport (CSS px, measured from hud-initial.png).
const HERO_CARD = { x: 150, y: 623 };
const CITY_CARD = { x: 203, y: 623 };

test.setTimeout(120000);

test('@fast @mobile landscape shows only a rotate-to-portrait message and blocks the game', async ({ page, request }) => {
  await openGame(page, request);
  const notice = page.locator('#rotate-notice');
  await expect(notice).toBeHidden();
  await page.setViewportSize({ width: 844, height: 390 });
  await expect(notice).toBeVisible();
  await expect(notice).toContainText('Rotate your phone to portrait');
  await expect(page.locator('iframe[title="Game"]')).toBeHidden();
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(notice).toBeHidden();
  await expect(page.locator('iframe[title="Game"]')).toBeVisible();
});

test('@fast @mobile portrait HUD: hamburger, dial, ribbons, recenter; single and double tap rules', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  const viewport = page.viewportSize();
  expect(viewport.width).toBe(390); // iPhone 13 Safari viewport is 390x664 (browser chrome included)
  await page.screenshot({ path: testInfo.outputPath('hud-initial.png') });

  // Geometry (hamburger, dial, ribbons, Recenter, reserved ribbon) is asserted at four iPhone sizes in the
  // headless suite (_test_portrait_hud_geometry); here we verify the controls exist and respond to touch.
  await expect(frame.getByRole('button', { name: 'Menu', exact: true })).toBeVisible();
  await expect(frame.getByRole('button', { name: 'Recenter', exact: true })).toBeVisible();
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible();
  for (const name of ['Move North', 'Move South', 'Move East', 'Move West', 'Move North East', 'Move North West', 'Move South East', 'Move South West']) {
    await expect(region.getByRole('button', { name, exact: true })).toHaveCount(1);
  }
  const hero = region.getByRole('button', { name: /^Warlord 1 \W+ \d+$/ });
  const city = region.getByRole('button', { name: /Capital/ });
  await expect(hero).toHaveCount(1);
  await expect(city).toHaveCount(1);

  // Single tap: select (and center). It must not open details.
  await expect(hero).toHaveAttribute('aria-pressed', 'false');
  await page.touchscreen.tap(HERO_CARD.x, HERO_CARD.y);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');
  await expect(frame.getByRole('button', { name: 'Hero and army details' })).toBeVisible();
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  await page.screenshot({ path: testInfo.outputPath('hud-hero-selected.png') });

  // Double tap on the selected hero opens Hero/Army Details (the map is replaced).
  await page.waitForTimeout(700); // outside the 450 ms double-tap window
  await page.touchscreen.tap(HERO_CARD.x, HERO_CARD.y);
  await page.waitForTimeout(100);
  await page.touchscreen.tap(HERO_CARD.x, HERO_CARD.y);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(0, { timeout: 10000 });
  await page.screenshot({ path: testInfo.outputPath('hud-hero-details.png') });
  await frame.getByRole('button', { name: 'Done', exact: true }).evaluate(el => el.click());
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 10000 });

  // City: single tap selects without opening City Details; double tap opens it.
  await page.touchscreen.tap(CITY_CARD.x, CITY_CARD.y);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  await page.waitForTimeout(700);
  await page.touchscreen.tap(CITY_CARD.x, CITY_CARD.y);
  await page.waitForTimeout(100);
  await page.touchscreen.tap(CITY_CARD.x, CITY_CARD.y);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(0, { timeout: 10000 });
  await page.screenshot({ path: testInfo.outputPath('hud-city-details.png') });
  expect(errors).toEqual([]);
});
