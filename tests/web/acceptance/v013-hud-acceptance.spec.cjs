// v0.13 Milestone A HUD acceptance (iPhone 14, 390x844, emulated WebKit; physical-device approval stays with the owner, #463).
// Captures real screenshots of the Raven Crown adventure HUD and validates the actual rendered geometry through the
// rectangles the game publishes for every control (data-rect): nothing clipped or off screen, every enabled control is a
// real 44pt target, no two controls overlap, and the carousels, top bar and compass sit where 01-map.png puts them.
//
// Two scenarios: the default Extra Small campaign straight from New Campaign, and the deterministic Raven showcase
// fixture (generate_browser_campaign_save.gd) with seven heroes whose remaining movement is 6, 12, 1, 9, 0, 15 and 3
// points plus four owned cities, so both carousels overflow and every movement-frame band is on screen.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { pinch, drag } = H;
const { openGame } = require('../helpers/portrait.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');
const { framePacing } = require('../helpers/frame-pacing.cjs');

test.setTimeout(420000);
const MIN = 43.5;

// Controls that may legitimately overlap because one sits on top of the other by design.
const OVERLAP_OK = name => /^(Move |Map |Zoom)/.test(name || '');

async function regions(s) {
  return (await H.touchRegions(s)).filter(c => c.w > 0 && c.h > 0);
}

// Geometry audit of the current screen. Returns the regions so callers can make layout-specific assertions.
async function audit(s, label) {
  const all = await regions(s);
  const live = all.filter(c => !c.disabled);
  const { width, height } = s.size;
  const problems = [];
  for (const c of live) {
    if (c.clipped) problems.push(`${label}: "${c.name}" is clipped`);
    if (c.x < -0.5 || c.y < -0.5 || c.x + c.w > width + 0.5 || c.y + c.h > height + 0.5) {
      problems.push(`${label}: "${c.name}" leaves the screen (${c.x.toFixed(0)},${c.y.toFixed(0)} ${c.w.toFixed(0)}x${c.h.toFixed(0)})`);
    }
    if (c.w < MIN || c.h < MIN) problems.push(`${label}: "${c.name}" is only ${c.w.toFixed(1)} x ${c.h.toFixed(1)}pt`);
  }
  for (let i = 0; i < live.length; i++) {
    for (let j = i + 1; j < live.length; j++) {
      const a = live[i], b = live[j];
      if (OVERLAP_OK(a.name) && OVERLAP_OK(b.name)) continue;
      const ox = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
      const oy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
      if (ox > 2 && oy > 2 && ox * oy > 0.2 * Math.min(a.w * a.h, b.w * b.h)) {
        problems.push(`${label}: "${a.name}" overlaps "${b.name}" by ${ox.toFixed(0)}x${oy.toFixed(0)}pt`);
      }
    }
  }
  expect(problems, problems.join('\n')).toEqual([]);
  return live;
}

const find = (list, name) => list.find(c => c.name === name);

async function openShowcase(page, request, testInfo) {
  const fixture = path.resolve(__dirname, '../../../build/test-fixtures/raven-showcase.save');
  expect(fs.existsSync(fixture), 'raven-showcase fixture must be generated (generate_browser_campaign_save.gd)').toBe(true);
  const { width: w, height: h } = page.viewportSize();
  await page.setViewportSize({ width: 390, height: 664 }); // the fixture seeding flow is laid out for 390x664, then resized
  await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
  const size = H.sizeOf(page);
  const s = { page, size, testInfo, shots: [], errors: [] };
  s.frame = await (async () => { for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) return f; return page.mainFrame(); })();
  await page.waitForTimeout(1500);
  return s;
}

test('@acceptance v0.13 HUD: default Extra Small campaign, selected hero, compass dial', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844');
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  await H.centeredTap(page, [195, 323], 2500); // New Campaign starts immediately
  await H.centeredTap(page, [260, 403], 3000); // Skip Introduction
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 90000 });
  await page.waitForTimeout(1500);
  const s = { page, frame, size: H.sizeOf(page), testInfo, shots: [], errors };
  expect(s.size.width).toBe(390);
  expect(s.size.height).toBe(844);

  await test.step('initial campaign: top bar, empty ribbon, two carousels, no dial', async () => {
    await H.shot(s, 'v013-01-initial-campaign');
    const live = await audit(s, 'initial');
    const menu = find(live, 'Menu'), end = find(live, 'End Turn');
    expect(menu, 'Menu button').toBeTruthy();
    expect(end, 'End Turn button').toBeTruthy();
    expect(menu.x).toBeLessThan(60); expect(menu.y).toBeLessThan(60);
    expect(end.x + end.w).toBeGreaterThan(390 - 60); expect(end.y).toBeLessThan(60);
    const names = live.map(c => c.name);
    expect(names.some(n => /^Move /.test(n)), 'the dial is hidden by default').toBe(false);
    expect(names).not.toContain('Artifacts');
    expect(names).not.toContain('Details');
    const heroCard = live.find(c => /^Warlord 1 · \d+$/.test(c.name));
    const cityCard = live.find(c => /Capital/.test(c.name || ''));
    expect(heroCard, 'hero carousel card').toBeTruthy();
    expect(cityCard, 'city carousel card').toBeTruthy();
    expect(heroCard.x).toBeLessThan(cityCard.x);
    expect(heroCard.y).toBeGreaterThan(844 * 0.5);
    expect(cityCard.y).toBeGreaterThan(844 * 0.5);
    expect(heroCard.x + heroCard.w).toBeLessThan(cityCard.x + 1);
  });

  await test.step('selected hero: portrait opens details, six slots, compass', async () => {
    await H.press(s, 'Warlord 1 · 1', { wait: 1200 });
    await H.shot(s, 'v013-02-selected-hero');
    const live = await audit(s, 'selected hero');
    const figure = find(live, 'Hero and army details');
    const compass = find(live, 'Show or hide the movement dial');
    expect(figure, 'selected portrait is the Hero Details control').toBeTruthy();
    expect(compass, 'compass toggle').toBeTruthy();
    expect(figure.y).toBeLessThan(160); // the ribbon sits directly under the top bar
    expect(compass.x).toBeGreaterThan(390 * 0.6);
    expect(compass.y).toBeGreaterThan(844 * 0.5);
    expect(live.some(c => /^Move /.test(c.name))).toBe(false);
  });

  await test.step('compass reveals the dial and hides it again', async () => {
    await H.press(s, 'Show or hide the movement dial', { wait: 900 });
    await H.shot(s, 'v013-03-dial-expanded');
    const live = await audit(s, 'dial expanded');
    const dirs = live.filter(c => /^Move (North|South|East|West)/.test(c.name));
    expect(dirs.length, 'direction targets').toBeGreaterThanOrEqual(2);
    for (const c of dirs) expect(c.x + c.w).toBeLessThanOrEqual(390.5);
    await H.press(s, 'Show or hide the movement dial', { wait: 900 });
    await H.shot(s, 'v013-04-dial-hidden');
    expect((await regions(s)).some(c => /^Move /.test(c.name))).toBe(false);
  });

  await test.step('#545: the painted map keeps drawing (frame pacing recorded, emulated)', async () => {
    const still = await framePacing(page);
    const MAP = { x: 200, y: 180, width: 175, height: 560 }; // map only: right of the hero carousel
    const before = await page.screenshot({ clip: MAP });
    const sweeping = await H.sweep(page, [250, 500], [140, 400]);
    const sampleFrom = Date.now();
    const panning = await framePacing(page);
    const sampleTo = Date.now();
    const finger = await sweeping.done;
    expect(finger.from, 'the finger moves before the sample starts').toBeLessThanOrEqual(sampleFrom);
    expect(finger.to, 'the finger still moves when the sample ends').toBeGreaterThanOrEqual(sampleTo);
    await page.waitForTimeout(900);
    const moved = await H.screenDiff(page, before, await page.screenshot({ clip: MAP }));
    const stats = { profile: testInfo.project.name, map: still, mapWhilePanning: { ...panning, touchMoves: finger.moves, longestPauseMs: finger.longestPauseMs, changedMapPixels: moved } };
    await drag(page, [140, 400], [250, 500]);
    await testInfo.attach('map-render-performance.json', { body: JSON.stringify(stats, null, 2), contentType: 'application/json' });
    console.log('map-render-performance', JSON.stringify(stats));
    for (const run of [stats.map, stats.mapWhilePanning]) {
      expect(run.frames).toBeGreaterThan(8); // stalled-renderer check only, as in render-performance.spec.cjs
      expect(run.medianMs).toBeLessThan(250);
    }
    // Animated scenery alone changes about 2% of these pixels (measured with the finger held still).
    expect(moved, 'the finger panned the map').toBeGreaterThan(0.1 * 175 * 560 * 9);
  });

  await test.step('portrait opens Hero Details and Done returns to the map', async () => {
    await H.press(s, 'Hero and army details', { wait: 1200 });
    await H.shot(s, 'v013-05-hero-details');
    await H.press(s, 'Done', { wait: 900 });
    await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible();
  });

  const touch = async (name, wait = 1200) => {
    const region = (await regions(s)).find(c => (name instanceof RegExp ? name.test(c.name || '') : c.name === name) && !c.disabled);
    expect(region, `touch target ${name}`).toBeTruthy();
    await page.touchscreen.tap(region.x + region.w / 2, region.y + region.h / 2);
    await page.waitForTimeout(wait);
    return region;
  };

  await test.step('a real touch on a troop slot opens its stack card, and Close hides it', async () => {
    const slot = await touch(/^Spearmen x\d+$/);
    expect(slot.w).toBeGreaterThanOrEqual(MIN); expect(slot.h).toBeGreaterThanOrEqual(MIN);
    await H.shot(s, 'v013-06-stack-card');
    const live = await audit(s, 'stack card');
    expect(find(live, 'Close unit card'), 'stack card is open').toBeTruthy();
    await touch('Close unit card', 900);
    expect(find(await regions(s), 'Close unit card'), 'stack card is closed').toBeFalsy();
  });

  await test.step('city card: one touch selects it, a double touch opens City Details', async () => {
    const isCard = /^(?!Manage ).*Capital/;
    const menu = find(await regions(s), 'Menu');
    await touch(isCard);
    await H.shot(s, 'v013-07-selected-city');
    const live = await audit(s, 'selected city');
    expect(live.some(c => /^Manage .*Capital/.test(c.name)), 'the ribbon shows the city').toBe(true);
    expect(find(live, 'End Turn'), 'one touch leaves the map open').toBeTruthy();
    expect(find(live, 'Menu').y).toBeCloseTo(menu.y, 0);
    const card = live.find(c => isCard.test(c.name));
    const at = [card.x + card.w / 2, card.y + card.h / 2];
    const started = Date.now();
    await page.touchscreen.tap(...at);
    await page.waitForTimeout(120);
    await page.touchscreen.tap(...at);
    const interval = Date.now() - started; // the game accepts 450 ms after the first touch is answered
    await page.waitForTimeout(1500);
    await H.shot(s, 'v013-08-city-details');
    expect(find(await regions(s), 'End Turn'), `a double touch (${interval} ms) opens City Details`).toBeFalsy();
    await H.closeCity(s);
  });
  expect(errors).toEqual([]);
});

test('@acceptance v0.13 HUD showcase: carousels, movement frame at 0-15 MP, zoom extremes', async ({ page, request }, testInfo) => {
  test.skip(testInfo.project.name !== 'iphone14-390x844');
  const s = await openShowcase(page, request, testInfo);
  expect(s.size.width).toBe(390);
  expect(s.size.height).toBe(844);

  await test.step('both carousels overflow: five heroes and four cities, arrows enabled', async () => {
    await H.shot(s, 'v013-10-showcase-carousels');
    const live = await audit(s, 'showcase');
    const heroes = live.filter(c => /^(Warlord|Warden|Ranger) \d+ · \d+$/.test(c.name));
    const cities = live.filter(c => /Capital|Eastford|Westford|Northbank/.test(c.name || '') && !/scroll/.test(c.name));
    expect(heroes.length, 'visible hero cards (cap 5)').toBeGreaterThanOrEqual(3);
    expect(heroes.length).toBeLessThanOrEqual(5);
    expect(cities.length, 'visible city cards (cap 4)').toBeGreaterThanOrEqual(2);
    expect(cities.length).toBeLessThanOrEqual(4);
    const all = await regions(s);
    const heroesDown = find(all, 'Heroes, scroll down');
    expect(heroesDown, 'hero carousel scroll-down chevron').toBeTruthy();
    expect(heroesDown.disabled, 'seven heroes overflow the five-card carousel').toBe(false);
    // Scrolling reveals the remaining heroes, then the chevron disables at the end.
    for (let i = 0; i < 6; i++) {
      const now = find(await regions(s), 'Heroes, scroll down');
      if (!now || now.disabled) break;
      await H.press(s, 'Heroes, scroll down', { wait: 500 });
    }
    await H.shot(s, 'v013-11-showcase-heroes-scrolled');
    await audit(s, 'heroes scrolled');
    expect(find(await regions(s), 'Heroes, scroll down').disabled, 'chevron disables at the end of the list').toBe(true);
  });

  // The fixture sets the remaining movement of seven heroes to exactly these points (ring bands: red <=3, yellow <=6, green <=12, purple pass beyond 12).
  const heroes = [['Warlord 1 · 1', 6], ['Warden 2 · 1', 12], ['Ranger 3 · 1', 1], ['Warlord 4 · 1', 9], ['Ranger 5 · 1', 0], ['Warden 6 · 1', 15], ['Warlord 7 · 1', 3]];
  for (const [name, mp] of heroes) {
    await test.step(`movement frame at ${mp} MP (${name})`, async () => {
      // Scroll the carousel back to the top, then until the card is on screen.
      for (let i = 0; i < 6 && !find(await regions(s), name); i++) {
        const up = find(await regions(s), 'Heroes, scroll up');
        if (up && !up.disabled) await H.press(s, 'Heroes, scroll up', { wait: 300 });
      }
      for (let i = 0; i < 6 && !find(await regions(s), name); i++) {
        const down = find(await regions(s), 'Heroes, scroll down');
        if (down && !down.disabled) await H.press(s, 'Heroes, scroll down', { wait: 300 });
      }
      await H.press(s, name, { wait: 1300 });
      await H.shot(s, `v013-2${String(mp).padStart(2, '0')}-movement-${mp}mp`);
      await audit(s, `movement ${mp} MP`);
    });
  }

  await test.step('the default zoom keeps every control reachable', async () => {
    await H.press(s, 'Warlord 1 · 1', { wait: 1200 });
    await H.shot(s, 'v013-30-zoom-default');
    await audit(s, 'zoom default');
  });

  const listShown = async heading => Boolean(find(await regions(s), `${heading}, scroll down`));
  await test.step('a swipe on the hero carousel scrolls it and never pans the map or changes the selection', async () => {
    const MAP = { x: 200, y: 180, width: 175, height: 560 };
    const selected = () => s.frame.locator('#wotlc-visible-controls button[aria-pressed="true"]')
      .evaluateAll(buttons => buttons.map(b => b.getAttribute('aria-label')).filter(name => / · \d+$/.test(name)));
    expect(find(await regions(s), 'Heroes, scroll up').disabled, 'the list starts at its top').toBe(true);
    expect(await selected()).toEqual(['Warlord 1 · 1']);
    const before = await page.screenshot({ clip: MAP });
    const card = find(await regions(s), 'Warden 2 · 1');
    const at = [card.x + card.w / 2, card.y + card.h / 2];
    await drag(page, at, [at[0], at[1] - 90]);
    const after = await regions(s);
    expect(find(after, 'Heroes, scroll up').disabled, 'the swipe scrolled the list').toBe(false);
    expect(await H.screenDiff(page, before, await page.screenshot({ clip: MAP })), 'changed map pixels').toBeLessThan(0.03 * 175 * 560 * 9);
    for (let i = 0; i < 6 && !find(await regions(s), 'Heroes, scroll up').disabled; i++) await H.press(s, 'Heroes, scroll up', { wait: 500 });
    expect(await selected(), 'the swipe did not select another hero').toEqual(['Warlord 1 · 1']);
  });

  await test.step('a carousel becomes a chip while the route lies beneath it, and follows every pan', async () => {
    await page.touchscreen.tap(290, 549); // the road south of the capital: the first tap previews the route
    await page.waitForTimeout(1200);
    expect(find(await regions(s), 'Show the city list'), 'the route is clear of the carousels').toBeFalsy();
    await drag(page, [340, 440], [150, 440]);
    await H.shot(s, 'v013-33-route-beneath-carousel');
    const live = await audit(s, 'route beneath the city carousel');
    expect(find(live, 'Show the city list'), 'the city carousel gave way').toBeTruthy();
    expect(await listShown('Cities')).toBe(false);
    await drag(page, [150, 440], [340, 440]);
    expect(find(await regions(s), 'Show the city list'), 'panned clear: no chip').toBeFalsy();
    expect(await listShown('Cities'), 'panned clear: the carousel is back').toBe(true);
    await drag(page, [340, 440], [150, 440]);
    const chip = find(await regions(s), 'Show the city list');
    expect(chip, 'panned beneath again').toBeTruthy();
    await page.touchscreen.tap(chip.x + chip.w / 2, chip.y + chip.h / 2);
    await page.waitForTimeout(900);
    expect(await listShown('Cities'), 'a touch on the chip opens the list').toBe(true);
    await H.shot(s, 'v013-34-carousel-reopened');
  });

  await test.step('minimum and maximum zoom keep every control reachable', async () => {
    await H.press(s, 'Warlord 1 · 1', { wait: 1200 });
    await pinch(s.page, 150, 20); // pinch in to the full-map minimum
    await pinch(s.page, 150, 20);
    await H.shot(s, 'v013-31-zoom-minimum');
    await audit(s, 'zoom minimum');
    await pinch(s.page, 20, 150); // spread out to the closest zoom
    await pinch(s.page, 20, 150);
    await pinch(s.page, 20, 150);
    await pinch(s.page, 20, 150);
    await H.shot(s, 'v013-32-zoom-maximum');
    await audit(s, 'zoom maximum');
  });
  expect(s.errors).toEqual([]);
});
