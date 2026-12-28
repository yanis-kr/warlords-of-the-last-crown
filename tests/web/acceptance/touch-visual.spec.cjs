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
  const tap = async (point, label) => { const ms = await H.strictTap(s, point, label); timings.push({ label, ms, ...s.lastTap }); };
  // The city comes first: with the hero still visiting, the hub layout (and so each plot position) is the calibrated one.
  await tap(s.size.layout.cityCard, 'city card'); // the first tap selects the city; its ribbon portrait opens it
  const manage = (await H.visibleControls(s)).find(c => /^Manage /.test(c.name));
  expect(manage, 'the first tap on the city card selects the city').toBeTruthy();
  await H.press(s, manage.name, { wait: 1500 });
  for (const plot of ['Recruitment', 'Construction', 'Tavern']) {
    await tap(await H.plotPoint(s, H.PLOTS[plot]), `${plot} building plot`);
    if (plot === 'Construction') await H.press(s, 'Close details', { wait: 900 });
    await H.press(s, 'City tab', { wait: 1500 }); // back to the illustrated city
  }
  for (const tab of ['Build', 'Recruit', 'City']) await tap(await H.pointOf(s, new RegExp(`^${tab} tab$`)), `${tab} tab`);
  await H.closeCity(s);
  await tap(s.size.layout.heroCard, 'hero card');
  await tap(H.tileXY(page, { x: 5, y: 7 }), 'tile preview');
  await tap(H.tileXY(page, { x: 5, y: 7 }), 'tile confirm move');
  // ms contains the screenshots (shots, shotMs), their comparison and 650 ms or more of fixed waits, so it is far more than
  // the game's own response; tools/measure-tap-response.cjs measures that directly (#594).
  // An ignored tap fails the strict check regardless of time; this budget only catches a sluggish response. A hosted
  // runner renders the WebGL canvas in software, so it gets a wider budget than a developer machine.
  const budget = process.env.CI ? 6000 : 2500;
  const slow = timings.filter(t => t.ms > budget);
  record(s, 'touch response times', slow.length ? 'fail' : 'pass', JSON.stringify(timings));
  expect(slow, `taps slower than ${budget} ms: ${JSON.stringify(slow)}`).toEqual([]);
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
  // V-3 (visual): the player must SEE map across the viewport. Rows whose central band is terrain (green/teal) or drawn
  // mist count as map. Since v0.13 unexplored land is slate-grey mist (blue about 1.6 times red), never the navy of the
  // panels (blue at least 2.4 times red).
  const isMist = i => data[i + 1] > 25 && data[i + 2] >= data[i + 1] && data[i + 2] < data[i] * 1.9;
  let drawnRows = 0;
  for (let y = 0; y < h; y += 2) {
    let ground = 0, samples = 0;
    for (let x = Math.floor(w * 0.2); x < w * 0.8; x += 4) { const i = (y * w + x) * 4; samples += 1; if ((data[i + 1] >= data[i + 2] - 2 && data[i + 1] > 30) || isMist(i)) ground += 1; }
    if (ground > samples * 0.6) drawnRows += 2;
  }
  const drawnShare = drawnRows / h;
  // Lists, buttons and the message lie over the map and lower this figure, so its floor is below the 70% that the map
  // viewport itself must take (next check). The strip is 17 points higher since #862: 67.5% at 375x667, 70.0% before.
  record(s, 'drawn map extent (terrain plus fog) share of screen height', drawnShare >= 0.65 ? 'pass' : 'fail', `${(drawnShare * 100).toFixed(1)}%`);
  expect(drawnShare, 'terrain and drawn fog must cover at least 65% of the screen height').toBeGreaterThanOrEqual(0.65);
  // #474 / V-3: the map viewport (the 'Adventure map' region the game exposes) must take at least 70% of the screen height
  // at both supported sizes; fog inside it is unexplored land, not unused space. Measured from the mirrored region box.
  const fraction = await s.region.evaluate(el => el.getAttribute('data-map-viewport'));
  expect(fraction, 'the game publishes the map viewport rectangle on its accessibility mirror').toBeTruthy();
  const [, , fw, fh] = fraction.split(',').map(Number);
  const box = { width: fw * s.size.width, height: fh * s.size.height };
  const share = fh;
  record(s, 'map viewport share of screen height', share >= 0.7 ? 'pass' : 'fail', `${(share * 100).toFixed(1)}% (${Math.round(box.height)} of ${s.size.height} css px, board rectangle)`);
  expect(share, 'the map viewport must occupy at least 70% of the screen height').toBeGreaterThanOrEqual(0.7);
  expect(box.width, 'and the full width').toBeGreaterThanOrEqual(s.size.width - 24);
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
  // The mirror's boxes are not the game's geometry, so measure the gold End Turn button in the pixels: its height in
  // points must meet the 44pt touch target (the touch height follows the phone, not a fixed 44 logical px).
  const pxPerPt = w / s.size.width;
  let top = -1, bottom = -1;
  for (let y = 0; y < Math.min(h, 260); y += 1) {
    let gold = 0;
    for (let x = Math.floor(w * 0.8); x < w * 0.98; x += 3) { const i = (y * w + x) * 4; if (data[i] > 190 && data[i + 1] > 140 && data[i + 2] < 110) gold += 1; }
    if (gold > 8) { if (top < 0) top = y; bottom = y; }
  }
  const endTurnPt = (bottom - top + 1) / pxPerPt;
  // The drawn gold face is a pixel estimate (borders and shadow blur it), so it is informational; the 44pt touch rule is
  // asserted from the game's own geometry in touch-targets.spec.cjs and here for End Turn.
  record(s, 'End Turn drawn gold face', 'info', `${endTurnPt.toFixed(1)}pt measured from pixels`);
  const endTurn = await H.touchRegions(s);
  const end = endTurn.find(c => c.name === 'End Turn');
  expect(end, 'End Turn must publish its touch region').toBeTruthy();
  record(s, 'End Turn touch region', end.w >= 43.5 && end.h >= 43.5 ? 'pass' : 'fail', `${end.w.toFixed(1)} x ${end.h.toFixed(1)}pt (target 44 x 44)`);
  expect(end.h, 'End Turn touch height').toBeGreaterThanOrEqual(43.5);
  expect(end.w, 'End Turn touch width').toBeGreaterThanOrEqual(43.5);
  await H.shot(s, '40-visual-metrics-map');
  expect(s.errors).toEqual([]);
});
