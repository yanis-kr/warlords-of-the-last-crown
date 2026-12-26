const { restoreSlot } = require('../helpers/menu.cjs');
// #575 (browser half): the complete Extra Small single-player campaign at the primary profile (iPhone 14, 390x844,
// emulated WebKit; physical-device acceptance stays separate under #463). New Campaign -> the human plays its opening
// (hero selection by real touch, dial movement, End Turn) -> the automatic Orange kingdom plays every one of its turns
// in the browser -> save, reload and Continue Game mid-way -> play on until the campaign ends in victory or defeat.
//
// Watchdogs (never retried, never hidden):
//  - stalled turn: ending the turn, and then reaching the next playable turn, may each take at most
//    TURN_DEADLINE_MS;
//  - unresponsive control: each day one real canvas tap (a hero card, or Menu once no hero is left) must visibly
//    change the screen (strictTap);
//  - unexpected error: any page error or non-driver console error fails the run at the turn it happened.
//
// Long-running and on demand: `npm run test:acceptance:campaign` (see docs/product-acceptance.md).
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { startNewCampaign } = require('../helpers/menu.cjs');
const { openGame } = require('../helpers/portrait.cjs');

const DAY_CAP = Number(process.env.XS_DAY_CAP || 60);
const TURN_DEADLINE_MS = 120000;
// Benign WebGL driver chatter from emulated WebKit; anything else on the console is a defect.
const DRIVER_NOISE = /WebGL|GL_|GPU|swiftshader|ANGLE|Automatic fallback|texImage|GroupMarkerNotSet/i;
const DISMISS = ['Continue', 'Done', 'Close', 'OK', 'Back to Map', 'Back to map', 'Not Now', 'Decide Later'];
// The finished-campaign screen: New Campaign beside a save action, and no title-menu or map controls. The title menu
// (How to Play) never counts, and the ending is confirmed from the saved engine state before the test passes.
const OUTCOME = names => names.includes('New Campaign') && names.some(n => n === 'Save Campaign' || n === 'Replace Save')
  && !names.includes('How to Play') && !names.includes('End Turn') && !names.includes('Continue Game');

test.setTimeout(55 * 60 * 1000);

test('@acceptance @campaign Extra Small campaign from New Campaign to victory or defeat with watchdogs', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844', 'primary profile only');
  const errors = [];
  page.on('pageerror', error => errors.push(`page error: ${error.message}`));
  page.on('console', message => {
    if (message.type() === 'error' && !DRIVER_NOISE.test(message.text())) errors.push(`console error: ${message.text()}`);
  });
  let frame = await openGame(page, request);
  await startNewCampaign(page, frame);
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 90000 });
  let s = { page, frame, region: frame, size: H.sizeOf(page), testInfo, shots: [], errors };
  const names = async () => (await H.visibleControls(s)).map(c => c.name);
  const log = [];

  // Dismiss reports and notices until the human can act again, or the campaign is over. Fails on a stall.
  async function settle(label) {
    const started = Date.now();
    while (Date.now() - started < TURN_DEADLINE_MS) {
      expect(errors, `unexpected error during ${label}`).toEqual([]);
      const controls = await H.visibleControls(s);
      const list = controls.map(c => c.name);
      if (OUTCOME(list)) return 'outcome';
      const endTurn = controls.find(c => c.name === 'End Turn');
      const dismiss = DISMISS.find(name => controls.some(c => c.name === name && !c.disabled));
      if (dismiss && !(endTurn && !endTurn.disabled && dismiss === 'Close')) {
        await H.press(s, dismiss, { wait: 900 });
        continue;
      }
      if (endTurn && !endTurn.disabled) return 'turn';
      await page.waitForTimeout(500);
    }
    await H.shot(s, `v013-xs-stall-${label}`);
    throw new Error(`Watchdog: no playable turn ${TURN_DEADLINE_MS / 1000}s after ${label}; visible: ${JSON.stringify(await names())}`);
  }

  // End the turn and wait until it has really ended (the day report or the outcome replaces the map). While the computer
  // plays, the old turn's End Turn button is still exposed, so an enabled End Turn alone does not mean a new turn.
  async function endTurn(day) {
    await H.press(s, 'End Turn', { wait: 900 });
    let confirmed = false;
    const started = Date.now();
    while (Date.now() - started < TURN_DEADLINE_MS) {
      expect(errors, `unexpected error while ending day ${day}`).toEqual([]);
      const list = await names();
      if (list.length && !list.includes('End Turn')) return;
      if (!confirmed && list.includes('Continue playing')) { // unfinished-actions warning
        await H.press(s, 'End Turn', { wait: 900 });
        confirmed = true;
        continue;
      }
      await page.waitForTimeout(250);
    }
    await H.shot(s, `v013-xs-stall-end-day-${day}`);
    throw new Error(`Watchdog: day ${day} did not end within ${TURN_DEADLINE_MS / 1000}s; visible: ${JSON.stringify(await names())}`);
  }

  // One real touch per day, on the first hero card if there is one: the screen must respond or the run fails.
  async function touchHero(day) {
    const regions = await H.touchRegions(s);
    // Hero cards are named "<hero> · <level>", with " !" while a level-up choice is pending.
    const card = regions.find(c => / · \d+( !)?$/.test(c.name || '') && !/Capital|scroll/.test(c.name) && !c.disabled);
    if (card) {
      await H.strictTap(s, [card.x + card.w / 2, card.y + card.h / 2], `hero card on day ${day}`, { minChange: 150 });
      return 'hero';
    }
    // No hero left (for example after losing a battle): the watchdog still needs one real touch, so open and close the
    // menu drawer by touch.
    const menu = regions.find(c => c.name === 'Menu' && !c.disabled);
    if (!menu) {
      await H.shot(s, `v013-xs-no-touch-day-${day}`);
      throw new Error(`Watchdog: nothing touchable on day ${day}; regions: ${JSON.stringify(regions)}; controls: ${JSON.stringify(await names())}`);
    }
    await H.strictTap(s, [menu.x + menu.w / 2, menu.y + menu.h / 2], `Menu on day ${day}`, { minChange: 150 });
    if ((await names()).includes('Close')) await H.press(s, 'Close', { wait: 700 });
    return 'menu';
  }

  // A small, legal opening move: the first enabled dial direction, read from the game's own controls.
  async function stepHero() {
    if (!(await names()).includes('Show or hide the movement dial')) return false;
    await H.press(s, 'Show or hide the movement dial', { wait: 700 });
    const direction = (await H.visibleControls(s)).find(c => /^Move (East|South|South East|North East)$/.test(c.name) && !c.disabled);
    if (direction) await H.press(s, direction.name, { wait: 1500 });
    if ((await names()).includes('Show or hide the movement dial')) await H.press(s, 'Show or hide the movement dial', { wait: 500 });
    return Boolean(direction);
  }

  await H.shot(s, 'v013-xs-day-01');
  let outcome = null;
  let resumed = false;
  for (let day = 1; day <= DAY_CAP && !outcome; day++) {
    if ((await settle(`day ${day} start`)) === 'outcome') { outcome = day; break; }
    const touched = await touchHero(day);
    const moved = day <= 6 && touched === 'hero' ? await stepHero() : false;
    if ((await settle(`day ${day} actions`)) === 'outcome') { outcome = day; break; }
    if (day === 8 && !resumed) {
      // Save, reload the page and resume: the campaign must continue from the saved state.
      const saved = await H.authoritative({ ...s, region: frame });
      const before = saved.day;
      await page.reload();
      // The game iframe locator re-resolves after the reload; wait for the loader to finish before using the menu.
      frame = page.frameLocator('iframe[title="Game"]');
      await expect(frame.locator('#status')).toBeHidden({ timeout: 90000 });
      await page.waitForTimeout(3000);
      s = { ...s, frame, region: frame };
      await expect.poll(async () => (await names()).includes('Continue Game'), { timeout: 90000 }).toBe(true);
      await restoreSlot(page, frame);
      await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 60000 });
      const after = await H.authoritative({ ...s, region: frame });
      expect(after.day, 'Continue Game resumes the saved day').toBe(before);
      resumed = true;
      log.push({ day, event: 'saved, reloaded and resumed', savedDay: before });
    }
    await endTurn(day);
    log.push({ day, touched, moved });
    if (day % 10 === 0) await H.shot(s, `v013-xs-day-${String(day).padStart(2, '0')}`);
  }
  if (!outcome) outcome = (await settle('final turn')) === 'outcome' ? DAY_CAP : null;
  await H.shot(s, 'v013-xs-outcome');
  let engineOutcome = null;
  if (outcome) {
    // Confirm the ending from the engine: save the finished campaign and decode the browser's save.
    const before = await H.readSave(frame);
    const saveName = (await names()).find(n => n === 'Save Campaign' || n === 'Replace Save');
    await H.press(s, saveName, { wait: 1500 });
    if (saveName === "Replace Save") await H.press(s, saveName, { wait: 1500 });
    await expect.poll(async () => { const now = await H.readSave(frame); return Boolean(now) && (!before || now.stamp !== before.stamp); },
      { timeout: 15000, message: 'the finished campaign was not saved' }).toBe(true);
    engineOutcome = (await H.readSave(frame)).state.campaign.campaign_outcome;
  }
  const touchedDays = log.filter(entry => entry.touched).length;
  const movedDays = log.filter(entry => entry.moved).length;
  await testInfo.attach('xs-campaign-log.json', { body: JSON.stringify({ outcome, engineOutcome, resumed, touchedDays, movedDays, log }, null, 2),
    contentType: 'application/json' });
  expect(resumed, 'the run saved, reloaded and resumed the campaign').toBe(true);
  expect(log[0] && log[0].touched, 'the day-1 hero card responded to a real touch').toBe('hero');
  expect(touchedDays, 'the touch watchdog made a real touch on every day played').toBe(log.filter(entry => !entry.event).length);
  expect(movedDays, 'the hero moved with the dial during the opening').toBeGreaterThanOrEqual(1);
  expect(outcome, `the campaign ended in victory or defeat within ${DAY_CAP} days`).not.toBeNull();
  expect(engineOutcome, 'the saved engine state records a finished campaign').toBeGreaterThan(0);
  expect(errors).toEqual([]);
});
