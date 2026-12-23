// The Guided Tutorial on every kind of screen (TAD v0.15 section 6). Emulated browsers, not physical devices.
const { test, expect } = require('@playwright/test');
const { openGame } = require('../helpers/portrait.cjs');
const { tapControl } = require('../helpers/menu.cjs');
const { waitForStep, walkLesson } = require('../helpers/lesson.cjs');

// Without a GPU, Chromium draws a few frames per second and would need ten minutes for the whole lesson. It plays the map
// and the battle; tests/guided_ui_acceptance.gd plays the whole lesson at a desktop's size.
test('@lesson the Guided Tutorial is playable on this screen', async ({ page, request, hasTouch, browserName }, testInfo) => {
  const until = browserName === 'chromium' ? 3 : 0;
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const mouse = !hasTouch;
  const frame = await openGame(page, request);
  await tapControl(page, frame, 'How to Play', { mouse });
  await tapControl(page, frame, 'Guided Tutorial', { mouse });
  await waitForStep(frame, 1, 'the lesson opens on its first step');
  await walkLesson(page, frame, { mouse, until, onStep: async number => testInfo.attach(`lesson-${number || 'end'}.png`, {
    body: await page.screenshot({ path: testInfo.outputPath(`lesson-${number || 'end'}.png`), scale: 'css' }), contentType: 'image/png' }) });
  await tapControl(page, frame, until ? 'Exit tutorial' : 'Finish', { mouse });
  await tapControl(page, frame, 'New Campaign', { mouse });
  expect(errors).toEqual([]);
});
