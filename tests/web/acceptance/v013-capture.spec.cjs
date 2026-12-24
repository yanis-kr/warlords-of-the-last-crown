// #575 (browser half): the player captures an Orange settlement by touch, sees it under occupation, chooses the level the
// capture award brought, and gets the settlement's income once occupation ends. Also #555 (movement pad). iPhone 14, 390x844, emulated WebKit
// (physical-device acceptance stays separate under #463). Taps are real and never retried; results are read from the save.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');

test.setTimeout(420000);
const TURN_DEADLINE_MS = 120000;

test('@acceptance capture a settlement: battle, occupation, level-up choice, income resumes', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844', 'primary profile only');
  const fixture = path.resolve(__dirname, '../../../build/test-fixtures/capture.save');
  expect(fs.existsSync(fixture), 'capture fixture must be generated (generate_browser_campaign_save.gd)').toBe(true);
  const { width: w, height: h } = page.viewportSize();
  await page.setViewportSize({ width: 390, height: 664 }); // the fixture seeding flow is laid out for 390x664, then resized
  const errors = await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
  const s = { page, size: H.sizeOf(page), testInfo, shots: [], errors: [] };
  s.frame = await (async () => { for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) return f; return page.mainFrame(); })();
  s.region = s.frame.getByRole('region', { name: 'Adventure map' });
  const names = async () => (await H.visibleControls(s)).map(c => c.name);
  const touch = async (pattern, label) => {
    const target = (await H.touchRegions(s)).find(c => (pattern.test ? pattern.test(c.name || '') : c.name === pattern) && !c.disabled && c.w > 0);
    expect(target, `${label}; visible: ${JSON.stringify(await names())}`).toBeTruthy();
    await H.strictTap(s, [target.x + target.w / 2, target.y + target.h / 2], label, { minChange: 150 });
  };
  await page.waitForTimeout(1500);

  const hamlet = a => Object.values(a.c.hamlets).find(c => c.name === 'Eastford');

  await test.step('two touches on the distant hamlet walk to its gate and open the attack confirmation', async () => {
    await H.press(s, 'Aldric · 1', { wait: 1500 });
    await H.shot(s, 'v013-60-hostile-settlement');
    const gate = [290, 492]; // measured on v013-60: two squares right of the hero
    await H.strictTap(s, gate, 'Eastford gate (first touch)');
    await H.shot(s, 'v013-61-siege-preview');
    expect(await names(), 'the first touch only previews').not.toContain('Attack');
    await H.strictTap(s, gate, 'Eastford gate (second touch)');
    await H.shot(s, 'v013-62-siege-confirmation');
    expect(await names()).toEqual(expect.arrayContaining(['Attack', 'Cancel']));
  });

  await test.step('the battle is won and the settlement changes hands under occupation', async () => {
    await touch(/^Attack$/, 'Attack');
    await expect.poll(async () => (await names()).includes('Done'), { timeout: 60000 }).toBe(true);
    await page.waitForTimeout(3000);
    await H.shot(s, 'v013-63-siege-battle');
    await touch(/^Done$/, 'Done');
    // The capture has a card of its own: what the city gives, then Continue back to the map.
    await expect.poll(async () => (await names()).includes('Enter City'), { timeout: 30000 }).toBe(true);
    await H.shot(s, 'v015-captured-card');
    await touch(/^Continue$/, 'Continue');
    // The capture brought enough experience for a level: the question opens by itself (#726) and can be put off.
    await expect.poll(async () => (await names()).includes('Decide Later'), { timeout: 30000 }).toBe(true);
    await H.shot(s, 'v015-level-up-at-once');
    await touch(/^Decide Later$/, 'Decide Later');
    await expect.poll(async () => (await names()).includes('End Turn'), { timeout: 30000 }).toBe(true);
    await touch(/^Eastford/, 'the captured settlement on the city carousel');
    await H.shot(s, 'v013-64-occupied');
    const a = await H.authoritative(s);
    expect(hamlet(a).owner, 'Blue owns Eastford').toBe(1);
    expect(hamlet(a).occupation_turns).toBe(1);
    expect(a.hero.level).toBe(1);
    expect(a.hero.level_options.length, 'the capture award offers a level').toBe(3);
  });

  await test.step('the level-up choice is made in Hero Details', async () => {
    await H.press(s, 'Aldric · 1 !', { wait: 1200 });
    await touch(/^Hero and army details$/, 'the hero portrait');
    await H.shot(s, 'v013-65-hero-details');
    await touch(/^Level Up$/, 'Level Up');
    await H.shot(s, 'v013-66-level-up');
    await H.expectTouchSize(s, 'level-up choice', /^Decide Later$/);
    // The capture award (200 XP) carries this hero past two levels, so a second choice follows the first.
    for (const level of [2, 3]) {
      const offered = (await H.touchRegions(s)).filter(c => !c.disabled && c.w > 0 && !['Back', 'Decide Later'].includes(c.name));
      expect(offered.length, `level ${level}: ${JSON.stringify(offered.map(c => c.name))}`).toBe(3);
      await touch(offered[0].name, `level ${level} choice "${offered[0].name}"`);
      await H.shot(s, `v013-67-level-${level}-chosen`);
    }
    await touch(/^Done$/, 'Done');
    const a = await H.authoritative(s);
    expect(a.hero.level).toBe(3);
    expect(a.hero.level_options).toEqual([]);
  });

  // End the turn, let the automatic Orange kingdom play, and close the day report.
  const nextDay = async day => {
    const started = Date.now();
    await H.press(s, 'End Turn', { wait: 900 });
    let left = false;
    while (Date.now() - started < TURN_DEADLINE_MS) {
      const list = await names();
      if (list.includes('Continue playing')) await H.press(s, 'End Turn', { wait: 900 }); // unfinished-actions warning
      else if (list.length && !list.includes('End Turn')) {
        left = true;
        const dismiss = ['Continue', 'Done', 'Close'].find(n => list.includes(n));
        if (dismiss) await H.shot(s, `v013-68-report-day-${day}`);
        if (dismiss) await H.press(s, dismiss, { wait: 1200 });
      } else if (left) return H.authoritative(s);
      await page.waitForTimeout(250);
    }
    throw new Error(`Watchdog: day ${day} not reached in ${TURN_DEADLINE_MS / 1000}s; visible: ${JSON.stringify(await names())}`);
  };

  await test.step('occupied for one day, then the settlement pays', async () => {
    const start = await H.authoritative(s);
    const second = await nextDay(2);
    expect(second.day).toBe(2);
    expect(hamlet(second).owner).toBe(1);
    expect(hamlet(second).occupied_this_turn, 'still occupied on day 2').toBe(true);
    const third = await nextDay(3);
    expect(third.day).toBe(3);
    expect(hamlet(third).owner).toBe(1);
    expect(hamlet(third).occupied_this_turn).toBe(false);
    expect((third.gold - second.gold) - (second.gold - start.gold), 'a hamlet adds its income once occupation ends').toBe(75);
    await H.press(s, (await names()).find(n => /^Eastford/.test(n)), { wait: 1200 });
    await H.shot(s, 'v013-69-income-resumed');
  });

  // At the default zoom the map edge keeps this hero clear of the corner, so zoom in and pull the map down to bring the
  // hero beneath it. The exact geometry for every camera position is checked in tests/v013_hud_acceptance.gd.
  await test.step('#555: the open movement pad steps aside for the selected hero', async () => {
    const pad = async () => (await H.touchRegions(s)).filter(c => /^Move (North|South|East|West)/.test(c.name || ''));
    await H.press(s, (await names()).find(n => /^Aldric · \d+$/.test(n)), { wait: 1500 });
    await H.press(s, 'Show or hide the movement dial', { wait: 900 });
    const corner = await pad();
    expect(corner.length).toBe(8);
    await H.pinch(page, 50, 110);
    await H.drag(page, [60, 260], [100, 480]);
    await H.drag(page, [100, 260], [100, 480]);
    await H.shot(s, 'v013-70-pad-steps-aside');
    const aside = await pad();
    aside.forEach((c, k) => {
      expect(c.y, `${c.name} moved up, clear of the hero`).toBeLessThan(corner[k].y - 100);
      expect(c.x, `${c.name} stays at the right edge`).toBeCloseTo(corner[k].x, 0);
      expect(Math.min(c.w, c.h)).toBeGreaterThanOrEqual(43.5);
    });
  });
  expect(errors.errors).toEqual([]);
});
