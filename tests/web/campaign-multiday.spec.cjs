const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent, readConfirmedSave, screenText } = require('./helpers/campaign-fixture.cjs');

// #298/#237: a deterministic two-human campaign played through ordinary visible controls for a
// full week. State is asserted from the browser-confirmed handoff saves, which are the game's own
// authoritative persistence, not from pixels. No retries mask canvas startup or gameplay failures.
// Covers: movement, daily income, production countdown/restock, tavern refresh, handoff and the
// week boundary. Recruitment/transfer and battle acknowledgment are covered by other specs; the
// canvas-only Actions/End Turn/dialog taps use fixed coordinates in this 844x390 landscape profile.
const fixturePath = path.resolve(__dirname, '../../build/test-fixtures/queue-navigation.save');
const viewport = { width: 390, height: 664 };
test.use({ viewport });
test.setTimeout(240000);

async function tap(page, box, x, y) {
  // Godot derives the hovered control from motion events: hover, let a frame render, then press.
  await page.mouse.move(box.x + x, box.y + y);
  await page.waitForTimeout(250);
  await page.mouse.down();
  await page.waitForTimeout(80);
  await page.mouse.up();
}

const turnKey = save => `${save.campaign.day}.${save.campaign.player}.${save.awaiting_handoff}`;

// The Unfinished actions dialog and the concealed handoff are canvas-drawn and unmirrored. Both
// draw dark button fills at fixed positions that the map and background never do: the dialog's
// "Continue playing" button covers (500,248), the handoff's "Replace Save" button covers (520,200).
async function darkFillAt(page, box, x, y) {
  const png = await page.screenshot({ clip: { x: box.x + x, y: box.y + y, width: 1, height: 1 }, scale: 'css' });
  const [green, blue] = await page.evaluate(async encoded => {
    const image = new Image(); image.src = `data:image/png;base64,${encoded}`; await image.decode();
    const canvas = document.createElement('canvas'); canvas.width = 1; canvas.height = 1;
    const context = canvas.getContext('2d'); context.drawImage(image, 0, 0);
    const data = context.getImageData(0, 0, 1, 1).data;
    return [data[1], data[2]];
  }, png.toString('base64'));
  return green < 36 && blue < 45;
}
const captionText = (page, box, x, y, width, height) =>
  screenText(page, { x: box.x + x, y: box.y + y, width, height });
// Caption text AND the button fill must both be present, so a dark frame or fade never matches.
const warningVisible = async (page, box) => await darkFillAt(page, box, 500, 248)
  && await captionText(page, box, 355, 88, 135, 22) > 60;
const handoffVisible = async (page, box) => !(await warningVisible(page, box))
  && await darkFillAt(page, box, 520, 200) && await captionText(page, box, 306, 140, 232, 40) > 150;

async function waitForHandoffSave(frame, previousKey) {
  let save;
  await expect.poll(async () => {
    save = await readConfirmedSave(frame);
    return save.awaiting_handoff && turnKey(save) !== previousKey;
  }, { timeout: 15000, intervals: [250] }).toBeTruthy();
  return save;
}

test('@extended @turn @save two humans play a full week with authoritative state at every handoff', async ({ page, request }, testInfo) => {
  const fixtureBytes = fs.readFileSync(fixturePath);
  const failedRequests = [];
  page.on('requestfailed', req => failedRequests.push(req.url()));
  const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo });
  const region = frame.getByRole('region', { name: 'Adventure map' });
  const box = await frame.locator('#canvas').boundingBox();

  const baseline = await readConfirmedSave(frame);
  expect(baseline.awaiting_handoff).toBe(false);
  expect(baseline.campaign.day).toBe(1);
  expect(baseline.campaign.player).toBe(1);
  const startTile = baseline.campaign.factions['1'].armies['1'].tile;
  expect(startTile).toEqual({ x: 4, y: 4 });
  const goldBefore = baseline.campaign.factions['1'].gold;

  // Player 1 moves their selected hero army one tile north-east through the visible control.
  await region.getByRole('button', { name: 'Warlord 1 · 1' }).focus();
  await page.keyboard.press('Enter');
  const northEast = region.getByRole('button', { name: 'Move North East', exact: true });
  await northEast.focus();
  await page.keyboard.press('Enter');

  const trail = [];
  let previous = turnKey(baseline);
  for (let turn = 0; turn < 14; turn++) {
    await tap(page, box, 796, 36); // End Turn
    // Unfinished actions raise a warning that the player confirms; the turn then ends at the
    // concealed handoff screen. Each branch requires both caption text and the button fill.
    let warned = false;
    let warnings = 0;
    await expect.poll(async () => {
      if (await warningVisible(page, box)) {
        if (!warned) { warned = true; warnings++; await tap(page, box, 423, 292); } // Confirm End Turn
        return false;
      }
      return handoffVisible(page, box);
    }, { timeout: 20000, intervals: [300] }).toBeTruthy();
    await tap(page, box, 470, 200); // Replace Save: the player's explicit handoff save
    const save = await waitForHandoffSave(frame, previous);
    previous = turnKey(save);
    trail.push({
      day: save.campaign.day, player: save.campaign.player,
      gold1: save.campaign.factions['1'].gold, gold2: save.campaign.factions['2'].gold,
      army1: save.campaign.factions['1'].armies['1'].tile,
      army3: save.campaign.factions['1'].armies['3'].tile,
      spearmen: save.campaign.factions['1'].capital.garrison.spearmen,
      production: save.campaign.factions['1'].capital.production,
      tavern: save.campaign.factions['1'].tavern.generation,
      army2: save.campaign.factions['2'].armies['2'].tile,
      warned: warnings,
    });
    await tap(page, box, 356, 200); // Ready
    // The mandatory daily report holds focus on Continue: activate it exactly once.
    await page.waitForTimeout(600);
    await page.keyboard.press('Enter');
    await expect(northEast).toBeVisible({ timeout: 15000 });
  }
  await testInfo.attach('week-trail.json', { body: JSON.stringify({ goldBefore, trail }, null, 1), contentType: 'application/json' });
  // Turn order: every handoff is the next seat of the next day, through the week boundary.
  expect(trail.map(entry => `${entry.day}.${entry.player}`)).toEqual(
    ['1.2', '2.1', '2.2', '3.1', '3.2', '4.1', '4.2', '5.1', '5.2', '6.1', '6.2', '7.1', '7.2', '8.1']);
  // Movement persisted through every handoff; the other hero army and the seat-2 army never moved.
  for (const entry of trail) {
    expect(entry.army1).toEqual({ x: startTile.x + 1, y: startTile.y - 1 });
    expect(entry.army3).toEqual(baseline.campaign.factions['1'].armies['3'].tile);
    expect(entry.army2).toEqual(baseline.campaign.factions['2'].armies['2'].tile);
  }
  // Income: +200 gold per seat per day, seat 2 trailing by one seat-turn.
  expect(trail.map(entry => [entry.gold1, entry.gold2])).toEqual(
    [[400, 400], [600, 400], [600, 600], [800, 600], [800, 800], [1000, 800], [1000, 1000],
      [1200, 1000], [1200, 1200], [1400, 1200], [1400, 1400], [1600, 1400], [1600, 1600], [1800, 1600]]);
  // Production counts down daily from the fixture's {reserve 12, 5 days}, restocks on day 6.
  expect(trail.map(entry => [entry.production.spearmen.days_remaining, entry.production.spearmen.reserve])).toEqual(
    [[5, 12], [4, 12], [4, 12], [3, 12], [3, 12], [2, 12], [2, 12], [1, 12], [1, 12],
      [5, 28], [5, 28], [4, 28], [4, 28], [3, 28]]);
  // Tavern candidates refresh on day 4 and day 7.
  expect(trail.map(entry => entry.tavern)).toEqual([1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3]);
  // The unrecruited garrison is conserved.
  trail.forEach(entry => expect(entry.spearmen).toBe(baseline.campaign.factions['1'].capital.garrison.spearmen));
  // Both seats leave heroes unfinished at every turn end, so the warning is confirmed each time.
  expect(trail.map(entry => entry.warned)).toEqual(Array(14).fill(1));
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});
