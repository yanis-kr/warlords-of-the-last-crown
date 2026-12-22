// #575 (browser half): the complete Extra Small single-player campaign at the primary profile (iPhone 14, 390x844,
// emulated WebKit; physical-device acceptance stays separate under #463). New Campaign -> the human plays its opening
// (hero selection by real touch, dial movement, End Turn) -> the automatic Orange kingdom plays every one of its turns
// in the browser -> save, reload and Continue Campaign mid-way -> play on until the campaign ends in victory or defeat.
//
// Watchdogs (never retried, never hidden):
//  - stalled turn: from End Turn to the next playable turn may take at most TURN_DEADLINE_MS;
//  - unresponsive control: each day one real canvas tap on the hero card must visibly change the screen (strictTap);
//  - unexpected error: any page error or non-driver console error fails the run at the turn it happened.
//
// Long-running and on demand: `npm run test:acceptance:campaign` (see docs/product-acceptance.md).
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { openGame } = require('../helpers/portrait.cjs');

const DAY_CAP = Number(process.env.XS_DAY_CAP || 60);
const TURN_DEADLINE_MS = 120000;
// Benign WebGL driver chatter from emulated WebKit; anything else on the console is a defect.
const DRIVER_NOISE = /WebGL|GL_|GPU|swiftshader|ANGLE|Automatic fallback|texImage|GroupMarkerNotSet/i;
const DISMISS = ['Continue', 'Done', 'Close', 'OK', 'Back to Map'];
const OUTCOME = names => names.includes('Hero Histories') || (names.includes('New Campaign') && !names.includes('End Turn')
  && !names.includes('Continue Campaign'));

test.setTimeout(55 * 60 * 1000);

test('@acceptance @campaign Extra Small campaign from New Campaign to victory or defeat with watchdogs', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844', 'primary profile only');
  const errors = [];
  page.on('pageerror', error => errors.push(`page error: ${error.message}`));
  page.on('console', message => {
    if (message.type() === 'error' && !DRIVER_NOISE.test(message.text())) errors.push(`console error: ${message.text()}`);
  });
  let frame = await openGame(page, request);
  await H.centeredTap(page, [195, 323], 2500); // New Campaign starts at once (no setup screens)
  await H.centeredTap(page, [260, 403], 3000); // Skip Introduction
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

  // One real touch per day on the first hero card: the screen must respond (selection frame, ribbon) or the run fails.
  async function touchHero(day) {
    const regions = await H.touchRegions(s);
    const card = regions.find(c => /^(Warlord|Warden|Ranger) \d+ · \d+$/.test(c.name || '') && !c.disabled);
    if (!card) return false;
    await H.strictTap(s, [card.x + card.w / 2, card.y + card.h / 2], `hero card on day ${day}`, { minChange: 150 });
    return true;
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
    const moved = day <= 6 && touched ? await stepHero() : false;
    if ((await settle(`day ${day} actions`)) === 'outcome') { outcome = day; break; }
    if (day === 8 && !resumed) {
      // Save, reload the page and resume: the campaign must continue from the saved state.
      const saved = await H.authoritative({ ...s, region: frame });
      const before = saved.day;
      await page.reload();
      frame = await (async () => {
        await page.waitForTimeout(4000);
        for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) return f;
        return page.mainFrame();
      })();
      s = { ...s, frame, region: frame };
      await expect.poll(async () => (await names()).includes('Continue Campaign'), { timeout: 90000 }).toBe(true);
      await H.press(s, 'Continue Campaign', { wait: 3000 });
      await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 60000 });
      const after = await H.authoritative({ ...s, region: frame });
      expect(after.day, 'Continue Campaign resumes the saved day').toBe(before);
      resumed = true;
      log.push({ day, event: 'saved, reloaded and resumed', savedDay: before });
    }
    await H.press(s, 'End Turn', { wait: 900 });
    if ((await names()).includes('Continue playing')) await H.press(s, 'End Turn', { wait: 900 }); // unfinished-actions warning
    log.push({ day, touched, moved });
    if (day % 10 === 0) await H.shot(s, `v013-xs-day-${String(day).padStart(2, '0')}`);
  }
  if (!outcome) outcome = (await settle('final turn')) === 'outcome' ? DAY_CAP : null;
  await H.shot(s, 'v013-xs-outcome');
  await testInfo.attach('xs-campaign-log.json', { body: JSON.stringify({ outcome, resumed, log }, null, 2), contentType: 'application/json' });
  expect(resumed, 'the run saved, reloaded and resumed the campaign').toBe(true);
  expect(outcome, `the campaign ended in victory or defeat within ${DAY_CAP} days`).not.toBeNull();
  expect(errors).toEqual([]);
});
