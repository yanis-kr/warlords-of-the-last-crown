const { chooseSaveSlot, restoreSlot } = require('./helpers/menu.cjs');
// iPhone portrait acceptance (TAD v0.10 #449). Canvas taps use CSS pixels on the iPhone 13 profile (390x664 viewport).
const { test, expect } = require('./helpers/test.cjs');
const { openGame, startSmallCampaign, tapAndExpectScreenChange } = require('./helpers/portrait.cjs');
const { controlNames, tapControl } = require('./helpers/menu.cjs');
const { drag, readSave } = require('./acceptance/helpers.cjs');

const END_TURN = [353, 23];
const CONFIRM_END = /^End Turn$/;
const CONTINUE_PLAYING = /^Continue playing$/;
const READY = /^Ready$/;
const SAVE_CAMPAIGN = /^Save Campaign$/;
// Roster carousel cards (v0.13): heroes at the lower left, cities beside them; the dial is hidden unless the compass is used.
const CITY_CARD = [104, 577];
const HERO_CARD_IDLE = [43, 577];
// City screen (TAD v0.13 section 7.1): buildings and buttons are touched where the game publishes their rectangles.
const BARRACKS_PLOT = /^Barracks, /;
const TAVERN_PLOT = /^Tavern, /;
const MARKET_PLOT = /^Market, /;
const HIRE_HERO = /^Hire .+ · \d+ gold$/;
const CITY_BACK = /^Back to map$/;
const START_CONSTRUCTION = /^Build · \d+ gold$/;
const GOLD_CLIP = { x: 55, y: 14, width: 150, height: 34 };

// A real touch at a point, or at the centre of the enabled control with a matching name.
async function tap(page, target, wait = 900) {
  const [x, y] = target instanceof RegExp ? await centreOf(page, target) : target;
  await page.touchscreen.tap(x, y);
  await page.waitForTimeout(wait);
}
async function centreOf(page, pattern) {
  const game = page.frames().find(f => f !== page.mainFrame());
  await game.evaluate(() => window.wotlcRefreshTouchRects && window.wotlcRefreshTouchRects());
  await page.waitForTimeout(300);
  const controls = await game.locator('#wotlc-visible-controls button[data-rect]').evaluateAll(buttons => buttons.map(b =>
    ({ name: b.getAttribute('aria-label'), disabled: b.disabled, rect: b.getAttribute('data-rect').split(',').map(Number) })));
  const found = controls.find(c => !c.disabled && pattern.test(c.name));
  expect(found, `a touchable control matching ${pattern}; visible: ${JSON.stringify(controls.map(c => c.name))}`).toBeTruthy();
  const { width, height } = page.viewportSize();
  return [(found.rect[0] + found.rect[2] / 2) * width, (found.rect[1] + found.rect[3] / 2) * height];
}
// The map screen shows the Menu button; city screens, prompts and warnings replace it.
const mapVisible = region => region.locator('xpath=ancestor::body//button[@aria-label="Menu"]');

async function changed(page, first, second) {
  return page.evaluate(async ([a, b]) => {
    const images = await Promise.all([a, b].map(async src => { const i = new Image(); i.src = src; await i.decode(); return i; }));
    const canvas = document.createElement('canvas');
    canvas.width = Math.min(images[0].width, images[1].width); canvas.height = Math.min(images[0].height, images[1].height);
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    const px = images.map(i => { ctx.drawImage(i, 0, 0, canvas.width, canvas.height); return ctx.getImageData(0, 0, canvas.width, canvas.height).data; });
    let n = 0;
    for (let i = 0; i < px[0].length; i += 4) {
      if (Math.abs(px[0][i] - px[1][i]) + Math.abs(px[0][i + 1] - px[1][i + 1]) + Math.abs(px[0][i + 2] - px[1][i + 2]) > 60) n++;
    }
    return n;
  }, [`data:image/png;base64,${first.toString('base64')}`, `data:image/png;base64,${second.toString('base64')}`]);
}

// One full human turn at the table: End Turn, confirm the unfinished-actions warning, pass the device, read the day report.
// The Kingdom Report grows with its rows, so Continue is pressed by name through the accessibility mirror.
async function pressReportContinue(page, wait = 1200) {
  const frame = page.frameLocator('iframe[title="Game"]');
  await expect.poll(() => frame.locator('#wotlc-visible-controls button[aria-label="Continue"]').count(), { timeout: 15000 }).toBeGreaterThan(0);
  await frame.locator('#wotlc-visible-controls button[aria-label="Continue"]').evaluate(b => b.click());
  await page.waitForTimeout(wait);
}

async function passTurn(page) {
  await tap(page, END_TURN);
  await tap(page, CONFIRM_END);
  await tap(page, READY, 1200);
  // Day 1 has nothing to report and opens on the map (#807).
  const report = page.frameLocator('iframe[title="Game"]').locator('#wotlc-visible-controls button[aria-label="Continue"]');
  if (await report.count()) await pressReportContinue(page);
}

test('@fast @turn End Turn warning can be canceled or confirmed, and a saved handoff stays private after reload', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(1500);
  await tap(page, END_TURN);
  await expect(mapVisible(region)).toBeHidden();
  await testInfo.attach('unfinished-actions-warning.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, CONTINUE_PLAYING);
  await expect(mapVisible(region)).toBeVisible();
  await tap(page, END_TURN);
  await tap(page, CONFIRM_END);
  await expect(mapVisible(region)).toBeHidden();
  const handoff = await page.screenshot();
  await testInfo.attach('private-handoff.png', { body: handoff, contentType: 'image/png' });
  await tap(page, SAVE_CAMPAIGN, 600);
  await chooseSaveSlot(page, frame, 1, 1500);
  // The game shows "Saving campaign…" until the browser has stored the save; reload only after that.
  const game = page.frames().find(f => f !== page.mainFrame());
  await expect.poll(async () => Boolean(await readSave(game)), { timeout: 15000, message: 'the browser must store the save' }).toBe(true);

  const manual = await readSave(game);
  const suffix = '.auto';
  await expect.poll(async () => (await readSave(game, suffix))?.state.campaign.player, { timeout: 15000 }).toBe(manual.state.campaign.player);
  await page.reload();
  const reloaded = page.frameLocator('iframe[title="Game"]');
  await expect(reloaded.locator('#status')).toBeHidden({ timeout: 60000 });
  await page.waitForTimeout(2000);
  await testInfo.attach('menu-after-reload.png', { body: await page.screenshot(), contentType: 'image/png' });
  await page.waitForTimeout(5000);  // after a reload the menu needs time to become interactive
  expect((await readSave(reloaded)).state).toEqual(manual.state);
  expect((await readSave(reloaded, suffix)).state.awaiting_handoff).toBe(true);
  await restoreSlot(page, reloaded, 'Autosave');
  await expect(mapVisible(reloaded.getByRole('region', { name: 'Adventure map' }))).toBeHidden();
  const [readyX, readyY] = await centreOf(page, READY);
  await tapAndExpectScreenChange(page, readyX, readyY, 'Ready (hot-seat handoff)', 1200);
  await expect(mapVisible(reloaded.getByRole('region', { name: 'Adventure map' }))).toBeVisible();
  expect(errors).toEqual([]);
});

test('@fast @turn Hot Seat: two players take turns on one phone and the map is hidden between them', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const names = () => controlNames(frame);
  const map = mapVisible(frame.getByRole('region', { name: 'Adventure map' }));
  await tapControl(page, frame, 'New Campaign');
  await tapControl(page, frame, 'Preview the map', { wait: 600 });
  expect(await names(), 'the preview alone can be used').toEqual(['Close']);
  await testInfo.attach('map-preview.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tapControl(page, frame, 'Close', { wait: 600 });
  await tapControl(page, frame, 'More humans', { wait: 400 });
  expect(await names()).toEqual(expect.arrayContaining(['Blue Kingdom: Human', 'Orange Kingdom: Human']));
  await testInfo.attach('hot-seat-setup.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tapControl(page, frame, 'Start Campaign', { wait: 1500 });
  await tapControl(page, frame, 'Skip Introduction', { wait: 1500 });
  for (const player of ['Blue', 'Orange']) {
    await expect.poll(names).toContain('Ready');
    await expect(map).toBeHidden();
    await testInfo.attach(`hot-seat-pass-${player}.png`, { body: await page.screenshot(), contentType: 'image/png' });
    await tapControl(page, frame, 'Ready', { wait: 1500 });
    await expect.poll(names, 'day 1 opens with a tip for each player').toEqual(expect.arrayContaining(['Hide tips', 'Continue']));
    await expect(map).toBeHidden();
    await testInfo.attach(`hot-seat-tip-${player}.png`, { body: await page.screenshot(), contentType: 'image/png' });
    await tapControl(page, frame, 'Continue', { wait: 1500 });
    await expect(map).toBeVisible();
    await testInfo.attach(`hot-seat-map-${player}.png`, { body: await page.screenshot(), contentType: 'image/png' });
    await tapControl(page, frame, 'End Turn', { wait: 1200 });
    if ((await names()).includes('Continue playing')) await tapControl(page, frame, 'End Turn', { wait: 1500 });
  }
  await expect.poll(names).toContain('Ready');
  expect(errors).toEqual([]);
});

test('@extended @settlement @mobile city scene Tavern hire returns to the capital with the new hero', async ({ page, request }, testInfo) => {
  test.setTimeout(240000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(1500);
  // Two full rounds earn the 500 gold the first hire costs.
  for (let round = 0; round < 2; round++) {
    await passTurn(page);
    await passTurn(page);
  }
  await expect(mapVisible(region)).toBeVisible();
  const treasury = await page.screenshot({ clip: GOLD_CLIP });
  await tap(page, CITY_CARD, 700);
  await tap(page, CITY_CARD, 100);
  await tap(page, CITY_CARD, 1500);
  await drag(page, [195, 400], [195, 250]);  // the lanes stay at the bottom (#888), so the lower buildings are a swipe away
  await tap(page, TAVERN_PLOT, 1200);
  await testInfo.attach('city-tavern.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, HIRE_HERO, 1200);
  await testInfo.attach('city-tavern-hired.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, CITY_BACK, 1500);
  await expect(mapVisible(region)).toBeVisible();
  await expect.poll(async () => changed(page, treasury, await page.screenshot({ clip: GOLD_CLIP }))).toBeGreaterThan(30);
  await testInfo.attach('capital-after-tavern-hire.png', { body: await page.screenshot(), contentType: 'image/png' });
  expect(errors).toEqual([]);
});

test('@extended @settlement @mobile city scene starts construction from a tapped building plot', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(1500);
  const treasury = await page.screenshot({ clip: GOLD_CLIP });
  await tap(page, CITY_CARD, 700);
  await tap(page, CITY_CARD, 100);
  await tap(page, CITY_CARD, 1500);
  const before = await page.screenshot();
  await tap(page, MARKET_PLOT, 1200);
  const detail = await page.screenshot();
  await testInfo.attach('city-market-selected.png', { body: detail, contentType: 'image/png' });
  expect(await changed(page, before, detail)).toBeGreaterThan(2000);
  await tap(page, START_CONSTRUCTION, 1200);
  await testInfo.attach('city-market-started.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, CITY_BACK, 1500);
  await expect(mapVisible(region)).toBeVisible();
  await expect.poll(async () => changed(page, treasury, await page.screenshot({ clip: GOLD_CLIP }))).toBeGreaterThan(30);
  expect(errors).toEqual([]);
});

// Synthetic multi-touch on the Godot canvas (Playwright's touchscreen only taps).
async function gesture(page, steps) {
  const frame = page.frames().find(f => f !== page.mainFrame());
  await frame.evaluate(async steps => {
    const canvas = document.querySelector('canvas');
    // Playwright's WebKit has no Touch constructor; Godot's web input only reads changedTouches (identifier, clientX/Y).
    const send = (type, points) => {
      const event = new Event(type, { bubbles: true, cancelable: true });
      Object.defineProperty(event, 'changedTouches', { value: points.map(([identifier, clientX, clientY]) => ({ identifier, clientX, clientY })) });
      canvas.dispatchEvent(event);
    };
    for (const [type, points, wait] of steps) { send(type, points); await new Promise(r => setTimeout(r, wait || 30)); }
  }, steps);
}

test('@extended @movement @mobile pinch zooms, one-finger pan moves the camera, a drag never moves the hero, tapping the hero card restores the view', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(2000);
  await tap(page, HERO_CARD_IDLE); // select the hero: the baseline is the hero-centered view the hero card restores
  await page.waitForTimeout(1200);
  const MAP = { x: 60, y: 285, width: 270, height: 270 };
  const start = await page.screenshot({ clip: MAP });
  const spread = [['touchstart', [[1, 175, 390], [2, 215, 390]]]];
  for (let i = 1; i <= 8; i++) spread.push(['touchmove', [[1, 175 - i * 8, 390], [2, 215 + i * 8, 390]]]);
  spread.push(['touchend', [[1, 111, 390], [2, 279, 390]], 400]);
  await gesture(page, spread);
  await page.waitForTimeout(600);
  const zoomed = await page.screenshot({ clip: MAP });
  await testInfo.attach('after-pinch.png', { body: await page.screenshot(), contentType: 'image/png' });
  expect(await changed(page, start, zoomed)).toBeGreaterThan(3000);

  const pan = [['touchstart', [[3, 250, 450]]]];
  for (let i = 1; i <= 10; i++) pan.push(['touchmove', [[3, 250 - i * 8, 450 - i * 6]]]);
  pan.push(['touchend', [[3, 170, 390]], 400]);
  await gesture(page, pan);
  await page.waitForTimeout(600);
  const panned = await page.screenshot({ clip: MAP });
  await testInfo.attach('after-pan.png', { body: await page.screenshot(), contentType: 'image/png' });
  expect(await changed(page, zoomed, panned)).toBeGreaterThan(3000);
  // The gestures must not have selected or moved anything: the End Turn warning still lists the unmoved hero and city.
  await tap(page, [353, 23]);
  await expect(mapVisible(region)).toBeHidden();
  await tap(page, CONTINUE_PLAYING);
  await expect(mapVisible(region)).toBeVisible();
  await tap(page, HERO_CARD_IDLE);
  await page.waitForTimeout(1200);
  expect(await changed(page, start, await page.screenshot({ clip: MAP }))).toBeLessThan(2500);
  expect(errors).toEqual([]);
});

for (const [choice, button, recovered] of [['Later leaves the relic', /^Later$/, false], ['Pick up dismisses the prompt', /^Pick up with /, true]]) {
  test(`@extended @movement @mobile tapping a relic previews the route, confirms, and the prompt: ${choice}`, async ({ page, request }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    const frame = await openGame(page, request);
    const region = await startSmallCampaign(page, frame);
    await page.waitForTimeout(2000);
    const RELIC = [103, 311]; // the centre of the relic's square beside the capital (8-tile focus span, v0.13 ribbon)
    await tap(page, HERO_CARD_IDLE); // select the hero through its roster card (the hero sits at the map centre)
    await tap(page, RELIC, 1200);
    await testInfo.attach('relic-route-preview.png', { body: await page.screenshot(), contentType: 'image/png' });
    await tap(page, RELIC, 1500);
    await expect(mapVisible(region)).toBeHidden();
    await testInfo.attach('relic-prompt.png', { body: await page.screenshot(), contentType: 'image/png' });
    await tap(page, button, 1500);
    await expect(mapVisible(region)).toBeVisible();
    // The status line is canvas text; the equipment outcome itself is asserted by the headless relic-prompt test.
    await testInfo.attach(recovered ? 'relic-picked-up.png' : 'relic-later.png', { body: await page.screenshot(), contentType: 'image/png' });
    expect(errors).toEqual([]);
  });
}

test('@extended @settlement @mobile city Recruitment tab buys troops for the hero, shows before payment who gets them, and says what one troop takes', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(1500);
  const treasury = await page.screenshot({ clip: GOLD_CLIP });
  await tap(page, CITY_CARD, 700);
  await tap(page, CITY_CARD, 100);
  await tap(page, CITY_CARD, 1500);
  await tap(page, BARRACKS_PLOT, 1200);
  const STOCK = { x: 80, y: 190, width: 95, height: 60 }; // the Spearmen row: its price, ready number and next supply
  const before = await page.screenshot({ clip: STOCK });
  await tap(page, /^More Spearmen$/, 400);
  await tap(page, /^Recruit 1 · 10 gold$/, 1200);
  const afterArmy = await page.screenshot({ clip: STOCK });
  expect(await changed(page, before, afterArmy)).toBeGreaterThan(200);
  await expect(region).toContainText('Spearmen. Each takes 1 leadership or garrison room');
  await expect(region).toContainText('Each takes 12 leadership or garrison room');
  await tap(page, /^Select all$/, 400);
  await expect(region.locator('button[aria-label^="Aldric: "][aria-label*=" joining"]').first()).toHaveAttribute('aria-label', /\d+ Spearm[ae]n, \d+ joining/);
  await expect(region).toContainText(/Leadership \d+ \/ \d+/);
  await tap(page, /^Recruit \d+ · \d+ gold$/, 1200);
  expect(await changed(page, afterArmy, await page.screenshot({ clip: STOCK }))).toBeGreaterThan(200);
  await testInfo.attach('city-recruitment-bought.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, CITY_BACK, 1500);
  await expect(mapVisible(region)).toBeVisible();
  await expect.poll(async () => changed(page, treasury, await page.screenshot({ clip: GOLD_CLIP }))).toBeGreaterThan(30);
  expect(errors).toEqual([]);
});

test('@fast @movement @mobile first touch acts: with nothing selected, two taps on a relic walk the hero there and open its prompt', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const region = await startSmallCampaign(page, frame);
  await page.waitForTimeout(2000);
  await tap(page, [103, 311], 1200); // first touch after entering the game: previews the route immediately
  await testInfo.attach('first-tap-preview.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, [103, 311], 1500); // second tap confirms; arriving opens the relic prompt
  await expect(mapVisible(region)).toBeHidden();
  expect(errors).toEqual([]);
});
