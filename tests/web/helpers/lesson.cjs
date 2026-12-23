// The Guided Tutorial (TAD v0.15 section 6), driven by real taps on its card and on the game's own controls.
const { expect } = require('@playwright/test');
const { tapControl, openGuidedTutorial } = require('./menu.cjs');

const cardText = async frame => {
  await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  return frame.locator('#wotlc-visible-controls [aria-label="Settlement details"] p').allTextContents();
};

// "Step 3 of 10 · Battle" -> 3; 0 once the lesson is complete.
async function stepNumber(frame) {
  const lines = await cardText(frame);
  if (lines.includes('Lesson complete')) return 0;
  const line = lines.find(text => /^Step \d+ of \d+ /.test(text));
  return line ? Number(line.split(' ')[1]) : null;
}

const waitForStep = (frame, number, message) =>
  expect.poll(() => stepNumber(frame), { timeout: 60000, message }).toBe(number);

// Next only, to this step (0 is the end). Every press must change what the screen says; a press without effect fails.
async function walkLesson(page, frame, { mouse = false, until = 0, onStep = async () => {} } = {}) {
  let last = null;
  for (let press = 1; press <= 52; press += 1) {
    const number = await stepNumber(frame);
    if (number !== last) await onStep(number);
    last = number;
    if (number === until || number === 0) return press - 1;
    const before = String(await cardText(frame));
    await tapControl(page, frame, 'Next', { mouse, wait: 500 });
    await expect.poll(async () => String(await cardText(frame)) !== before,
      { timeout: 60000, message: `press ${press} did nothing; the card said ${before}` }).toBe(true);
  }
  throw new Error('52 presses of Next did not finish the lesson');
}

module.exports = { cardText, stepNumber, waitForStep, walkLesson, openGuidedTutorial };
