// The menu blocks the game behind it (#688, TAD v0.15 sections 9.4 and 9.5): the same check on every emulated screen.
const { expect } = require('./test.cjs');
const { openGame } = require('./portrait.cjs');
const { closeFirstTip, controlNames, controlBox, tapControl } = require('./menu.cjs');
const { drag: fingerDrag } = require('../acceptance/helpers.cjs');

async function checkMenu(page, request, { mouse, testInfo }) {
  const frame = await openGame(page, request);
  const press = (name, wait = 1200) => tapControl(page, frame, name, { mouse, wait });
  const tap = async (x, y) => { await (mouse ? page.mouse.click(x, y) : page.touchscreen.tap(x, y)); await page.waitForTimeout(900); };
  const map = async () => {
    await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
    return frame.locator('#wotlc-visible-controls').getAttribute('data-map-camera');
  };
  const drag = async (from, to) => {
    if (mouse) {
      await page.mouse.move(...from);
      await page.mouse.down();
      await page.mouse.move(...to, { steps: 6 });
      await page.mouse.up();
    } else {
      await fingerDrag(page, from, to);
    }
    await page.waitForTimeout(900);
  };
  const closed = () => expect.poll(() => controlNames(frame), { timeout: 15000 }).toContain('End Turn');

  await press('New Campaign');
  await press('Start Campaign', 1500);
  await press('Skip Introduction', 400);
  await press('OK', 2500);
  await closeFirstTip(page, frame, { mouse });
  await press('Aldric · 1');
  const before = await map();
  const box = await page.locator('iframe[title="Game"]').boundingBox();
  const outside = [box.x + box.width * 0.6, box.y + box.height - 40];

  await press('Menu');
  const names = await controlNames(frame);
  expect(names, 'the menu is in the accessibility list').toEqual(expect.arrayContaining(['Resume', 'Save Campaign', 'Load Campaign', 'Settings', 'Game Guide', 'My Kingdom', 'World', 'Journal', 'Main Menu', 'Skip for Now']));
  for (const hidden of ['End Turn', 'Menu', 'Aldric · 1', 'Enter City']) expect(names, `${hidden} is behind the menu`).not.toContain(hidden);
  await testInfo.attach('menu.png', { body: await page.screenshot({ path: testInfo.outputPath('menu.png'), scale: 'css' }), contentType: 'image/png' });
  let end = 0;
  for (const name of names) {
    const place = await controlBox(page, frame, name);
    expect(place.x, name).toBeGreaterThanOrEqual(box.x);
    expect(place.x + place.w, name).toBeLessThanOrEqual(box.x + box.width);
    end = Math.max(end, place.y + place.h);
  }
  expect(end, 'the last command is on the screen').toBeLessThan(outside[1] - 5);

  await tap(...outside);
  await closed();
  expect(await map(), 'the tap that closes the menu does nothing else').toBe(before);

  await press('Menu');
  await drag(outside, [outside[0] - 80, outside[1] - 10]);
  await closed();
  expect(await map(), 'nor does a drag').toBe(before);

  // A keyboard or a screen reader works in the list: Escape closes the menu and the focus goes back to its button.
  await press('Menu');
  await frame.locator('#wotlc-visible-controls button[aria-label="Resume"]').focus();
  await page.keyboard.press('Escape');
  await closed();
  await expect.poll(() => frame.locator('body').evaluate(() => document.activeElement?.getAttribute('aria-label'))).toBe('Menu');
  expect(await map()).toBe(before);

  await press('Menu');
  await press('Settings', 1500);
  expect(await controlNames(frame)).toContain('Music: Off');
  await press('Back');
  await closed();
  expect(await map(), 'Settings leads back to the same map').toBe(before);

  await press('Menu');
  await press('Journal', 1500);
  await press('Back');
  await closed();
  expect(await controlNames(frame), 'a used command leaves no menu behind').not.toContain('Resume');
}

module.exports = { checkMenu };
