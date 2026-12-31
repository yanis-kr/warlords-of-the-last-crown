// The exchange screen with real touches and a mouse (#660): Meet Hero, drag, tap into place, hold to divide, and opening on arrival.
// Runs before merge for every pull request that touches the interface (@extended), at the two sizes the TAD names.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('./helpers/test.cjs');
const H = require('./acceptance/helpers.cjs');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

for (const [width, height] of [[390, 844], [375, 667]]) {
  test(`@extended @reports @mobile two heroes exchange troops and artifacts at ${width}x${height}`, async ({ page, request }, testInfo) => {
    test.setTimeout(300000);
    const fixture = path.resolve(__dirname, '../../build/test-fixtures/hero-artifacts.save');
    expect(fs.existsSync(fixture), 'hero-artifacts fixture must be generated').toBe(true);
    await page.setViewportSize({ width: 390, height: 664 });  // the fixture seeds at the reference size
    const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width, height } });
    const s = { page, frame, size: H.sizeOf(page), testInfo, shots: [], region: frame.getByRole('region', { name: 'Adventure map' }) };
    const shot = async name => testInfo.attach(`${name}.png`, { body: await page.screenshot({ path: testInfo.outputPath(`${name}.png`) }), contentType: 'image/png' });
    const names = async () => (await H.visibleControls(s)).map(c => c.name);
    const shows = (wanted, gone = []) => expect.poll(async () => {
      const all = await names();
      return [...wanted.filter(p => !all.some(n => p.test(n || ''))).map(p => `missing ${p}`), ...gone.filter(p => all.some(n => p.test(n || ''))).map(p => `still there ${p}`)];
    }, { timeout: 8000, message: `should show ${wanted}` }).toEqual([]);
    const tap = async (pattern, label) => { await H.strictTap(s, await H.pointOf(s, pattern), label, { minChange: 60 }); };
    // The finger moves at once: the lanes do not scroll, so nothing has to be held first. A held stack asks how many.
    const drag = async (from, to, rest = 30) => {
      const [x1, y1] = await H.pointOf(s, from), [x2, y2] = await H.pointOf(s, to);
      const steps = [['touchstart', [[1, x1, y1]], rest]];
      for (let i = 1; i <= 10; i++) steps.push(['touchmove', [[1, x1 + ((x2 - x1) * i) / 10, y1 + ((y2 - y1) * i) / 10]], 40]);
      steps.push(['touchend', [[1, x2, y2]], 400]);
      await H.gesture(page, steps);
      await page.waitForTimeout(500);
    };
    const mouseDrag = async (from, to) => {
      const [x1, y1] = await H.pointOf(s, from), [x2, y2] = await H.pointOf(s, to);
      await page.mouse.move(x1, y1);
      await page.mouse.down();
      await page.mouse.move(x2, y2, { steps: 10 });
      await page.waitForTimeout(150);
      await page.mouse.up();
      await page.waitForTimeout(500);
    };
    const own = troop => new RegExp(`^Aldric: \\d+ ${troop}, `), theirs = troop => new RegExp(`^Warlord \\d+: \\d+ ${troop}, `);
    const me = /^Aldric, [\d.]+ moves left$/, them = /^Warlord \d+, [\d.]+ moves left$/;
    // Aldric walked here, so troops of theirs cost the rested hero moves, and the game asks first.
    const agree = async () => { if ((await names()).includes('Move them')) await tap(/^Move them$/, 'Move them'); };

    await page.waitForTimeout(1500);
    await H.press(s, (await names()).find(n => /^Aldric( and \d+ more)? · 1( |$)/.test(n || '')), { wait: 900 });
    await H.press(s, 'Move East', { wait: 1500 });
    await test.step('Meet Hero opens both armies, large enough to touch', async () => {
      await tap(/^Meet Hero$/, 'Meet Hero');
      await shows([own('Archers'), theirs('Spearmen'), me, them, /^Split evenly$/, /^Done$/], [/^End Turn$/]);
      const small = (await H.touchRegions(s)).filter(c => !c.clipped && c.w > 0 && Math.min(c.w, c.h) < 43.5);
      expect(small, 'touch targets under 44 pt').toEqual([]);
      await shot('exchange');
    });
    await test.step('a finger drags a stack across, a mouse drags it back', async () => {
      await drag(own('Archers'), them);
      await agree();
      await shows([/^Warlord \d+: 12 Archers, /], [own('Archers')]);
      await mouseDrag(theirs('Archers'), me);
      await agree();
      await shows([/^Aldric: 12 Archers, /], [theirs('Archers')]);
    });
    await test.step('held troops ask how many', async () => {
      // The game counts a sure hold (650 ms) from the frame that saw the finger, and a busy runner draws that frame late.
      await drag(own('Archers'), them, 1500);
      await shows([/^Move$/, /^Cancel$/, /^One more$/], [/^Done$/]);
      await shot('exchange-divide');
      await tap(/^Move$/, 'Move');
      await agree();
      await shows([/^Aldric: 6 Archers, /, /^Warlord \d+: 6 Archers, /, /^Done$/]);
    });
    await test.step('artifacts below the lanes: tap one, and the places that take it come into view', async () => {
      await H.drag(page, [width / 2, height - 90], [width / 2, height - 240]);
      await tap(/^Aldric, backpack: Iron Helm$/, 'choose the Iron Helm');
      await tap(/^Warlord \d+, Helm: empty$/, 'put it on the other hero');
      await shows([/^Warlord \d+, Helm: Iron Helm$/]);
      await tap(/^Aldric, backpack: Marching Boots$/, 'choose the Marching Boots');
      await shot('exchange-artifact');
      await tap(/^Warlord \d+, Boots: empty$/, 'put them on the other hero');
      await shows([/^Warlord \d+, Boots: Marching Boots$/], [/^Aldric, backpack: Marching Boots$/]);
    });
    await test.step('sending the hero onto the other opens it on arrival', async () => {
      await tap(/^Done$/, 'Done');
      await shows([/^Meet Hero$/, /^End Turn$/]);
      await H.press(s, 'Move East', { wait: 1500 });
      await shows([own('Archers'), theirs('Spearmen'), /^Done$/], [/^End Turn$/]);
      await tap(/^Done$/, 'Done again');
      await shows([/^Merge$/, /^Meet Hero$/, /^End Turn$/]);
    });
    const { heroes } = await H.authoritative(s);
    const other = heroes.find(h => /^Warlord \d+$/.test(h.name));
    expect(other && other.equipment, 'the campaign holds what the screen showed').toEqual({ helmet: 'iron_helm', boots: 'marching_boots' });
    expect(errors).toEqual([]);
  });
}
