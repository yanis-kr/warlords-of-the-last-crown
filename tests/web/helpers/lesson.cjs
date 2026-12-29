// The Guided Tutorial (TAD v0.15 section 6), driven by real taps on its card and on the game's own controls.
const { expect } = require('@playwright/test');
const { tapControl, openGuidedTutorial } = require('./menu.cjs');

const cardText = async frame => {
  await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  return frame.locator('#wotlc-visible-controls [aria-label="Settlement details"] p').allTextContents();
};

// "Step 3 of 10 · Battle" -> 3; 0 once the lesson is complete.
function stepOf(lines) {
  if (lines.includes('Lesson complete')) return 0;
  const line = lines.find(text => /^Step \d+ of \d+ /.test(text));
  return line ? Number(line.split(' ')[1]) : null;
}

const stepNumber = async frame => stepOf(await cardText(frame));

const waitForStep = (frame, number, message) =>
  expect.poll(() => stepNumber(frame), { timeout: 60000, message }).toBe(number);

// Next only, to this step (0 is the end). Every press must change what the card asks for; a press without effect fails.
// Only the instruction counts: a battle report changes its own text while it plays, so a change there proves nothing.
async function walkLesson(page, frame, { mouse = false, until = 0, onStep = async () => {} } = {}) {
  let last = null;
  for (let press = 1; press <= 125; press += 1) {
    const lines = await cardText(frame);
    const number = stepOf(lines);
    if (number !== last) await onStep(number);
    if (number === until || number === 0) return press - 1;
    const title = lines.findIndex(text => /^Step \d+ of \d+ /.test(text));
    // A step that has just begun first says what the last one achieved.
    const before = lines[title + (last !== null && number !== last ? 2 : 1)];
    expect(before, 'the card says what to do').toBeTruthy();
    last = number;
    await tapControl(page, frame, 'Next', { mouse, wait: 500 });
    await expect.poll(async () => !(await cardText(frame)).includes(before),
      { timeout: 60000, message: `press ${press} did nothing; the card said ${before}` }).toBe(true);
  }
  throw new Error('125 presses of Next did not finish the lesson');
}

module.exports = { cardText, stepNumber, waitForStep, walkLesson, openGuidedTutorial };
