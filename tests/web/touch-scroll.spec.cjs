// A finger scrolls a page wherever the drag starts (#719): on the text of a guide topic, and on a button of a list.
const { test, expect } = require('./helpers/test.cjs');
const H = require('./acceptance/helpers.cjs');
const { controlBox, controlNames, tapControl } = require('./helpers/menu.cjs');

test('@fast a drag on the text scrolls the guide, and a drag on a button does not press it', async ({ page, request }, testInfo) => {
  test.setTimeout(120000);
  if (!process.env.WARLORDS_WEB_URL) await request.get('/deploy');
  await page.goto(process.env.WARLORDS_WEB_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  await expect.poll(() => controlNames(frame), { timeout: 40000 }).toContain('How to Play');
  const { width, height } = page.viewportSize();
  const text = { x: 40, y: Math.round(height * 0.3), width: width - 80, height: Math.round(height * 0.45), };
  const picture = async name => page.screenshot({ clip: text, path: testInfo.outputPath(`${name}.png`) });
  const drag = async (x, y, distance) => {
    const steps = [['touchstart', [[1, x, y]], 20]];
    for (let i = 1; i <= 10; i++) steps.push(['touchmove', [[1, x, y - (distance * i) / 10]], 20]);
    // The finger rests before it lifts: no glide, whose length depends on how fast the computer is.
    for (let i = 0; i < 4; i++) steps.push(['touchmove', [[1, x, y - distance]], 100]);
    steps.push(['touchend', [[1, x, y - distance]], 20]);
    await H.gesture(page, steps);
    await page.waitForTimeout(1500);
  };

  await tapControl(page, frame, 'How to Play');
  await tapControl(page, frame, 'Game Guide');
  const button = await controlBox(page, frame, 'Your turn');
  await drag(button.x + button.w / 2, button.y + button.h / 2, 60);
  expect(await controlNames(frame), 'a drag on a topic opens nothing').toContain('Your turn');

  await tapControl(page, frame, 'Fighting');
  const top = await picture('guide-top');
  expect((await picture('guide-still')).equals(top), 'the page stands still without a finger').toBe(true);
  await drag(width / 2, height * 0.7, 250);
  const lower = await picture('guide-lower');
  expect(lower.equals(top), 'a drag on the text moves the page').toBe(false);
  await drag(width / 2, height * 0.4, -400);
  expect((await picture('guide-back')).equals(top), 'dragging back returns to the start').toBe(true);
});
