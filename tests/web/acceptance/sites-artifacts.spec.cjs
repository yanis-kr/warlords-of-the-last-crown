// v0.11 product acceptance: artifact management (unequip, equip, transfer between heroes) and the four improvement
// sites (Fountain, Ranger's Lodge, Library, Warrior's Academy), on the deterministic showcase fixture. Every action
// is checked against the game's confirmed save before and after. Run: npm run test:acceptance
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');

test('@acceptance artifacts and improvement sites on the showcase campaign', async ({ page, request }, testInfo) => {
  test.setTimeout(420000);
  const fixture = path.resolve(__dirname, '../../../build/test-fixtures/showcase.save');
  expect(fs.existsSync(fixture), 'showcase fixture must be generated (npm run fixtures)').toBe(true);
  const size = H.sizeOf(page);
  await page.setViewportSize({ width: 390, height: 664 });  // the fixture seeds at the reference size, then resumes at the project's size
  await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: size.width, height: size.height } });
  const frame = page.frameLocator('iframe[title="Game"]');
  const s = { page, frame, size, testInfo, shots: [], region: frame.getByRole('region', { name: 'Adventure map' }) };
  const step = async (title, body) => { try { const out = await test.step(title, body); record(s, title, 'pass'); return out; } catch (e) { record(s, title, 'fail', String(e.message).split('\n')[0]); throw e; } };
  const hero = async (name = 'Aldric') => { const a = await H.authoritative(s); return { a, h: a.heroes.find(x => x.name === name) }; };
  // Aldric and Mira share one army, so its card reads "Aldric and 1 more · 1" (#557), with "!" while a level-up waits.
  const aldricCard = async () => (await H.visibleControls(s)).map(c => c.name).find(n => /^Aldric( and \d+ more)? · 1( |$)/.test(n || ''));
  await page.waitForTimeout(1500);

  const base = await step('baseline: Aldric carries Boots, backpack holds Iron Helm and Sword', async () => {
    const { h } = await hero();
    expect(Object.values(h.equipment)).toHaveLength(1);
    expect(h.backpack).toHaveLength(2);
    return h;
  });
  const boots = base.equipment.boots;

  await step('Artifacts screen: Unequip moves the boots to the backpack', async () => {
    await H.press(s, await aldricCard(), { wait: 900 });
    await H.press(s, 'Hero and army details', { wait: 1200 });
    await H.press(s, 'Artifacts', { wait: 1200 });
    await H.shot(s, '60-artifacts-screen');
    await H.press(s, 'Unequip', { wait: 900 });
    await H.press(s, 'Close', { wait: 1200 });
    await H.press(s, 'Done', { wait: 1000 });
    const { h } = await hero();
    expect(h.equipment.boots).toBeUndefined();
    expect(h.backpack).toContain(boots);
    expect(h.backpack).toHaveLength(3);
  });

  await step('Artifacts screen: Equip puts the selected backpack artifact (Iron Helm) into its slot', async () => {
    await H.press(s, await aldricCard(), { wait: 900 });
    await H.press(s, 'Hero and army details', { wait: 1200 });
    await H.press(s, 'Artifacts', { wait: 1200 });
    const names = (await H.visibleControls(s)).map(c => c.name);
    expect(names).toEqual(expect.arrayContaining(['Equip', 'Iron Helm (Backpack)']));
    await H.shot(s, '61-artifacts-equip');
    await H.press(s, 'Equip', { wait: 900 });
    await H.press(s, 'Close', { wait: 1200 });
    await H.press(s, 'Done', { wait: 1000 });
    const { h } = await hero();
    expect(Object.values(h.equipment)).toContain('iron_helm');
    expect(h.backpack).not.toContain('iron_helm');
    expect(h.backpack).toHaveLength(2);
  });

  await step('Artifacts screen: Transfer gives the selected artifact (Iron Helm) to Mira', async () => {
    await H.press(s, await aldricCard(), { wait: 900 });
    await H.press(s, 'Hero and army details', { wait: 1200 });
    await H.press(s, 'Artifacts', { wait: 1200 });
    await H.press(s, 'Transfer', { wait: 1200 });
    await H.shot(s, '62-artifacts-transferred');
    await H.press(s, 'Close', { wait: 1200 });
    await H.press(s, 'Done', { wait: 1000 });
    const w = await hero('Aldric');
    const mira = w.a.heroes.find(x => x.name === 'Mira');
    const held = [...Object.values(mira.equipment), ...mira.backpack];
    expect(held, 'Mira must now hold the transferred artifact').toContain('iron_helm');
    expect(Object.values(w.h.equipment)).not.toContain('iron_helm');
    expect(w.h.backpack).not.toContain('iron_helm');
  });

  // The roster card gains a "!" suffix once the hero has a level-up waiting (after the Library), so match by prefix.
  const go = async direction => {
    const card = await aldricCard();
    if (card && !(await H.visibleControls(s)).some(c => c.name === direction)) await H.press(s, card, { wait: 700 });
    await H.press(s, direction, { wait: 1200 });
  };
  // Arriving at a site stops the hero; the player then taps Visit and chooses the hero (Aldric) to receive the bonus.
  const visit = async site => {
    // v0.12 (#538): arriving at a site opens the visit choice itself; the Menu path remains as a fallback.
    let names = (await H.visibleControls(s)).map(c => c.name);
    expect(names, `the visit choice must open on arrival at ${site}`).toContain('Visit with Aldric');
    await H.press(s, 'Visit with Aldric', { wait: 1200 });
    if ((await H.visibleControls(s)).some(c => c.name === 'Campaign')) await H.press(s, 'Menu', { wait: 700 });  // close the drawer if it stayed open
  };
  const before = await hero();
  const stat = h => ({ scouting: h.scouting, xp: h.experience ?? h.xp, leadership: h.leadership, hp: h.hp ?? h.max_hp, tile: h.army && h.army.tile });
  const start = stat(before.h);

  await step('Fountain of Endurance is already visited: walking onto it changes no hero attribute', async () => {
    for (const d of ['Move North East', 'Move North East', 'Move North']) await go(d);
    // The Fountain was already used by Aldric; arrival offers it to Mira, which this step declines.
    if ((await H.visibleControls(s)).some(c => c.name === 'Back')) await H.press(s, 'Back', { wait: 900 });
    const { h, a } = await hero();
    expect(a.tile).toEqual({ x: before.a.tile.x + 2, y: before.a.tile.y - 3 });
    expect({ ...stat(h), tile: undefined }).toEqual({ ...start, tile: undefined });
    await H.shot(s, '63-site-fountain');
  });
  await step("Ranger's Lodge adds +1 scouting once", async () => {
    await go('Move East');
    await visit("Ranger's Lodge");
    const { h } = await hero();
    expect(h.scouting).toBe(start.scouting + 1);
    await H.shot(s, '64-site-lodge');
  });
  await step('Library adds +200 experience once', async () => {
    await go('Move East');
    await visit('Library');
    const { h } = await hero();
    expect(stat(h).xp).toBeGreaterThanOrEqual((start.xp || 0) + 200);
    await H.shot(s, '65-site-library');
  });
  await step("Warrior's Academy adds +5 leadership once", async () => {
    await go('Move East');
    await visit("Warrior's Academy");
    const { h } = await hero();
    expect(h.leadership).toBe(start.leadership + 5);
    await H.shot(s, '66-site-academy');
  });
  expect(true).toBe(true);
});
