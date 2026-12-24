const { test, expect } = require('./helpers/test.cjs');
const { openGame } = require('./helpers/portrait.cjs');
const { tapControl } = require('./helpers/menu.cjs');
const { cardText, waitForStep, walkLesson, openGuidedTutorial } = require('./helpers/lesson.cjs');

test.setTimeout(300000);

async function openLesson(page, request) {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  const frame = await openGame(page, request);
  await openGuidedTutorial(page, frame);
  await waitForStep(frame, 1, 'the lesson opens on its first step');
  return { frame, errors };
}

test('@extended @tutorial portrait Guided Tutorial: played with the real controls, left, resumed and restarted', async ({ page, request }, testInfo) => {
  const { frame, errors } = await openLesson(page, request);
  const says = (text, message) => expect.poll(async () => (await cardText(frame)).join(' '), { timeout: 30000, message }).toContain(text);
  const tapSquare = async (x, y) => {
    await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
    const view = (await frame.locator('#wotlc-visible-controls').getAttribute('data-map-camera')).split(',').map(Number);
    const { width, height } = page.viewportSize();
    await page.touchscreen.tap((view[0] + (x + 0.5) * view[2]) * width, view[1] * height + (y + 0.5) * view[2] * width);
    await page.waitForTimeout(900);
  };
  // The first step without Next: the hero, the chest twice, then the question about the reward.
  await tapSquare(7, 12);
  await says('Tap it to see the way', 'the card follows the player');
  await tapSquare(7, 10);
  await says('Tap the chest again', 'the first tap shows the way');
  await tapSquare(7, 10);
  await tapControl(page, frame, 'Take 150 gold');
  await waitForStep(frame, 2, 'the step ends when the player has done it');
  await testInfo.attach('guided-step-2.png', { body: await page.screenshot(), contentType: 'image/png' });

  await tapControl(page, frame, 'Exit tutorial');
  await openGuidedTutorial(page, frame);
  await waitForStep(frame, 2, 'the lesson goes on where it was left');
  await tapControl(page, frame, 'Restart tutorial');
  await waitForStep(frame, 1, 'Restart begins again');
  await tapControl(page, frame, 'Exit tutorial');
  await tapControl(page, frame, 'New Campaign');
  expect(errors).toEqual([]);
});

test('@extended @tutorial @combat @movement @reports portrait Guided Tutorial: Next alone leads to the end', async ({ page, request }, testInfo) => {
  test.setTimeout(540000);  // 81 presses since #741, about 3.5 seconds each; it was 300 seconds for 44
  const { frame, errors } = await openLesson(page, request);
  await walkLesson(page, frame, { onStep: async number =>
    testInfo.attach(`guided-step-${number || 'end'}.png`, { body: await page.screenshot({ path: testInfo.outputPath(`step-${number || 'end'}.png`) }), contentType: 'image/png' }) });
  await tapControl(page, frame, 'Finish');
  await tapControl(page, frame, 'New Campaign');
  expect(errors).toEqual([]);
});
