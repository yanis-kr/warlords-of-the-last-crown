// Product acceptance of the Guided Tutorial (TAD v0.15 section 6) at every iPhone portrait size: Next alone finishes it by
// showing the game's own controls. Doing the steps by hand, leaving and resuming are in ../guided-lesson.spec.cjs.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');
const { openGame } = require('../helpers/portrait.cjs');
const { tapControl } = require('../helpers/menu.cjs');
const { waitForStep, walkLesson, openGuidedTutorial } = require('../helpers/lesson.cjs');

test('@acceptance tutorial: Next alone finishes the Guided Tutorial', async ({ page, request }, testInfo) => {
  test.setTimeout(420000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  const frame = await openGame(page, request);
  const s = { page, frame, size: H.sizeOf(page), testInfo, shots: [] };
  const step = async (title, body) => {
    try {
      await test.step(title, body);
      record(s, title, 'pass');
    } catch (error) {
      record(s, title, 'fail', String(error.message).split('\n')[0]);
      throw error;
    }
  };
  await step('open the Guided Tutorial from How to Play', async () => {
    await openGuidedTutorial(page, frame);
    await waitForStep(frame, 1, 'the lesson opens on its first step');
  });
  await step('press Next until the lesson is complete', () =>
    walkLesson(page, frame, { onStep: number => H.shot(s, `30-lesson-${number || 'end'}`) }));
  await step('Finish leads back to the menu', async () => {
    await tapControl(page, frame, 'Finish');
    await tapControl(page, frame, 'New Campaign');
  });
  expect(errors).toEqual([]);
});
