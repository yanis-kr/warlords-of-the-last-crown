const { test, expect } = require('./helpers/test.cjs');
const { openGame, startSmallCampaign } = require('./helpers/portrait.cjs');

// Ribbon cards beside the dial on the 390x664 iPhone 13 Safari viewport (CSS px, measured from hud-initial.png).
const HERO_CARD = { x: 223, y: 623 };
const CITY_CARD = { x: 274, y: 623 };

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

const DIRECTIONS = ['Move North', 'Move South', 'Move East', 'Move West', 'Move North East', 'Move North West', 'Move South East', 'Move South West'];

// Taps the centre of an accessibility-mirror button the way a finger would (the mirror tracks the canvas control's rectangle).
async function tapControl(page, locator, wait = 700) {
  // Ask the game for a fresh mirror once layout has settled, so the published rectangle is final.
  await locator.evaluate(() => window.wotlcRefreshTouchRects && window.wotlcRefreshTouchRects());
  await page.waitForTimeout(250);
  // data-rect holds x, y, width, height as fractions of the game canvas, which fills the page.
  const rect = (await locator.getAttribute('data-rect')).split(',').map(Number);
  const { width, height } = page.viewportSize();
  await page.touchscreen.tap((rect[0] + rect[2] / 2) * width, (rect[1] + rect[3] / 2) * height);
  await page.waitForTimeout(wait);
}

test('@fast @mobile portrait HUD: toolbar, carousels, compass dial; cards select on one tap, the ribbon portrait opens details, a double tap opens the city', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  const viewport = page.viewportSize();
  expect(viewport.width).toBe(390); // iPhone 13 Safari viewport is 390x664 (browser chrome included)
  await page.screenshot({ path: testInfo.outputPath('hud-initial.png') });

  // Geometry is asserted at four iPhone sizes in the headless suite (_test_portrait_hud_geometry) and in the 390x844 acceptance spec.
  await expect(frame.getByRole('button', { name: 'Menu', exact: true })).toBeVisible();
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible();
  for (const name of DIRECTIONS) await expect(region.getByRole('button', { name, exact: true })).toHaveCount(0);
  const hero = region.getByRole('button', { name: /^Aldric \W+ \d+$/ });
  const city = region.getByRole('button', { name: /^(?!Manage ).*Capital/ });
  await expect(hero).toHaveCount(1);
  await expect(city).toHaveCount(1);

  // Single tap: select. It must not open details, and the movement dial stays hidden until the compass is used.
  await expect(hero).toHaveAttribute('aria-pressed', 'false');
  await tapControl(page, hero);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');
  for (const name of DIRECTIONS) await expect(region.getByRole('button', { name, exact: true })).toHaveCount(0);
  const compass = frame.getByRole('button', { name: 'Show or hide the movement dial' });
  await expect(compass).toBeVisible();
  await tapControl(page, compass);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  await page.screenshot({ path: testInfo.outputPath('hud-hero-selected.png') });
  await tapControl(page, compass);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(0);

  // Tapping the selected portrait in the ribbon opens Hero/Army Details (the map is replaced).
  await tapControl(page, frame.getByRole('button', { name: 'Hero and army details' }), 1000);
  await expect(compass).toHaveCount(0, { timeout: 10000 });
  await page.screenshot({ path: testInfo.outputPath('hud-hero-details.png') });
  await frame.getByRole('button', { name: 'Done', exact: true }).evaluate(el => el.click());
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 10000 });

  // City: one tap selects it and leaves the map open; a double tap opens City Details.
  await tapControl(page, city, 1000);
  await expect(frame.getByRole('button', { name: /^Manage .*Capital/ })).toHaveCount(1);
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible();
  const card = (await city.first().getAttribute('data-rect')).split(',').map(Number);
  const at = [(card[0] + card[2] / 2) * viewport.width, (card[1] + card[3] / 2) * viewport.height];
  await page.touchscreen.tap(...at);
  await page.waitForTimeout(120);
  await page.touchscreen.tap(...at);
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toHaveCount(0, { timeout: 10000 });
  await page.screenshot({ path: testInfo.outputPath('hud-city-details.png') });
  expect(errors).toEqual([]);
});

test('@fast @mobile the movement dial is optional: the compass reveals it over the map and hides it again', async ({ page, request }) => {
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await tapControl(page, region.getByRole('button', { name: /^Aldric \W+ \d+$/ }));
  const compass = frame.getByRole('button', { name: 'Show or hide the movement dial' });
  const before = await page.screenshot({ clip: { x: 0, y: 150, width: 390, height: 250 } });
  await tapControl(page, compass, 900);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  // Revealing the dial overlays the map: the map area above it is unchanged apart from the movement targets' tiles.
  await tapControl(page, compass, 900);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(0);
  const after = await page.screenshot({ clip: { x: 0, y: 150, width: 390, height: 250 } });
  expect(Buffer.compare(before, after), 'hiding the dial restores the map exactly').toBe(0);
});

test('@fast @mobile XS Crown progress opens by touch and lists the three required relics', async ({page, request}, testInfo) => {
  const { startNewCampaign, tapControl: press } = require('./helpers/menu.cjs');
  await page.setViewportSize({width: 390, height: 844});
  const frame = await openGame(page, request);
  await startNewCampaign(page, frame);
  await press(page, frame, 'Menu');
  await press(page, frame, 'Relics 0/3 · Rivals 1');
  const details = frame.getByRole('region', {name: 'Settlement details'});
  for (const relic of ['Helm of Sovereignty', 'Sword of Dominion', 'Ring of Abundance']) {
    await expect(details).toContainText(relic);
  }
  await expect(details).not.toContainText('Guard Shield');
  for (const [width, height] of [[390,844],[375,667],[430,932]]) {
    await page.setViewportSize({width,height});
    await page.waitForTimeout(500);
    await expect(details).toContainText('Rivals may remain');
    await page.screenshot({path: testInfo.outputPath('crown-' + width + '.png')});
  }
});

// Reads the list as the page has it: asking the game for a new one would hide a list that was not rebuilt (#689).
test('@fast a keyboard keeps its place when a map window closes and after a rival turn', async ({page, request}, testInfo) => {
  test.setTimeout(180000);
  const {controlNames, startNewCampaign} = require('./helpers/menu.cjs');
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.setViewportSize({width: 390, height: 844});
  const frame = await openGame(page, request);
  await startNewCampaign(page, frame);
  const list = frame.locator('#wotlc-visible-controls');
  const inList = () => list.evaluate(region => region.contains(document.activeElement));
  const menu = list.getByRole('button', {name: 'Menu', exact: true});
  for (const key of ['Enter', 'Escape']) {
    if (await menu.count()) {
      await menu.focus();
      await page.keyboard.press('Enter');
    }
    const relics = list.getByRole('button', {name: /^Relics \d/});
    await relics.focus();
    await page.keyboard.press('Enter');
    await expect.poll(() => controlNames(frame), {message: 'only the window can be used'}).toEqual(['Close']);
    await list.getByRole('button', {name: 'Close', exact: true}).focus();
    await page.keyboard.press(key);
    await expect(relics.or(menu), `${key} gives the controls behind it back`).toHaveCount(1);
  }
  if (!await menu.count()) {
    await list.getByRole('button', {name: /^Relics \d/}).focus();
    await page.keyboard.press('Escape');  // the menu itself
  }
  await expect(menu).toHaveCount(1);
  const end = list.getByRole('button', {name: /^End Turn/});
  await end.focus();
  await page.keyboard.press('Enter');
  await expect(list.getByRole('button', {name: 'Continue playing', exact: true})).toHaveCount(1);  // the reminder
  await end.focus();
  await page.keyboard.press('Enter');
  await expect(end, 'no command in the rival turn').toHaveCount(0, {timeout: 30000});
  await expect.poll(async () => (await controlNames(frame)).length, {timeout: 60000}).toBeGreaterThan(0);
  await expect.poll(inList, {message: 'the keyboard is still in the list after the rival turn'}).toBe(true);
  await page.screenshot({path: testInfo.outputPath('after-rival-turn.png')});
  expect(errors).toEqual([]);
});

// "Max" switches itself off: the browser drops the keyboard from a disabled button, so it must go to a usable one (#712).
test('@fast a keyboard stays in the list when the pressed button becomes disabled', async ({page, request}) => {
  const {startNewCampaign, tapControl: press} = require('./helpers/menu.cjs');
  await page.setViewportSize({width: 390, height: 844});
  const frame = await openGame(page, request);
  await startNewCampaign(page, frame);
  await press(page, frame, 'Aldric · 1');
  await press(page, frame, 'Enter City', {wait: 1500});
  await press(page, frame, 'Recruit tab', {wait: 1200});
  const list = frame.locator('#wotlc-visible-controls');
  const max = list.getByRole('button', {name: 'Max Spearmen', exact: true});
  await max.focus();
  await page.keyboard.press('Enter');
  await expect(max).toBeDisabled();
  await expect.poll(() => list.evaluate(region => region.contains(document.activeElement) && !document.activeElement.disabled),
    {message: 'the keyboard is on a button that can be used'}).toBe(true);
});
