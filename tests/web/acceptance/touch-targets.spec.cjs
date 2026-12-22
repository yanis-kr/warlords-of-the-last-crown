// v0.11 product acceptance: effective 44 x 44pt touch targets. The game publishes each control's drawn rectangle as a
// fraction of the window (data-rect on the accessibility mirror), so these sizes are the real post-scaling geometry at
// both iPhone portrait sizes, width AND height. A control must be at least 44pt both ways (0.5pt rounding allowance).
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');

const MIN = 43.5;

// A control cut by a scroll container is only partly reachable and is scrolled into full view before use, so only controls
// whose whole rectangle is reachable on screen are sized.
const fullyOnScreen = (c, s) => c.x >= -0.5 && c.y >= -0.5 && c.x + c.w <= s.size.width + 0.5 && c.y + c.h <= s.size.height + 0.5;

async function audit(s, screen, bag, { minCount = 2 } = {}) {
  const regions = (await H.touchRegions(s)).filter(c => !c.disabled && !c.clipped && c.w > 0 && c.h > 0 && fullyOnScreen(c, s));
  expect(regions.length, `${screen}: the mirror must publish touch regions`).toBeGreaterThanOrEqual(minCount);
  const smallest = regions.reduce((m, c) => (Math.min(c.w, c.h) < Math.min(m.w, m.h) ? c : m), regions[0]);
  for (const c of regions) {
    if (c.w < MIN || c.h < MIN) bag.push(`${screen}: "${c.name}" ${c.w.toFixed(1)} x ${c.h.toFixed(1)}pt`);
  }
  record(s, `touch targets: ${screen}`, regions.every(c => c.w >= MIN && c.h >= MIN) ? 'pass' : 'fail',
    `${regions.length} controls; smallest "${smallest.name}" ${smallest.w.toFixed(1)} x ${smallest.h.toFixed(1)}pt`);
}

test('@acceptance touch targets: every control on the major screens is at least 44 x 44pt', async ({ page, request }, testInfo) => {
  test.setTimeout(300000);
  const s = await H.start(page, request, testInfo);
  const bad = [];
  await audit(s, 'adventure map', bad, { minCount: 2 });
  await H.press(s, 'Menu', { wait: 900 });
  await audit(s, 'menu drawer', bad);
  await H.press(s, 'Close', { wait: 700 });
  await H.openCity(s);
  await audit(s, 'city hub', bad);
  await H.press(s, 'Transfer troops', { wait: 1200 });
  await audit(s, 'move troops sheet', bad);
  await H.press(s, 'Cancel move', { wait: 1000 });
  await H.openCityTab(s, 'Recruitment');
  await audit(s, 'recruitment', bad, { minCount: 8 });
  await H.openCityTab(s, 'Construction');
  await audit(s, 'construction', bad, { minCount: 10 });
  // A building card opens the building sheet, which offers the Build action.
  await H.touch(s, /^Market · /, 'Market card');
  const seen = (await H.visibleControls(s)).map(c => c.name);
  expect(seen.some(n => /^Build · \d+ gold$/.test(n)), `the building sheet must open: ${seen}`).toBe(true);
  await audit(s, 'building sheet', bad);
  await H.press(s, 'Close details', { wait: 900 });
  await H.closeCity(s);
  await H.openCity(s);
  await H.openCityTab(s, 'Tavern');
  await audit(s, 'tavern', bad);
  await H.press(s, 'City tab', { wait: 900 });
  await H.closeCity(s);
  await H.press(s, 'Warlord 1 · 1', { wait: 900 });
  await audit(s, 'hero selected map and dial', bad, { minCount: 3 });
  await H.press(s, 'Hero and army details', { wait: 1200 });
  await audit(s, 'hero and army details', bad);
  await H.press(s, 'Done', { wait: 900 });
  await H.shot(s, '70-touch-targets-final');
  expect(bad, `controls under 44 x 44pt:\n${bad.join('\n')}`).toEqual([]);
  expect(s.errors).toEqual([]);
});
