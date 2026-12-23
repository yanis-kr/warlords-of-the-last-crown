// Hero screen artifacts with real touches (#556): drag, tap into place, swap, hand over, Crown relics, save and reload.
// Runs before merge for every pull request that touches the interface (@extended), at the two sizes the TAD names.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('./helpers/test.cjs');
const H = require('./acceptance/helpers.cjs');
const { seedAndResumeRouteConsent, readConfirmedSave } = require('./helpers/campaign-fixture.cjs');

const BOOTS = 'boots_of_the_windwalker', IRON = 'iron_helm', HELM = 'helm_of_sovereignty', SWORD = 'sword_of_dominion', MARCHING = 'marching_boots';
const SLOT = { helmet: /^Helm(et)?: /, boots: /^Boots: /, weapon: /^Weapon: / };
const FREE = /^Free backpack place$/;

for (const [width, height] of [[390, 844], [375, 667]]) {
  test(`@extended @reports @mobile hero screen moves artifacts by touch at ${width}x${height}`, async ({ page, request }, testInfo) => {
    test.setTimeout(300000);
    const fixture = path.resolve(__dirname, '../../build/test-fixtures/hero-artifacts.save');
    expect(fs.existsSync(fixture), 'hero-artifacts fixture must be generated').toBe(true);
    await page.setViewportSize({ width: 390, height: 664 });  // the fixture seeds at the reference size
    const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width, height } });
    const s = { page, frame, size: H.sizeOf(page), testInfo, shots: [], region: frame.getByRole('region', { name: 'Adventure map' }) };
    const shot = async name => testInfo.attach(`${name}.png`, { body: await page.screenshot({ path: testInfo.outputPath(`${name}.png`) }), contentType: 'image/png' });
    const names = async () => (await H.visibleControls(s)).map(c => c.name);
    const tap = async (pattern, label) => { await H.strictTap(s, await H.pointOf(s, pattern), label, { minChange: 60 }); };
    // One finger: rest on the item until it lifts, slide to the target, let go. hold 30 is a swipe.
    const drag = async (from, to, hold = 500) => {
      const [x1, y1] = await H.pointOf(s, from), [x2, y2] = await H.pointOf(s, to);
      const steps = [['touchstart', [[1, x1, y1]], hold]];
      for (let i = 1; i <= 10; i++) steps.push(['touchmove', [[1, x1 + ((x2 - x1) * i) / 10, y1 + ((y2 - y1) * i) / 10]], 40]);
      steps.push(['touchend', [[1, x2, y2]], 400]);
      await H.gesture(page, steps);
      await page.waitForTimeout(500);
    };
    const openHero = async () => {
      const card = (await names()).find(n => /^Aldric( and \d+ more)? · 1( |$)/.test(n || ''));
      await H.press(s, card, { wait: 900 });
      await H.press(s, 'Hero and army details', { wait: 1200 });
    };
    const heroes = async () => {
      await H.press(s, 'Close', { wait: 1000 });
      const { heroes: all } = await H.authoritative(s);
      return Object.fromEntries(all.map(h => [h.name, { worn: h.equipment, packed: [...h.backpack].sort() }]));
    };

    await page.waitForTimeout(1500);
    await openHero();
    await test.step('Crown relics are marked, and every item is large enough to touch', async () => {
      const shown = await names();
      expect(shown).toEqual(expect.arrayContaining(['Boots: Boots of the Windwalker, Crown relic', 'Sword of Dominion, Crown relic', 'Helm of Sovereignty, Crown relic', 'Iron Helm', 'Marching Boots']));
      const small = (await H.touchRegions(s)).filter(c => !c.clipped && c.w > 0 && (Object.values(SLOT).some(p => p.test(c.name)) || FREE.test(c.name)
        || /^(Iron Helm|Marching Boots|Mira|Wear|Take Off)$|Crown relic/.test(c.name)) && Math.min(c.w, c.h) < 43.5);
      expect(small, 'touch targets under 44 pt').toEqual([]);
      await shot('hero-items');
    });
    await test.step('a swipe over an item moves nothing', async () => {
      const before = (await names()).filter(n => !/^Give to/.test(n)).sort();
      await drag(/^Iron Helm$/, SLOT.helmet, 30);
      expect((await names()).filter(n => !/^Give to/.test(n)).sort()).toEqual(before);
    });
    await test.step('drag: wear, swap and take off', async () => {
      await drag(/^Iron Helm$/, SLOT.helmet);
      expect(await names()).toContain('Helm: Iron Helm');
      await drag(/^Helm of Sovereignty/, SLOT.helmet);
      let shown = await names();
      expect(shown).toContain('Helm: Helm of Sovereignty, Crown relic');
      expect(shown, 'the replaced helm is back in the backpack').toContain('Iron Helm');
      await drag(SLOT.helmet, FREE);
      shown = await names();
      expect(shown).toContain('Helm: empty');
      expect(shown).toContain('Helm of Sovereignty, Crown relic');
    });
    await test.step('tap an item, then its place: swap, take off, wear', async () => {
      await tap(/^Marching Boots$/, 'select Marching Boots');
      expect(await names(), 'the first tap only selects').toContain('Boots: Boots of the Windwalker, Crown relic');
      await shot('hero-item-selected');
      await tap(SLOT.boots, 'put them in the boots slot');
      expect(await names()).toEqual(expect.arrayContaining(['Boots: Marching Boots', 'Boots of the Windwalker, Crown relic']));
      await tap(FREE, 'take them off');
      expect(await names()).toEqual(expect.arrayContaining(['Boots: empty', 'Marching Boots']));
      await tap(/^Sword of Dominion/, 'select the Sword');
      await tap(SLOT.weapon, 'put it in the weapon slot');
      expect(await names()).toContain('Weapon: Sword of Dominion, Crown relic');
    });
    await test.step('hand over: drag to the other hero, and Give to', async () => {
      await drag(/^Helm of Sovereignty/, /^Mira$/);
      expect(await names()).not.toContain('Helm of Sovereignty, Crown relic');
      await tap(/^Iron Helm$/, 'select Iron Helm');
      await tap(/^Give to Mira$/, 'Give to Mira');
      expect(await names()).not.toContain('Iron Helm');
      await tap(/^Mira$/, 'show Mira');
      expect(await names()).toEqual(expect.arrayContaining(['Helm: empty', 'Iron Helm', 'Helm of Sovereignty, Crown relic']));
      await drag(/^Helm of Sovereignty/, SLOT.helmet);
      expect(await names()).toContain('Helm: Helm of Sovereignty, Crown relic');
      await shot('hero-items-second-hero');
    });
    await test.step('the campaign holds exactly that, also after a reload', async () => {
      const expected = {
        Aldric: { worn: { weapon: SWORD }, packed: [BOOTS, MARCHING].sort() },
        Mira: { worn: { helmet: HELM }, packed: [IRON] },
      };
      expect(await heroes()).toMatchObject(expected);
      await page.reload();
      await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
      await expect.poll(async () => names().catch(() => []), { timeout: 45000 }).toContain('Continue Campaign');
      await H.press(s, 'Continue Campaign', { wait: 2500 });
      await openHero();
      expect(await names()).toEqual(expect.arrayContaining(['Weapon: Sword of Dominion, Crown relic', 'Marching Boots', 'Boots of the Windwalker, Crown relic']));
      const { campaign } = await readConfirmedSave(frame);
      expect(campaign.day, 'the reloaded save is readable').toBeGreaterThan(0);
    });
    expect(errors).toEqual([]);
  });
}
