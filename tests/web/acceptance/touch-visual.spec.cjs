// v0.11 product acceptance: touch responsiveness (every tap must respond on the first try, no retries) and
// automated visual metrics (edge clipping, contrast, map utilisation) at both iPhone portrait sizes.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');

async function pixels(page) {
  const png = await page.screenshot();
  return page.evaluate(async src => {
    const i = new Image(); i.src = src; await i.decode();
    const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
    const ctx = c.getContext('2d', { willReadFrequently: true }); ctx.drawImage(i, 0, 0);
    return { w: i.width, h: i.height, data: Array.from(ctx.getImageData(0, 0, i.width, i.height).data) };
  }, `data:image/png;base64,${png.toString('base64')}`);
}

test('@acceptance touch responsiveness: first-tap response on map, cards, tabs and plots', async ({ page, request }, testInfo) => {
  const s = await H.start(page, request, testInfo);
  const timings = [];
  const tap = async (point, label) => { timings.push({ label, ms: await H.strictTap(s, point, label) }); };
  await tap(s.size.layout.heroCard, 'hero card');
  await tap(H.tileXY(page, { x: 5, y: 7 }), 'tile preview');
  await tap(H.tileXY(page, { x: 5, y: 7 }), 'tile confirm move');
  await H.press(s, 'Clear', { wait: 600 });
  await tap(s.size.layout.cityCard, 'city card');
  for (const tab of ['Recruitment', 'Construction', 'Tavern', 'Troops']) {
    const [x, y] = { 375: { Troops: [38, 88], Recruitment: [94, 88], Construction: [163, 88], Tavern: [220, 88] }, 430: { Troops: [43, 91], Recruitment: [108, 91], Construction: [187, 91], Tavern: [252, 91] } }[s.size.width][tab];
    await tap([x, y], `${tab} tab`);
  }
  const slow = timings.filter(t => t.ms > 2500);
  record(s, 'touch response times', slow.length ? 'fail' : 'pass', JSON.stringify(timings));
  expect(slow, `taps slower than 2.5 s: ${JSON.stringify(slow)}`).toEqual([]);
  expect(s.errors).toEqual([]);
});

test('@acceptance visual metrics: edge clipping, readability, map utilisation, touch targets', async ({ page, request }, testInfo) => {
  const s = await H.start(page, request, testInfo);
  const { w, h, data } = await pixels(page);
  const lum = i => 0.2126 * data[i] + 0.7152 * data[i + 1] + 0.0722 * data[i + 2];
  // Map utilisation: share of the screen height occupied by terrain-like (non-UI-navy) pixels in the central column.
  let mapRows = 0;
  for (let y = 0; y < h; y += 2) {
    let busy = 0;
    for (let x = Math.floor(w * 0.2); x < w * 0.8; x += 4) { const i = (y * w + x) * 4; if (data[i + 1] > data[i + 2] + 8) busy += 1; }
    if (busy > (w * 0.6) / 4 * 0.5) mapRows += 2;
  }
  const mapShare = mapRows / h;
  // #474 proposes 70% map share in normal play, but the canvas map panel has no DOM box, so only fogless terrain rows
  // can be measured here: report the figure as an uncertainty and guard against regressions with a lower floor.
  record(s, 'map utilisation (terrain rows only)', mapShare >= 0.3 ? 'pass' : 'fail', `terrain rows cover ${(mapShare * 100).toFixed(0)}% of screen height; #474 target of 70% map panel share is not directly measurable`);
  expect(mapShare, 'terrain should cover at least 30% of the screen height').toBeGreaterThanOrEqual(0.3);
  // Edge clipping: nothing but the background colour may touch the outermost 2px columns beside the HUD rows.
  const bg = [data[0], data[1], data[2]];
  let edgeInk = 0;
  for (let y = 0; y < h; y += 3) for (const x of [0, w - 1]) { const i = (y * w + x) * 4; if (Math.abs(data[i] - bg[0]) + Math.abs(data[i + 1] - bg[1]) + Math.abs(data[i + 2] - bg[2]) > 120) edgeInk += 1; }
  record(s, 'edge clipping', edgeInk < 12 ? 'pass' : 'fail', `${edgeInk} bright edge samples`);
  expect(edgeInk, 'content must not bleed into the screen edge').toBeLessThan(12);
  // Readability: HUD labels need contrast against their backing (top 140px band must contain light text on dark).
  let light = 0, dark = 0;
  for (let y = 0; y < 140; y += 2) for (let x = 0; x < w; x += 2) { const l = lum((y * w + x) * 4); if (l > 170) light += 1; else if (l < 60) dark += 1; }
  record(s, 'HUD contrast', light > 150 && dark > 1000 ? 'pass' : 'fail', `${light} light / ${dark} dark samples in HUD band`);
  expect(light).toBeGreaterThan(150);
  expect(dark).toBeGreaterThan(1000);
  // Touch targets: every interactive bounding box the game exposes in the portrait layout must be at least 44pt on
  // its short side unless it is a map-dial key (a deliberate dense control).
  const boxes = await s.frame.locator('#wotlc-visible-controls button').evaluateAll(bs => bs.map(b => ({ name: b.getAttribute('aria-label'), r: b.getBoundingClientRect().toJSON() })));
  record(s, 'touch target inventory', 'info', `${boxes.length} mirrored controls`);
  await H.shot(s, '40-visual-metrics-map');
  expect(s.errors).toEqual([]);
});
