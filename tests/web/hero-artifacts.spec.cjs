const { restoreSlot } = require('./helpers/menu.cjs');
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
    // The names follow the screen after a moment; the touch itself is never repeated.
    const shows = (wanted, gone = []) => expect.poll(async () => { const all = await names(); return [...wanted.filter(n => !all.includes(n)), ...gone.filter(n => all.includes(n)).map(n => `still there: ${n}`)]; }, { timeout: 8000, message: `should show ${wanted}` }).toEqual([]);
    const tap = async (pattern, label) => { await H.strictTap(s, await H.pointOf(s, pattern), label, { minChange: 60 }); };
    // One finger: rest on the item until it lifts, slide to the target, let go. hold 30 is a swipe.
    const drag = async (from, to, hold = 800) => {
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
        || /^(Iron Helm|Marching Boots|Mira|Abilities of Aldric)$|Crown relic/.test(c.name)) && Math.min(c.w, c.h) < 43.5);
      expect(small, 'touch targets under 44 pt').toEqual([]);
      await shot('hero-items');
    });
    await test.step('a stack offers Disband, and the question can be answered by touch', async () => {
      const stack = (await names()).find(n => /^.+ · \d+ \(.*(Human|Neutral|Unknown).*\)$/.test(n || ''));
      expect(stack, 'the army row is on the screen').toBeTruthy();
      const exactly = new RegExp(`^${stack.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`);
      await tap(exactly, 'choose a stack');
      await tap(/^Disband…$/, 'Disband…');
      await shows(['Disband', 'Cancel'], ['Done']); // nothing behind the question can be reached
      const answers = (await H.touchRegions(s)).filter(c => /^(Disband|Cancel|One fewer|One more)$/.test(c.name));
      expect(answers.filter(c => Math.min(c.w, c.h) < 43.5), 'answers under 44 pt').toEqual([]);
      await shot('hero-disband');
      await tap(/^Cancel$/, 'Cancel');
      await shows([stack, 'Done'], ['Cancel']);
    });
    await test.step('a swipe over an item moves nothing', async () => {
      const before = (await names()).sort();
      await drag(/^Iron Helm$/, SLOT.helmet, 30);
      expect((await names()).sort()).toEqual(before);
    });
    await test.step('drag: wear, swap and take off', async () => {
      await drag(/^Iron Helm$/, SLOT.helmet);
      await shows(['Helm: Iron Helm']);
      await drag(/^Helm of Sovereignty/, SLOT.helmet);
      await shows(['Helm: Helm of Sovereignty, Crown relic', 'Iron Helm']); // the replaced helm is back in the backpack
      await drag(SLOT.helmet, FREE);
      await shows(['Helm: empty', 'Helm of Sovereignty, Crown relic']);
    });
    await test.step('tap an item, then its place: swap, take off, wear', async () => {
      await tap(/^Marching Boots$/, 'select Marching Boots');
      expect(await names(), 'the first tap only selects').toContain('Boots: Boots of the Windwalker, Crown relic');
      await shot('hero-item-selected');
      await tap(SLOT.boots, 'put them in the boots slot');
      await shows(['Boots: Marching Boots', 'Boots of the Windwalker, Crown relic']);
      await tap(SLOT.boots, 'select the worn boots');
      await tap(FREE, 'take them off');
      await shows(['Boots: empty', 'Marching Boots']);
      await tap(/^Sword of Dominion/, 'select the Sword');
      await tap(SLOT.weapon, 'put it in the weapon slot');
      await shows(['Weapon: Sword of Dominion, Crown relic']);
    });
    await test.step('hand over: drag to the other hero, or tap the item and then that hero', async () => {
      await drag(/^Helm of Sovereignty/, /^Mira$/);
      await shows([], ['Helm of Sovereignty, Crown relic']);
      await tap(/^Iron Helm$/, 'select Iron Helm');
      await shot('hero-item-give');
      await tap(/^Mira$/, 'give it to Mira');
      await shows([], ['Iron Helm']);
      await tap(/^Mira$/, 'show Mira');
      await shows(['Helm: empty', 'Iron Helm', 'Helm of Sovereignty, Crown relic']);
      await drag(/^Helm of Sovereignty/, SLOT.helmet);
      await shows(['Helm: Helm of Sovereignty, Crown relic']);
      await shot('hero-items-second-hero');
    });
    await test.step('the campaign holds exactly that, also after a reload', async () => {
      const expected = {
        Aldric: { worn: { weapon: SWORD }, packed: [BOOTS, MARCHING].sort() },
        Mira: { worn: { helmet: HELM }, packed: [IRON] },
      };
      const { Aldric, Mira } = await heroes();
      expect({ Aldric, Mira }).toEqual(expected);
      await page.reload();
      await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
      await expect.poll(async () => names().catch(() => []), { timeout: 45000 }).toContain('Continue Game');
      await restoreSlot(page, frame);
      if ((await names()).includes('Ready')) await H.press(s, 'Ready', { wait: 1500 });  // a campaign two people share
      await openHero();
      await shows(['Weapon: Sword of Dominion, Crown relic', 'Marching Boots', 'Boots of the Windwalker, Crown relic']);
      const { campaign } = await readConfirmedSave(frame);
      expect(campaign.day, 'the reloaded save is readable').toBeGreaterThan(0);
    });
    expect(errors).toEqual([]);
  });
}
