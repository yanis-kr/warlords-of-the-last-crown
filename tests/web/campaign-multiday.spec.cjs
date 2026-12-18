const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent, readConfirmedSave } = require('./helpers/campaign-fixture.cjs');

// #298/#237: a deterministic two-human campaign played through ordinary visible controls for a
// full week. State is asserted from the browser-confirmed handoff saves, which are the game's own
// authoritative persistence, not from pixels. No retries mask canvas startup or gameplay failures.
// Covers: movement, daily income, production countdown/restock, tavern refresh, handoff and the
// week boundary. Recruitment/transfer and battle acknowledgment are covered by other specs; the
// canvas-only Actions/End Turn/dialog taps use fixed coordinates in this 844x390 landscape profile.
const fixturePath = path.resolve(__dirname, '../../build/test-fixtures/queue-navigation.save');
const viewport = { width: 844, height: 390 };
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
const warningVisible = (page, box) => darkFillAt(page, box, 500, 248);
const handoffVisible = async (page, box) => !(await warningVisible(page, box)) && darkFillAt(page, box, 520, 200);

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
  const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo });
  const failedRequests = [];
  page.on('requestfailed', req => failedRequests.push(req.url()));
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
    // concealed handoff screen. Each branch acts only on the state its visible caption proves.
    let warned = false;
    await expect.poll(async () => {
      if (await warningVisible(page, box)) {
        if (!warned) { warned = true; await tap(page, box, 423, 292); } // Confirm End Turn
        return false;
      }
      return handoffVisible(page, box);
    }, { timeout: 20000, intervals: [300] }).toBeTruthy();
    await tap(page, box, 470, 200); // Replace Save: the player's explicit handoff save
    await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed', { timeout: 15000 });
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
    });
    await tap(page, box, 356, 200); // Ready
    await expect.poll(async () => {
      if (await northEast.isVisible()) return true;
      await page.keyboard.press('Enter'); // daily report Continue holds focus
      return false;
    }, { timeout: 15000, intervals: [300] }).toBeTruthy();
  }
  await testInfo.attach('week-trail.json', { body: JSON.stringify({ goldBefore, trail }, null, 1), contentType: 'application/json' });
  // Turn order: every handoff is the next seat of the next day, through the week boundary.
  expect(trail.map(entry => `${entry.day}.${entry.player}`)).toEqual(
    ['1.2', '2.1', '2.2', '3.1', '3.2', '4.1', '4.2', '5.1', '5.2', '6.1', '6.2', '7.1', '7.2', '8.1']);
  // Movement persisted through every handoff, and the other seat's army never moved.
  for (const entry of trail) {
    expect(entry.army1).toEqual({ x: startTile.x + 1, y: startTile.y - 1 });
    expect(entry.army3).toEqual(baseline.campaign.factions['1'].armies['3'].tile);
  }
  // Income arrives once per day and equally for both seats: constant, positive and conserved.
  const daily = trail.filter(entry => entry.player === 1);
  const income = daily[0].gold1 - goldBefore;
  expect(income).toBeGreaterThan(0);
  daily.forEach((entry, index) => expect(entry.gold1).toBe(goldBefore + income * (index + 1)));
  trail.filter(entry => entry.player === 2).forEach(entry =>
    expect(entry.gold2).toBe(baseline.campaign.factions['2'].gold + income * (entry.day - 1)));
  // Settlement production counts down once per day, then restocks at the production boundary.
  const countdown = trail.filter(entry => entry.player === 1).map(entry => entry.production.spearmen.days_remaining);
  const reserve = trail.filter(entry => entry.player === 1).map(entry => entry.production.spearmen.reserve);
  const restock = countdown.findIndex((days, index) => index > 0 && days > countdown[index - 1]);
  expect(restock, 'production must restock inside the week').toBeGreaterThan(0);
  countdown.slice(0, restock).forEach((days, index) => expect(days).toBe(countdown[0] - index));
  expect(reserve[restock]).toBeGreaterThan(reserve[restock - 1]);
  // Tavern candidates refresh on their schedule and never regress.
  const generations = trail.map(entry => entry.tavern);
  expect(generations).toEqual([...generations].sort((a, b) => a - b));
  expect(generations.at(-1)).toBeGreaterThan(generations[0]);
  // The unrecruited garrison is conserved by production alone (no hidden creation or loss).
  trail.forEach(entry => expect(entry.spearmen).toBe(baseline.campaign.factions['1'].capital.garrison.spearmen));
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});
