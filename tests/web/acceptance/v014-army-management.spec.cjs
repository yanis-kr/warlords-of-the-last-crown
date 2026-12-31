// #599 and #557: two armies on one square, Merge, Split, capture, garrison transfer and what the player can still do
// afterwards. iPhone 14, 390x844, emulated WebKit (physical-device acceptance stays separate under #463). Taps are real
// and never retried; results are read from the save the game wrote.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');
const { restoreSlot } = require('../helpers/menu.cjs');

test.setTimeout(900000);

const WARLORD = /^Aldric · \d+( !)?$/, ROWAN = /^Rowan · \d+( !)?$/;
const MERGED = /^(Aldric|Rowan) and 1 more · \d+( !)?$/; // a merged army is one card
const total = armies => Object.values(armies).reduce((sum, army) => {
  for (const [troop, count] of Object.entries(army.troops)) sum[troop] = (sum[troop] || 0) + count;
  return sum;
}, {});
const heroIds = armies => Object.values(armies).flatMap(army => army.heroes.map(hero => hero.id)).sort();
const left = army => 1 - army.movement_spent.x / army.movement_spent.y; // share of the day's movement still unused
const armyOf = (a, hero) => Object.values(a.armies).find(army => army.heroes.some(h => h.id === hero));

test('@acceptance shared square, Merge, Split, capture and garrison transfer never cost troops or movement', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844', 'primary profile only');
  const fixture = path.resolve(__dirname, '../../../build/test-fixtures/army-management.save');
  expect(fs.existsSync(fixture), 'army fixture must be generated (generate_browser_campaign_save.gd)').toBe(true);
  const { width: w, height: h } = page.viewportSize();
  await page.setViewportSize({ width: 390, height: 664 }); // the fixture seeding flow is laid out for 390x664, then resized
  const errors = await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
  const s = { page, size: H.sizeOf(page), testInfo, shots: [], errors: [] };
  s.frame = page.frameLocator('iframe[title="Game"]'); // stays valid when a reload replaces the frame
  s.region = s.frame.getByRole('region', { name: 'Adventure map' });
  const names = async () => (await H.visibleControls(s)).map(c => c.name);
  const touch = (pattern, label, minChange = 150) => H.pointOf(s, pattern).then(point => H.strictTap(s, point, label, { minChange }));
  const select = async pattern => { await H.press(s, (await names()).find(n => pattern.test(n)), { wait: 1500 }); };
  const step = async direction => {
    if (!(await names()).includes(`Move ${direction}`)) await H.press(s, 'Show or hide the movement dial', { wait: 900 });
    await touch(new RegExp(`^Move ${direction}$`), `Move ${direction}`);
    await page.waitForTimeout(900);
  };
  const resume = async () => { // a real page reload, then the ordinary Continue Game and its first slot
    await page.reload();
    // A hidden #status alone also matches a frame that has not loaded yet; the published Continue control proves the game runs.
    await expect(s.frame.locator('#wotlc-visible-controls button[aria-label^="Continue"]').first()).toBeAttached({ timeout: 45000 });
    await expect(s.frame.locator('#status')).toBeHidden();
    await page.waitForTimeout(2500);
    await restoreSlot(page, s.frame);  // Continue lists the saves; the test writes to the first slot
    await expect(s.region.getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 40000 });
    await page.waitForTimeout(1500);
  };
  await page.waitForTimeout(1500);
  const start = await H.authoritative(s);
  const everyone = heroIds(start.armies), everything = total(start.armies);
  const square = armyOf(start, 3).tile;

  await test.step('a hero steps onto a friend: two armies, one square, Merge appears', async () => {
    await select(WARLORD);
    expect(await names(), 'no Merge while the friend stands beside the hero').not.toContain('Merge');
    await step('West');
    await H.shot(s, 'v015-exchange-on-arrival'); // #660
    await touch(/^Done$/, 'Done on the exchange screen');
    await H.shot(s, 'v014-01-shared-square');
    expect(await names()).toContain('Merge');
    const a = await H.authoritative(s);
    expect(Object.keys(a.armies).length).toBe(2);
    expect(armyOf(a, 1).tile).toEqual(square);
    expect(armyOf(a, 3).tile).toEqual(square);
  });

  await test.step('a shared square survives saving and reloading, and both armies can be selected', async () => {
    await resume();
    await select(ROWAN);
    expect(await names()).toEqual(expect.arrayContaining(['Cavalry x2', 'Merge']));
    await H.shot(s, 'v014-02-rowan-selected');
    await select(WARLORD);
    expect(await names()).toEqual(expect.arrayContaining(['Archers x10', 'Merge']));
  });

  const beforeMerge = await test.step('Merge joins them where they stand and costs no movement', async () => {
    const before = await H.authoritative(s);
    await select(WARLORD);
    await touch(/^Merge$/, 'Merge');
    await H.shot(s, 'v014-03-merged');
    const shown = await names();
    expect(shown).not.toContain('Merge');
    expect(shown.filter(n => MERGED.test(n)).length, 'one card for the merged army').toBe(1);
    expect(shown.some(n => WARLORD.test(n) || ROWAN.test(n)), 'no card of its own for either hero').toBe(false);
    const a = await H.authoritative(s);
    expect(Object.keys(a.armies).length).toBe(1);
    expect(heroIds(a.armies)).toEqual(everyone);
    expect(total(a.armies)).toEqual(everything);
    expect(armyOf(a, 1).tile).toEqual(square);
    expect(left(armyOf(a, 1))).toBeCloseTo(Math.min(left(armyOf(before, 1)), left(armyOf(before, 3))), 5);
    return before;
  });

  await test.step('a merged army survives reloading, then Split puts two armies back on the square', async () => {
    await resume();
    await select(MERGED);
    const troops = async () => (await names()).filter(n => / x\d+$/.test(n));
    const roster = await troops();
    for (const [number, next] of [[1, 2], [2, 1]]) {
      await touch(new RegExp(`^Next hero, ${number} of 2 shown$`), 'hero portrait');
      expect(await names(), 'the portrait steps to the other hero').toContain(`Next hero, ${next} of 2 shown`);
      expect(await troops(), 'the troops belong to the whole army').toEqual(roster);
      await H.shot(s, `v014-04-hero-${next}-of-2`);
    }
    await touch(/^Hero and army details$/, 'name row');
    await H.shot(s, 'v014-04-hero-screen');
    await touch(/^Split army$/, 'Split army on the hero screen');
    await H.shot(s, 'v014-05-split-screen');
    await H.expectTouchSize(s, 'split screen', /^Split$/);
    await touch(/^Split$/, 'Split');
    await H.shot(s, 'v015-exchange-after-split'); // the shares can be adjusted here (#660)
    await touch(/^Done$/, 'Done on the exchange screen');
    await H.shot(s, 'v014-06-split');
    expect(await names()).toContain('Merge');
    const a = await H.authoritative(s);
    expect(Object.keys(a.armies).length).toBe(2);
    expect(heroIds(a.armies)).toEqual(everyone);
    expect(total(a.armies)).toEqual(everything);
    for (const hero of [1, 3]) {
      expect(armyOf(a, hero).tile).toEqual(square);
      expect(left(armyOf(a, hero))).toBeCloseTo(left(armyOf(beforeMerge, hero)), 5);
    }
  });

  await test.step('both walk away from the shared square', async () => {
    await select(WARLORD);
    await step('East');
    await select(ROWAN);
    await step('West');
    await H.shot(s, 'v014-07-apart');
    expect(await names()).not.toContain('Merge');
    const a = await H.authoritative(s);
    expect(armyOf(a, 1).tile).toEqual({ x: square.x + 1, y: square.y });
    expect(armyOf(a, 3).tile).toEqual({ x: square.x - 1, y: square.y });
  });

  await test.step('the Warlord captures Eastford', async () => {
    await select(WARLORD);
    const gate = [290, 492]; // two squares right of the hero, as in v013-capture.spec.cjs
    await H.shot(s, 'v014-08-before-siege');
    await H.strictTap(s, gate, 'Eastford gate (first touch)');
    await H.strictTap(s, gate, 'Eastford gate (second touch)');
    await touch(/^Attack$/, 'Attack');
    await expect.poll(async () => (await names()).includes('Done'), { timeout: 60000 }).toBe(true);
    await page.waitForTimeout(3000);
    await touch(/^Done$/, 'Done');
    // The capture has a card of its own: what the city gives, then Continue back to the map.
    await expect.poll(async () => (await names()).includes('Enter City'), { timeout: 30000 }).toBe(true);
    await H.shot(s, 'v015-captured-card');
    await touch(/^Continue$/, 'Continue');
    // The level-up question follows at once (#726); here it is answered later, on the hero screen.
    await expect.poll(async () => (await names()).includes('Decide Later'), { timeout: 30000 }).toBe(true);
    await touch(/^Decide Later$/, 'Decide Later');
    await expect.poll(async () => (await names()).includes('End Turn'), { timeout: 30000 }).toBe(true);
    await H.shot(s, 'v014-09-captured');
  });
  await test.step('level-up choices leave the hero able to move', async () => {
    const before = await H.authoritative(s);
    await select(WARLORD);
    await touch(/^Hero and army details$/, 'hero portrait');
    await touch(/^Level Up$/, 'Level Up');
    for (const level of [2, 3]) {
      const offered = (await H.touchRegions(s)).filter(c => !c.disabled && c.w > 0 && !['Back', 'Decide Later'].includes(c.name));
      expect(offered.length, `level ${level}: ${JSON.stringify(offered.map(c => c.name))}`).toBe(3);
      const choice = offered.find(c => /movement/i.test(c.name)) || offered[0];
      await H.strictTap(s, [choice.x + choice.w / 2, choice.y + choice.h / 2], `level ${level} choice "${choice.name}"`, { minChange: 150 });
    }
    await touch(/^Done$/, 'Done');
    const a = await H.authoritative(s);
    expect(a.heroes.find(hero => hero.id === 1).level).toBe(3);
    expect(left(armyOf(a, 1)), 'levels never use up movement').toBeGreaterThanOrEqual(left(armyOf(before, 1)) - 1e-6);
  });

  const eastford = a => Object.values(a.c.hamlets).find(c => c.name === 'Eastford');
  const openTransfer = async () => {
    await H.press(s, (await names()).find(n => /^Eastford/.test(n)), { wait: 1500 });
    await H.press(s, 'Manage Eastford', { wait: 1500 });
  };
  await test.step('the hero leaves troops in the garrison and moves on at once', async () => {
    const before = await H.authoritative(s);
    await openTransfer();
    await touch(/^Aldric: 20 Spearmen, /, 'the army\'s Spearmen', 60);
    await H.shot(s, 'v014-10-garrison-transfer');
    await touch(/^Garrison$/, 'the garrison');
    await H.shot(s, 'v014-11-garrisoned');
    await H.closeCity(s);
    await select(WARLORD);
    await step('West');
    await H.shot(s, 'v014-12-moved-after-garrison');
    const a = await H.authoritative(s);
    expect(eastford(a).garrison).toEqual({ spearmen: 20 });
    expect(total(a.armies).spearmen).toBe(total(before.armies).spearmen - 20);
    expect(armyOf(a, 1).tile).toEqual({ x: square.x + 2, y: square.y });
  });

  await test.step('the troops can be collected again and the hero still moves', async () => {
    await select(WARLORD);
    await step('East');
    await openTransfer();
    await touch(/^Garrison: 20 Spearmen, /, 'the garrison\'s Spearmen', 60);
    await touch(/^Aldric, [\d.]+ moves left$/, 'the army');
    // Aldric walked on meanwhile, so the rested Spearmen lose moves, and the game asks first.
    await touch(/^Move them$/, 'Move them');
    await H.closeCity(s);
    await select(WARLORD);
    await step('West');
    await H.shot(s, 'v014-13-collected-and-moved');
    const a = await H.authoritative(s);
    expect(eastford(a).garrison.spearmen || 0).toBe(0);
    expect(armyOf(a, 1).troops.spearmen).toBe(20);
    expect(armyOf(a, 1).tile).toEqual({ x: square.x + 2, y: square.y });
    expect(heroIds(a.armies)).toEqual(everyone);
  });
  expect(errors.errors).toEqual([]);
});
