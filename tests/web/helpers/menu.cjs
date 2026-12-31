// The start screens (TAD v0.14): real taps on named controls, at the rectangles the game publishes for them.
const { expect } = require('./test.cjs');

const controlNames = frame => frame.locator('#wotlc-visible-controls button').evaluateAll(
  buttons => buttons.map(b => b.getAttribute('aria-label')));

// { x, y, w, h } in page pixels of the control with this exact name; waits until it is on screen, enabled and no longer
// moving: on a slow runner the first rectangle can be published while the screen is still being laid out.
async function controlBox(page, frame, name, timeout = 40000) {
  let found = null;
  let last = null;
  await expect.poll(async () => {
    await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects && window.wotlcRefreshTouchRects());
    await page.waitForTimeout(250);
    found = await frame.locator('#wotlc-visible-controls button[data-rect]').evaluateAll((buttons, wanted) => {
      const match = buttons.find(b => b.getAttribute('aria-label') === wanted && !b.disabled);
      return match ? match.getAttribute('data-rect').split(',').map(Number) : null;
    }, name);
    const settled = found !== null && found[2] > 0 && String(found) === String(last);
    last = found;
    return settled;
  }, { timeout, message: `"${name}" never became available` }).toBe(true);
  const box = await page.locator('iframe[title="Game"]').boundingBox();
  const [x, y, w, h] = found;
  return { x: box.x + x * box.width, y: box.y + y * box.height, w: w * box.width, h: h * box.height };
}

async function tapControl(page, frame, name, { wait = 900, mouse = false } = {}) {
  const { x, y, w, h } = await controlBox(page, frame, name);
  await (mouse ? page.mouse.click(x + w / 2, y + h / 2) : page.touchscreen.tap(x + w / 2, y + h / 2));
  await page.waitForTimeout(wait);
}

// A new campaign opens with a Tip of the day (#889). Hiding it leaves later reports without one, as these specs expect.
async function closeFirstTip(page, frame, options = {}) {
  await tapControl(page, frame, 'Hide tips', { ...options, wait: 500 });
  expect(await controlNames(frame), 'hiding the tips leaves only Continue').toEqual(['Continue']);
  await tapControl(page, frame, 'Continue', options);
}

// Out of the story before a campaign (#927): Skip asks whether it shall open the next campaign too.
async function skipStory(page, frame, options = {}) {
  await tapControl(page, frame, 'Skip Introduction', { ...options, wait: 400 });
  await tapControl(page, frame, 'OK', options);
}

// New Campaign with the choices shown (Blue, Normal, the player first on a fresh device) -> the first turn.
async function startNewCampaign(page, frame, choices = []) {
  await tapControl(page, frame, 'New Campaign');
  for (const choice of choices) await tapControl(page, frame, choice, { wait: 400 });
  await tapControl(page, frame, 'Start Campaign', { wait: 1500 });
  await skipStory(page, frame, { wait: 1500 });
  await closeFirstTip(page, frame);
}

// The suspended configurations (shared-device Small map and larger ones) are kept for older saves. No player-facing
// screen leads to them, so their specs open the retained setup directly.
async function startRetainedCampaign(page, frame, name = 'New Small Campaign') {
  await expect.poll(() => controlNames(frame), { timeout: 40000 }).toContain('New Campaign');
  await frame.locator('body').evaluate(() => window.wotlcOpenAdvancedSetup());
  await tapControl(page, frame, name, { wait: 1500 });
  await skipStory(page, frame, { wait: 500 });
  await closeFirstTip(page, frame, { wait: 500 });
}

async function openGuidedTutorial(page, frame) {
  await tapControl(page, frame, 'How to Play');
  await tapControl(page, frame, 'Guided Tutorial', { wait: 1000 });
}

// Save Campaign asks for a slot, and a filled slot asks once more.
async function chooseSaveSlot(page, frame, slot = 1, wait = 1200) {
  const row = () => controlNames(frame).then(names => names.find(n => n.startsWith(`Slot ${slot} · `)));
  await expect.poll(row, { timeout: 15000 }).toBeTruthy();
  const name = await row();
  await tapControl(page, frame, name, { wait: name.endsWith('Empty') ? wait : 600 });
  if (!name.endsWith('Empty')) await tapControl(page, frame, 'Replace Save', { wait });
}

async function restoreSlot(page, frame, type = 'Slot 1') {
  await tapControl(page, frame, 'Continue Game', { wait: 1500 });
  const row = () => controlNames(frame).then(names => names.find(n => n.startsWith(type + ' · ')));
  await expect.poll(row, { timeout: 15000 }).toBeTruthy();
  await tapControl(page, frame, await row(), { wait: 2000 });
  if ((await controlNames(frame)).includes('Yes')) await tapControl(page, frame, 'Yes', { wait: 2000 });
}

module.exports = { closeFirstTip, skipStory, chooseSaveSlot, restoreSlot, controlNames, controlBox, tapControl, startNewCampaign, startRetainedCampaign, openGuidedTutorial };
