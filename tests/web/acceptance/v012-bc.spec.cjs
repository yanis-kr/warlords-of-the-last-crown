// v0.12 Milestones B/C acceptance (iPhone portrait emulation, WebKit): the city Troops screen with the transfer
// controls, the hero card and the Journal legend. Screenshots are written for independent inspection at both sizes.
// Battle presenter and victory summary are covered headless (tests/v012_milestone_c_acceptance.gd) because reaching
// them through touch needs a long scripted campaign.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');

const names = async s => (await H.visibleControls(s)).map(c => c.name);

test('@acceptance v0.12 B: city Troops screen, hero card and Journal legend', async ({ page, request }, testInfo) => {
  test.setTimeout(300000);
  const s = await H.start(page, request, testInfo);

  await test.step('The Troops screen shows the hero and the garrison with their troops', async () => {
    await H.openCity(s);
    await H.openCityTab(s, 'Troops');
    await H.shot(s, 'v012b-01-city-troops');
    const seen = await names(s);
    expect(seen).toContain('Manage the armies here');
    expect(seen.some(n => /^Aldric, [\d.]+ moves left$/.test(n || '')), `the hero's lane: ${seen}`).toBe(true);
    expect(seen).toContain('Garrison');
    for (const c of await H.touchRegions(s)) {
      if (c.disabled || !c.w || !c.h) continue;
      expect(c.h, `${c.name} touch height`).toBeGreaterThanOrEqual(43.5);
    }
    await H.closeCity(s);
  });

  await test.step('The Journal explains the map markers', async () => {
    await H.press(s, 'Menu', { wait: 900 });
    await H.press(s, 'Journal', { wait: 1500 });
    await H.shot(s, 'v012b-02-journal-legend');
    // The legend is drawn on the canvas (not mirrored as text); the screenshot is inspected, Back proves the Journal is open.
    expect(await names(s)).toContain('Back');
    await H.press(s, 'Back', { wait: 900 });
  });
  expect(s.errors).toEqual([]);
});
