// Product acceptance helpers (iPhone portrait only). Two layers are used on purpose:
//  - REAL TOUCH (page.touchscreen.tap) for the player-facing input paths, each followed by a strict check that the
//    authoritative state or the screen responded. An ignored tap fails the test; nothing is retried.
//  - SEMANTIC ACTIVATION (the game's own accessibility mirror) for flows where the point is the game outcome, so a
//    viewport-specific coordinate cannot mask a rules or state defect.
// Authoritative state is the game's own confirmed campaign save, decoded from the browser file system.
const fs = require('node:fs');
const path = require('node:path');
const { expect } = require('../helpers/test.cjs');
const { SAVE_PATH } = require('../helpers/campaign-fixture.cjs');
const { decodeCampaignSave } = require('../helpers/godot-variant.cjs');
const { openGame } = require('../helpers/portrait.cjs');
const { startRetainedCampaign } = require('../helpers/menu.cjs');

const OUT = path.resolve(__dirname, '../../../test-results/acceptance');
// Layout of the adventure map after a fresh small campaign (hero tile 5,5; the camera stays inside the map, so it is not screen-centred), measured per size and verified by
// the acceptance tests themselves (a wrong value makes the movement assertion fail).
const MAP = {
  375: { tile: 44.45, cx: 187.5, cy: 412, menu: [19, 23], drawerCampaign: [255, 557], campaignBack: [187.5, 434.5], heroCard: [37, 582], cityCard: [97, 582] },
  // iPhone 14 reference profile (v0.13): layout is re-measured by the Extra Small acceptance suite as the map is rebuilt.
  390: { tile: 46.3, cx: 195, cy: 423, menu: [19, 23], drawerCampaign: [273, 640], campaignBack: [195, 500], heroCard: [43, 757], cityCard: [104, 757] },
  430: { tile: 51.25, cx: 215, cy: 452, menu: [19, 23], drawerCampaign: [293, 789], campaignBack: [215, 589], heroCard: [34, 845], cityCard: [96, 845] },
};
const START_TILE = { x: 5, y: 5 };

function sizeOf(page) {
  const { width, height } = page.viewportSize();
  expect(height, 'iPhone portrait only').toBeGreaterThan(width);
  expect([375, 390, 430], `unsupported width ${width}`).toContain(width);
  return { width, height, layout: MAP[width], dx: (width - 390) / 2, dy: (height - 664) / 2 };
}

// Centered menu screens use the 390x664 reference coordinates shifted by half the size difference.
const centeredTap = async (page, [x, y], wait = 900) => {
  const s = sizeOf(page);
  await page.touchscreen.tap(x + s.dx, y + s.dy);
  await page.waitForTimeout(wait);
};
const absoluteTap = async (page, [x, y], wait = 900) => { await page.touchscreen.tap(x, y); await page.waitForTimeout(wait); };

function tileXY(page, tile) {
  const { layout } = sizeOf(page);
  return [layout.cx + (tile.x - START_TILE.x) * layout.tile, layout.cy + (tile.y - START_TILE.y) * layout.tile];
}

async function start(page, request, testInfo) {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  // The emulated WebKit GL driver reports these two buffer-binding warnings when the Journal legend's meshes are drawn;
  // they come from the browser driver, not game script, and appear with no gameplay effect. Every other console error still fails.
  const DRIVER_NOISE = /^WebGL: INVALID_OPERATION: (bindBuffer: element array buffers can not be bound to a different target|bufferSubData: no buffer)$/;
  page.on('console', message => { if (message.type() === 'error' && !DRIVER_NOISE.test(message.text())) errors.push(message.text()); });
  const frame = await openGame(page, request);
  const size = sizeOf(page);
  await startRetainedCampaign(page, frame); // shared-device Small campaign (compatibility specs)
  await page.waitForTimeout(2500);
  const region = frame.getByRole('region', { name: 'Adventure map' });
  await expect(frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 90000 });
  await page.waitForTimeout(1500);
  return { page, frame, region, errors, size, testInfo, shots: [] };
}

// ---- semantic layer -------------------------------------------------------------------------------------------
const visibleControls = s => s.frame.locator('#wotlc-visible-controls button').evaluateAll(
  buttons => buttons.map(b => ({ name: b.getAttribute('aria-label'), disabled: b.disabled })));
async function press(s, name, { wait = 900 } = {}) {
  // The movement dial is hidden until the compass is used (v0.13): reveal it for direction buttons.
  if (/^Move /.test(name) && name !== 'Move' && !(await visibleControls(s)).some(c => c.name === name)) {
    const compass = (await visibleControls(s)).some(c => c.name === 'Show or hide the movement dial');
    if (compass) await press(s, 'Show or hide the movement dial', { wait: 700 });
  }
  const found = await s.frame.locator('#wotlc-visible-controls button').evaluateAll((buttons, wanted) => {
    const match = buttons.find(b => b.getAttribute('aria-label') === wanted);
    if (!match) return 'missing';
    if (match.disabled) return 'disabled';
    match.click();
    return 'ok';
  }, name);
  expect(found, `control "${name}" must be present and enabled; visible: ${JSON.stringify((await visibleControls(s)).map(c => c.name))}`).toBe('ok');
  await s.page.waitForTimeout(wait);
}
// Opens a city for specs about what happens inside it: its card selects it, then the ribbon portrait opens it. The real
// double tap on the card is covered by portrait-hud.spec.cjs and v013-hud-acceptance.spec.cjs.
async function openCity(s, { wait = 1500 } = {}) {
  const named = async pattern => {
    const controls = await visibleControls(s);
    const found = controls.find(c => pattern.test(c.name));
    expect(found, `a control matching ${pattern}; visible: ${JSON.stringify(controls.map(c => c.name))}`).toBeTruthy();
    return found.name;
  };
  await press(s, await named(/^(?!Manage ).*Capital$/), { wait: 700 });
  await press(s, await named(/^Manage .*Capital$/), { wait });
}
const settlementText = s => s.frame.locator('#wotlc-visible-controls [aria-label="Settlement details"] p').allTextContents();

// ---- authoritative state --------------------------------------------------------------------------------------
async function readSave(frame, suffix = "") {
  const record = await frame.locator('body').evaluate(async (_body, savePath) => {
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open('/userfs');
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      const value = await new Promise((resolve, reject) => {
        const request = db.transaction('FILE_DATA', 'readonly').objectStore('FILE_DATA').get(savePath);
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      return value ? { stamp: new Date(value.timestamp).getTime(), bytes: Array.from(value.contents) } : null;
    } finally { db.close(); }
  }, SAVE_PATH + suffix);
  return record && { stamp: record.stamp, state: decodeCampaignSave(Uint8Array.from(record.bytes)) };
}

// Save Campaign, then Slot 1, and the question whether to replace what is there.
async function saveToSlot(s, wait = 800) {
  await press(s, 'Save Campaign', { wait: 800 });
  const slot = (await visibleControls(s)).map(c => c.name).find(n => n.startsWith('Slot 1 · '));
  expect(slot, 'saving must offer Slot 1').toBeTruthy();
  await press(s, slot, { wait });
  if (!slot.endsWith('Empty')) await press(s, 'Replace Save', { wait });
}

// Drives the ordinary Menu > Campaign > Save Campaign flow and returns the decoded, browser-confirmed snapshot.
// The menu buttons are activated through the game's accessibility mirror so a layout shift cannot change which
// button is hit; the save itself is the game's real browser save.
async function authoritative(s) {
  const before = await readSave(s.frame);
  // The Campaign entry is hidden while a hero is selected, so deselect first (the dial's Clear is enabled only then).
  const controls = await visibleControls(s);
  if (controls.some(c => c.name === 'Clear' && !c.disabled)) await press(s, 'Clear', { wait: 600 });
  await press(s, 'Menu', { wait: 900 });
  await press(s, 'Campaign', { wait: 1000 });
  await saveToSlot(s);
  await expect.poll(async () => { const now = await readSave(s.frame); return Boolean(now) && (!before || now.stamp !== before.stamp); },
    { timeout: 15000, message: 'Save Campaign did not produce a new confirmed save' }).toBe(true);
  const after = await readSave(s.frame);
  await press(s, 'Back', { wait: 1000 });
  const open = (await visibleControls(s)).map(c => c.name);
  if (open.includes('Close')) await press(s, 'Close', { wait: 700 }); // the action drawer is still open after Back
  await expect(s.region.getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 10000 });
  const c = after.state.campaign;
  const mine = c.factions[String(c.player)];
  const heroes = Object.values(mine.armies).flatMap(a => a.heroes.map(h => ({ ...h, army: a })));
  const capital = mine.capital;
  const settlements = [capital, ...Object.values(mine.captured_settlements || {})];
  return { raw: after.state, c, mine, gold: mine.gold, day: c.day, armies: mine.armies, heroes, hero: heroes[0], capital, settlements, tile: heroes[0] && heroes[0].army.tile };
}

// ---- screenshots ----------------------------------------------------------------------------------------------
async function shot(s, name) {
  await s.page.waitForTimeout(500);
  const dir = path.join(OUT, `${s.size.width}x${s.size.height}`);
  fs.mkdirSync(dir, { recursive: true });
  const file = path.join(dir, `${name}.png`);
  const png = await s.page.screenshot();
  fs.writeFileSync(file, png);
  s.shots.push({ name, file });
  fs.appendFileSync(path.join(dir, 'manifest.jsonl'), JSON.stringify({ test: s.testInfo.title, name, file: path.relative(OUT, file), at: new Date().toISOString() }) + '\n');
  await s.testInfo.attach(`${name}-${s.size.width}x${s.size.height}`, { body: png, contentType: 'image/png' });
  return png;
}

// Strict tap: the tap must change the screen; an unresponsive tap fails the test and is never retried.
async function screenDiff(page, a, b) {
  return page.evaluate(async ([x, y]) => {
    const imgs = await Promise.all([x, y].map(async src => { const i = new Image(); i.src = src; await i.decode(); return i; }));
    const c = document.createElement('canvas'); c.width = imgs[0].width; c.height = imgs[0].height;
    const ctx = c.getContext('2d', { willReadFrequently: true });
    const px = imgs.map(i => { ctx.drawImage(i, 0, 0); return ctx.getImageData(0, 0, c.width, c.height).data; });
    let n = 0;
    for (let i = 0; i < px[0].length; i += 4) if (Math.abs(px[0][i] - px[1][i]) + Math.abs(px[0][i + 1] - px[1][i + 1]) + Math.abs(px[0][i + 2] - px[1][i + 2]) > 60) n++;
    return n;
  }, [a, b].map(buf => `data:image/png;base64,${buf.toString('base64')}`));
}
async function strictTap(s, point, label, { minChange = 300, timeout = 6000 } = {}) {
  const before = await s.page.screenshot();
  const started = Date.now();
  await s.page.touchscreen.tap(point[0], point[1]);
  let changed = 0, shots = 0, shotMs = 0;
  while (Date.now() - started < timeout) {
    await s.page.waitForTimeout(150);
    const from = Date.now(), after = await s.page.screenshot();
    shots += 1;
    shotMs += Date.now() - from;
    changed = await screenDiff(s.page, before, after);
    if (changed >= minChange) {
      await s.page.waitForTimeout(500);
      s.lastTap = { shots, shotMs }; // how much of the returned time is the test's own screenshots (#594)
      return Date.now() - started;
    }
  }
  throw new Error(`Tap "${label}" at (${Math.round(point[0])}, ${Math.round(point[1])}) was ignored: only ${changed} pixels changed in ${timeout} ms (never retried)`);
}

// One human turn at the table: End Turn (confirming the unfinished-actions warning), pass the device (Ready), read the
// day report. Every canvas tap must change the screen; the day/gold effects are asserted by the callers from the save.
async function passTurn(s) {
  await press(s, 'End Turn', { wait: 1200 });
  const warning = (await visibleControls(s)).map(c => c.name);
  if (warning.includes('Continue playing')) await press(s, 'End Turn', { wait: 1500 });
  await strictTap(s, await pointOf(s, /^Ready$/), 'Ready (hot-seat handoff)', { minChange: 100 });
  // The report panel grows with its rows, so Continue is pressed by name through the accessibility mirror. Day 1 has
  // nothing to report and opens on the map (#807).
  await s.page.waitForTimeout(1500);
  if ((await visibleControls(s)).some(c => c.name === 'Continue')) await press(s, 'Continue', { wait: 1500 });
  await expect(s.region.getByRole('button', { name: 'Menu', exact: true })).toBeVisible({ timeout: 15000 });
}
// The city fills the screen with three tabs: City (the illustrated town), Build (the
// building cards) and Recruit (TAD v0.13 section 7.1). The troops of the visiting heroes and the garrison stand below City and Recruit. A finished Barracks opens Recruit and a finished Tavern opens the
// Tavern page. Buildings are touched where the game says it draws them, so every tap is a real, strict touch at any size.
const BUILD_CARD = / · (Built|Locked|\d+ days? left|From Day \d+|\d+ gold short|Available)/;
const TAB_MARKER = { Troops: /^Manage the armies here$/, Recruitment: /^(Choose troops|Recruit \d+ · \d+ gold)$/, Construction: BUILD_CARD, Tavern: /^Hire .+ · \d+ gold$/ };
const PLOTS = { Recruitment: 'Barracks', Construction: 'Market', Tavern: 'Tavern' };

// The centre of the one enabled control whose name matches, in CSS pixels.
async function pointOf(s, pattern) {
  const regions = (await touchRegions(s)).filter(c => !c.disabled && c.w > 0 && c.h > 0);
  const found = regions.find(c => pattern.test(c.name));
  expect(found, `a touchable control matching ${pattern}; touchable: ${JSON.stringify(regions.map(c => c.name))}`).toBeTruthy();
  return [found.x + found.w / 2, found.y + found.h / 2];
}
const touch = async (s, pattern, label = String(pattern)) => strictTap(s, await pointOf(s, pattern), label);
// Every control on the open screen is at least 44 x 44pt (0.5pt rounding allowance); `needed` must be among them.
async function expectTouchSize(s, screen, needed) {
  const regions = (await touchRegions(s)).filter(c => !c.disabled && !c.clipped && c.w > 0 && c.h > 0);
  expect(regions.some(c => needed.test(c.name)), `${screen} offers ${needed}: ${JSON.stringify(regions.map(c => c.name))}`).toBe(true);
  expect(regions.filter(c => c.w < 43.5 || c.h < 43.5).map(c => `${c.name} ${c.w.toFixed(1)} x ${c.h.toFixed(1)}`), `${screen}: controls under 44pt`).toEqual([]);
}
const plotPoint = (s, building) => pointOf(s, new RegExp(`^${building}, `));

async function openCityTab(s, tab) {
  if (tab === 'Construction') await touch(s, /^Build tab$/, 'Build tab');
  else {
    await press(s, 'City tab', { wait: 900 });
    if (tab !== 'Troops') {
      await strictTap(s, await plotPoint(s, PLOTS[tab]), `${PLOTS[tab]} building`);
      await s.page.waitForTimeout(700);
    }
  }
  const seen = (await visibleControls(s)).map(c => c.name);
  expect(seen.some(n => TAB_MARKER[tab].test(n)), `opening ${tab} must show its content: ${seen}`).toBe(true);
}
const closeCity = (s, { wait = 1500 } = {}) => press(s, 'Back to map', { wait });

// Effective touch regions in points, from the rectangles the game publishes (data-rect = fraction of the window, so
// canvas stretch is already applied): { name, disabled, x, y, w, h } for every mirrored control that has a rectangle.
async function touchRegions(s) {
  const { width, height } = s.size;
  await s.frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects && window.wotlcRefreshTouchRects());
  await s.page.waitForTimeout(400);
  return s.frame.locator('#wotlc-visible-controls button[data-rect]').evaluateAll((buttons, [W, H]) => buttons.map(b => {
    const [x, y, w, h, clipped] = b.getAttribute('data-rect').split(',').map(Number);
    return { name: b.getAttribute('aria-label'), disabled: b.disabled, clipped: clipped === 1, x: x * W, y: y * H, w: w * W, h: h * H };
  }), [width, height]);
}

// Synthetic multi-touch on the Godot canvas (Playwright's touchscreen only taps).
async function gesture(page, steps) {
  const frame = page.frames().find(f => f !== page.mainFrame());
  await frame.evaluate(async steps => {
    const canvas = document.querySelector('canvas');
    const send = (type, points) => {
      const event = new Event(type, { bubbles: true, cancelable: true });
      Object.defineProperty(event, 'changedTouches', { value: points.map(([identifier, clientX, clientY]) => ({ identifier, clientX, clientY })) });
      canvas.dispatchEvent(event);
    };
    for (const [type, points, wait] of steps) { send(type, points); await new Promise(r => setTimeout(r, wait || 30)); }
  }, steps);
}

// One finger rests on a control without moving, long enough to count as a hold.
async function hold(s, pattern, { wait = 800 } = {}) {
  const [x, y] = await pointOf(s, pattern);
  await gesture(s.page, [['touchstart', [[1, x, y]], wait], ['touchend', [[1, x, y]], 400]]);
  await s.page.waitForTimeout(500);
}

async function pinch(page, fromHalf, toHalf) {
  // Two fingers start `fromHalf` px either side of the centre and end `toHalf` px away (smaller = pinch in = zoom out).
  const y = 420, cx = 195;
  const steps = [['touchstart', [[1, cx - fromHalf, y], [2, cx + fromHalf, y]]]];
  for (let i = 1; i <= 8; i++) {
    const d = fromHalf + ((toHalf - fromHalf) * i) / 8;
    steps.push(['touchmove', [[1, cx - d, y], [2, cx + d, y]]]);
  }
  steps.push(['touchend', [[1, cx - toHalf, y], [2, cx + toHalf, y]], 400]);
  await gesture(page, steps);
  await page.waitForTimeout(700);
}

async function drag(page, [x1, y1], [x2, y2]) {
  const steps = [['touchstart', [[1, x1, y1]]]];
  for (let i = 1; i <= 10; i++) steps.push(['touchmove', [[1, x1 + ((x2 - x1) * i) / 10, y1 + ((y2 - y1) * i) / 10]]]);
  steps.push(['touchend', [[1, x2, y2]], 400]);
  await gesture(page, steps);
  await page.waitForTimeout(900);
}

// One finger that never rests: it sweeps between two points, one touchmove per drawn frame, for `sweeps` sweeps of
// `sweepMs`. An odd number of sweeps ends at the far point, so the map stays displaced and the caller can check that it
// moved. Resolves once the finger is moving, with `done`: a promise for the wall-clock window of the movement and the
// longest pause between two moves.
async function sweep(page, [x1, y1], [x2, y2], { sweeps = 9, sweepMs = 600 } = {}) {
  const frame = page.frames().find(f => f !== page.mainFrame());
  await frame.evaluate(() => { window.wotlcSweepMoves = 0; });
  const done = frame.evaluate(async ([x1, y1, x2, y2, sweeps, sweepMs]) => {
    const canvas = document.querySelector('canvas');
    const send = (type, clientX, clientY) => {
      const event = new Event(type, { bubbles: true, cancelable: true });
      Object.defineProperty(event, 'changedTouches', { value: [{ identifier: 1, clientX, clientY }] });
      canvas.dispatchEvent(event);
    };
    const from = Date.now();
    let last = from, moves = 0, longestPauseMs = 0;
    send('touchstart', x1, y1);
    while (last - from < sweeps * sweepMs) {
      await new Promise(requestAnimationFrame);
      const now = Date.now();
      const at = Math.min((now - from) / sweepMs, sweeps);
      const phase = at % 2, t = phase > 1 ? 2 - phase : phase;
      send('touchmove', x1 + (x2 - x1) * t, y1 + (y2 - y1) * t);
      longestPauseMs = Math.max(longestPauseMs, now - last);
      last = now; window.wotlcSweepMoves = ++moves;
    }
    send('touchend', x2, y2);
    return { from, to: last, moves, longestPauseMs };
  }, [x1, y1, x2, y2, sweeps, sweepMs]);
  await Promise.race([done, frame.waitForFunction(() => window.wotlcSweepMoves > 1)]);
  return { done };
}

module.exports = { expectTouchSize, gesture, hold, pinch, drag, sweep, openCity, touchRegions, PLOTS, BUILD_CARD, pointOf, touch, plotPoint, openCityTab, closeCity, passTurn, OUT, MAP, START_TILE, sizeOf, centeredTap, absoluteTap, tileXY, start, visibleControls, press, settlementText,
  authoritative, saveToSlot, readSave, shot, strictTap, screenDiff };
