const { test, expect } = require('./helpers/test.cjs');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

const remoteURL = process.env.WARLORDS_WEB_URL
  ? new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href
  : null;

async function prepareTarget(request) {
  if (!remoteURL) {
    await request.get('/deploy');
    return;
  }
  const manifest = await request.get(new URL('version.json', remoteURL).href, { headers: { 'Cache-Control': 'no-cache' } });
  expect(manifest.ok()).toBeTruthy();
  expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
}

async function openGame(page) {
  await page.goto(remoteURL || '/game/');
  const frame = await waitForGame(page);
  await expect.poll(() => screenText(page, { x: 368, y: 158, width: 108, height: 24 })).toBeGreaterThan(110);
  await page.mouse.click(423, 173);
  return frame;
}

async function waitForGame(page) {
  const frame = page.frameLocator('iframe[title=Game]');
  await expect(frame.locator('#canvas')).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 45000 });
  return frame;
}

async function reloadSavedHandoff(page, heading) {
  await page.reload();
  await waitForGame(page);
  const continueButton = { x: 368, y: 207, width: 108, height: 24 };
  await expect.poll(() => screenText(page, continueButton), { timeout: 40000 }).toBeGreaterThan(110);
  await page.mouse.click(423, 223);
  await expect.poll(async () => captionDifference(await handoffHeading(page), heading)).toBeLessThan(130);
}

function handoffHeading(page) {
  return screenColumns(page, { x: 306, y: 158, width: 232, height: 30 });
}

async function screenColumns(page, clip, threshold = 135) {
  // Sample the visible Godot caption without depending on identical font antialiasing.
  const png = await page.screenshot({ clip, scale: 'css' });
  return page.evaluate(async ({ encoded, threshold }) => {
    const image = new Image();
    image.src = 'data:image/png;base64,' + encoded;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = image.width;
    canvas.height = image.height;
    const pixels = canvas.getContext('2d', { willReadFrequently: true });
    pixels.drawImage(image, 0, 0);
    const rgba = pixels.getImageData(0, 0, image.width, image.height).data;
    const columns = Array(image.width).fill(0);
    for (let i = 0; i < rgba.length; i += 4) {
      if (rgba[i] > threshold) columns[(i / 4) % image.width]++;
    }
    return columns;
  }, { encoded: png.toString('base64'), threshold });
}

function captionDifference(first, second) {
  return first.reduce((total, value, i) => total + Math.abs(value - second[i]), 0);
}

async function screenText(page, clip, threshold = 135) {
  const columns = await screenColumns(page, clip, threshold);
  return columns.reduce((total, count) => total + count, 0);
}

async function playerStatus(page) {
  return Math.max(
    await screenText(page, { x: 620, y: 52, width: 212, height: 33 }),
    await screenText(page, { x: 8, y: 14, width: 180, height: 42 }),
  );
}

async function passIntroduction(page, control = 'begin', touch = false) {
  // A new campaign opens with the story; both Begin Campaign and Skip Introduction lead to the first turn.
  const begin = { x: 280, y: 281, width: 108, height: 17 };
  const skip = { x: 452, y: 281, width: 116, height: 17 };
  await expect.poll(async () => Math.min(await screenText(page, begin), await screenText(page, skip)), { timeout: 40000 })
    .toBeGreaterThan(200);
  const x = control === 'skip' ? 510 : 334;
  if (touch) await page.touchscreen.tap(x, 289);
  else await page.mouse.click(x, 289);
}

async function confirmEndTurnWarning(page, touch = false) {
  await expect.poll(() => screenText(page, { x: 355, y: 88, width: 135, height: 22 })).toBeGreaterThan(100);
  if (touch) await page.touchscreen.tap(423, 292);
  else await page.mouse.click(423, 292);
}

async function requestEndTurn(page, touch = false, testInfo = null) {
  const { width } = page.viewportSize();
  const activate = (x, y) => touch ? page.touchscreen.tap(x, y) : page.mouse.click(x, y);
  const legacyStatus = await screenText(page, { x: 620, y: 52, width: 212, height: 33 });
  const v09Status = await screenText(page, { x: 8, y: 14, width: 180, height: 42 });
  // Select the coordinate from the rendered profile. This avoids treating
  // unrelated map text as a successful warning after a stale coordinate tap.
  if (v09Status > legacyStatus) await activate(width - 48, 35);
  else await activate(729, 175);
  if (testInfo) {
    const screenshot = testInfo.outputPath('end-turn-warning.png');
    await page.screenshot({ path: screenshot });
    await testInfo.attach('end-turn-warning', { path: screenshot, contentType: 'image/png' });
  }
}

async function endTurn(page, touch = false, testInfo = null) {
  // Keep the assertion compatible with the old right-aligned HUD and the v0.9
  // left-aligned persistent status strip.
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  await requestEndTurn(page, touch, testInfo);
  await confirmEndTurnWarning(page, touch);
}

async function readHandoffHeading(page) {
  let heading;
  await expect.poll(async () => {
    heading = await handoffHeading(page);
    return heading.reduce((total, count) => total + count, 0);
  }).toBeGreaterThan(200);
  return heading;
}

async function acknowledgeNewDayReport(page, testInfo, browserName, label) {
  const screenshot = testInfo.outputPath(`daily-report-${label}-${browserName}.png`);
  await page.screenshot({ path: screenshot });
  await testInfo.attach(`daily-report-${label}-${browserName}`, { path: screenshot, contentType: 'image/png' });
  // The report focuses its Continue button on open. Activate that focus target
  // so the canvas acceptance does not encode the button's responsive position.
  await page.keyboard.press('Enter');
}

test('@fast @save @turn browser-confirmed saves survive immediate reload and keep the handoff private', async ({ page, request }, testInfo) => {
  // Boots the game four times (initial load plus three reloads); mobile WebKit needs more than the default budget.
  test.setTimeout(240000);
  await prepareTarget(request);
  const frame = await openGame(page);
  const newCampaign = { x: 325, y: 139, width: 196, height: 22 };
  await expect.poll(() => screenText(page, newCampaign)).toBeGreaterThan(160);
  await page.mouse.click(423, 150);
  await passIntroduction(page);
  await endTurn(page, false, testInfo);
  const orcHandoff = await readHandoffHeading(page);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, orcHandoff);
  await page.mouse.click(356, 222);
  await acknowledgeNewDayReport(page, testInfo, testInfo.project.name, 'resumed-orc');

  await endTurn(page);
  const humanHandoff = await readHandoffHeading(page);
  expect(captionDifference(humanHandoff, orcHandoff)).toBeGreaterThan(80);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, humanHandoff);

  await page.mouse.click(356, 222);
  await acknowledgeNewDayReport(page, testInfo, testInfo.project.name, 'resumed-human');
  await endTurn(page);
  await readHandoffHeading(page);
  await frame.locator('body').evaluate(() => {
    const put = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function (value, key) {
      const request = put.call(this, value, key);
      if (this.name === 'FILE_DATA' && typeof key === 'string' && key.endsWith('/campaign.save')) {
        this.transaction.abort();
      }
      return request;
    };
  });
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'unconfirmed', { timeout: 10000 });
  await reloadSavedHandoff(page, humanHandoff);
});

test.describe('tutorial opening in landscape', () => {
  test.use({ hasTouch: true });

  test('game surface renders within simulated landscape safe areas', async ({ page, request }, testInfo) => {
    await prepareTarget(request);
    await page.goto(remoteURL || '/game/');
    await page.evaluate(() => {
      const root = document.documentElement;
      for (const [side, value] of Object.entries({ top: 4, right: 36, bottom: 21, left: 47 })) {
        root.style.setProperty('--game-safe-' + side, value + 'px');
      }
    });
    await waitForGame(page);
    const frame = page.locator('iframe[title=Game]');
    await expect.poll(() => frame.boundingBox()).toMatchObject({ x: 47, y: 4, width: 761, height: 365 });
    // The launcher canvas appears before Godot has left its engine splash.
    // This semantic region is emitted by the game scene after it initializes.
    await expect(page.frameLocator('iframe[title=Game]').locator('#wotlc-visible-controls'))
      .toBeAttached({ timeout: 45000 });
    const screenshot = testInfo.outputPath('landscape-safe-area-render.png');
    await page.screenshot({ path: screenshot });
    await testInfo.attach('landscape-safe-area-render', { path: screenshot, contentType: 'image/png' });
  });

  test('@fast @combat @mobile touch controls resolve the first battle and reach the next tutorial step', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);

    const startButton = { x: 285, y: 311, width: 120, height: 22 };
    await expect.poll(() => screenText(page, startButton), { timeout: 40000 }).toBeGreaterThan(120);
    await page.touchscreen.tap(345, 323);

    // The exported Godot canvas exposes the lesson visually.
    const lesson = { x: 12, y: 22, width: 440, height: 18 };
    await expect.poll(() => screenText(page, lesson)).toBeGreaterThan(180);
    const opening = await screenColumns(page, lesson);
    const heroPortrait = { x: 18, y: 175, width: 52, height: 48 };
    const heroBefore = await screenColumns(page, heroPortrait);
    await page.touchscreen.tap(200, 335);
    await page.screenshot({ path: testInfo.outputPath('lesson-hero-selected.png') });
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), opening)).toBeGreaterThan(120);

    const approach = await screenColumns(page, lesson);
    const movementPrompt = await screenColumns(page, lesson);
    await page.touchscreen.tap(446, 267);
    await page.screenshot({ path: testInfo.outputPath('tutorial-after-approach.png') });
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), movementPrompt)).toBeGreaterThan(120);
    await page.waitForTimeout(1200);
    await page.screenshot({ path: testInfo.outputPath('tutorial-settled.png') });
    await page.touchscreen.tap(461, 267);
    await page.screenshot({ path: testInfo.outputPath('tutorial-attack-selected.png') });

    const attackButton = { x: 535, y: 320, width: 285, height: 48 };
    await expect.poll(() => screenText(page, attackButton)).toBeGreaterThan(120);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), approach)).toBeGreaterThan(120);
    await page.screenshot({ path: testInfo.outputPath(`attack-dialog-${browserName}.png`) });
    const dialogHeading = { x: 245, y: 65, width: 360, height: 34 };
    await expect.poll(() => screenText(page, dialogHeading)).toBeGreaterThan(120);
    const confirmationLesson = await screenColumns(page, lesson);
    await page.touchscreen.tap(220, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), confirmationLesson)).toBeGreaterThan(120);
    await page.touchscreen.tap(461, 267);
    await expect.poll(() => screenText(page, dialogHeading)).toBeGreaterThan(120);
    await page.touchscreen.tap(620, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), confirmationLesson)).toBeGreaterThan(120);
    await page.waitForTimeout(1000);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-after-battle-${browserName}.png`) });
    await page.touchscreen.tap(510, 323);
    await page.waitForTimeout(500);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-after-report-${browserName}.png`) });
    await page.touchscreen.tap(420, 267);
    await page.touchscreen.tap(420, 267);
    await page.waitForTimeout(500);
    const nextStep = testInfo.outputPath(`tutorial-next-step-${browserName}.png`);
    await page.screenshot({ path: nextStep });
    await testInfo.attach('tutorial-next-step', { path: nextStep, contentType: 'image/png' });
    await expect.poll(() => screenText(page, lesson)).toBeGreaterThan(180);
    expect(errors).toEqual([]);
  });
});

test.describe('Standard setup in landscape', () => {
  test.use({ hasTouch: true });

  test('chooses mixed factions and resumes the concealed handoff', async ({ page, request }, testInfo) => {
    await prepareTarget(request);
    const frame = await openGame(page);
    const menuEntry = { x: 270, y: 266, width: 162, height: 22 };
    await expect.poll(() => screenText(page, menuEntry)).toBeGreaterThan(150);
    await page.touchscreen.tap(350, 278);
    const setupHeading = { x: 324, y: 15, width: 200, height: 24 };
    await expect.poll(() => screenText(page, setupHeading)).toBeGreaterThan(200);

    // Faction 3 starts as a second Human civilization, and faction 4 uses Hard.
    await page.touchscreen.tap(412, 65);
    await page.touchscreen.tap(172, 171);
    await page.touchscreen.tap(648, 228);
    await page.touchscreen.tap(640, 269);
    await page.touchscreen.tap(400, 228);
    await page.touchscreen.tap(370, 268);
    const fourthController = { x: 583, y: 263, width: 110, height: 22 };
    const normal = await screenColumns(page, fourthController);
    await page.touchscreen.tap(650, 275);
    await page.touchscreen.tap(635, 368);
    await expect.poll(async () =>
      captionDifference(await screenColumns(page, fourthController), normal)).toBeGreaterThan(24);
    await page.touchscreen.tap(620, 328);
    await passIntroduction(page, 'begin', true);
    await verifyConfiguredHandoff(page, frame, testInfo);
  });
});

test.describe('Large setup in landscape', () => {
  test.use({ hasTouch: true });

  test('reaches all six seats and resumes after a private Hard turn', async ({ page, request, browserName }, testInfo) => {
    await prepareTarget(request);
    const frame = await openGame(page);
    const menuEntry = { x: 435, y: 266, width: 140, height: 22 };
    await expect.poll(() => screenText(page, menuEntry)).toBeGreaterThan(120);
    await page.touchscreen.tap(520, 278);
    const setupHeading = { x: 333, y: 15, width: 178, height: 24 };
    await expect.poll(() => screenText(page, setupHeading)).toBeGreaterThan(160);
    await page.touchscreen.tap(412, 65);
    await page.touchscreen.tap(172, 237);

    const bottomColor = { x: 67, y: 271, width: 72, height: 23 };
    const aboveFold = await screenColumns(page, bottomColor);
    if (browserName === 'chromium') {
      // Drag over controller selectors, where a touch must scroll without opening the dropdown.
      const touch = await page.context().newCDPSession(page);
      await touch.send('Input.dispatchTouchEvent', {
        type: 'touchStart', touchPoints: [{ x: 710, y: 267 }],
      });
      for (const y of [250, 230, 205, 180, 155, 130, 104]) {
        await touch.send('Input.dispatchTouchEvent', {
          type: 'touchMove', touchPoints: [{ x: 710, y }],
        });
      }
      await touch.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await touch.detach();
    } else {
      await page.mouse.move(710, 267);
      await page.mouse.wheel(0, 480);
    }
    await expect.poll(async () =>
      captionDifference(await screenColumns(page, bottomColor), aboveFold)).toBeGreaterThan(24);

    await page.touchscreen.tap(648, 237);
    await page.touchscreen.tap(640, 270);
    await page.touchscreen.tap(400, 237);
    await page.touchscreen.tap(370, 277);
    const sixthController = { x: 579, y: 272, width: 110, height: 22 };
    const normal = await screenColumns(page, sixthController);
    await page.touchscreen.tap(650, 285);
    await page.touchscreen.tap(635, 370);
    await expect.poll(async () =>
      captionDifference(await screenColumns(page, sixthController), normal)).toBeGreaterThan(24);
    await page.touchscreen.tap(620, 328);
    await passIntroduction(page, 'skip', true);
    await verifyConfiguredHandoff(page, frame, testInfo);
  });
});

async function verifyConfiguredHandoff(page, frame, testInfo) {
  const faction = { x: 8, y: 14, width: 180, height: 42 };
  const legacyFaction = { x: 580, y: 72, width: 240, height: 31 };
  const terrain = { x: 245, y: 162, width: 166, height: 166 };
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  const firstHuman = await screenColumns(page, faction);
  await expect.poll(() => screenText(page, terrain, 80)).toBeGreaterThan(230);
  await endTurn(page, true);
  const handoff = await readHandoffHeading(page);
  await page.touchscreen.tap(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, handoff);
  await page.touchscreen.tap(356, 222);
  await acknowledgeNewDayReport(page, testInfo, testInfo.project.name, 'resumed-configured');
  await expect.poll(async () => Math.max(await screenText(page, faction), await screenText(page, legacyFaction))).toBeGreaterThan(200);
  await expect.poll(async () =>
    captionDifference(await screenColumns(page, faction), firstHuman)).toBeGreaterThan(80);
  await expect.poll(() => screenText(page, terrain, 80)).toBeGreaterThan(230);
}

test.describe('capital selection in phone landscape', () => {
test.use({ hasTouch: true });
test('@fast @turn End Turn warning can be canceled or confirmed', async ({ page, request }, testInfo) => {
  await prepareTarget(request);
  await openGame(page);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.touchscreen.tap(423, 150);
  await passIntroduction(page, 'skip', true);
  const player = { x: 8, y: 14, width: 180, height: 42 };
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  const before = await screenColumns(page, player);
  const mapScreenshot = testInfo.outputPath('map-before-end-turn.png');
  await page.screenshot({ path: mapScreenshot });
  await testInfo.attach('map-before-end-turn', { path: mapScreenshot, contentType: 'image/png' });
  await requestEndTurn(page, true);
  const warning = { x: 355, y: 88, width: 135, height: 22 };
  const afterEndTurn = testInfo.outputPath('screen-after-end-turn-attempt.png');
  await page.screenshot({ path: afterEndTurn });
  await testInfo.attach('screen-after-end-turn-attempt', { path: afterEndTurn, contentType: 'image/png' });
  await expect.poll(() => screenText(page, warning)).toBeGreaterThan(100);
  await testInfo.attach('unfinished-actions-warning', { body: await page.screenshot(), contentType: 'image/png' });
  await page.touchscreen.tap(423, 240);
  await expect.poll(async () => captionDifference(await screenColumns(page, player), before)).toBeLessThan(80);
  await endTurn(page, true);
  await readHandoffHeading(page);
});
test.fixme('@extended @reports @settlement settlement Tavern hire (rewrite for v0.10 portrait HUD, #442/#445) returns to the selected capital', async ({ page, request, browserName }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await prepareTarget(request);
  const frame = await openGame(page);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.touchscreen.tap(423, 150);
  await passIntroduction(page, 'skip', true);
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  await endTurn(page, true);
  await readHandoffHeading(page);
  await page.touchscreen.tap(356, 222);
  await acknowledgeNewDayReport(page, testInfo, browserName, 'day-two');
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  await page.screenshot({ path: testInfo.outputPath('tavern-entry-map.png') });
  await endTurn(page, true);
  await readHandoffHeading(page);
  await page.touchscreen.tap(356, 222);
  await acknowledgeNewDayReport(page, testInfo, browserName, 'day-three');
  await page.screenshot({ path: testInfo.outputPath('tavern-active-turn-map.png') });
  const treasury = { x: 600, y: 16, width: 115, height: 42 };
  const treasuryBefore = await screenColumns(page, treasury);
  await page.touchscreen.tap(390, 128);
  await page.screenshot({ path: testInfo.outputPath(`settlement-direct-tap-${browserName}.png`) });
  const settlementDetails = { x: 18, y: 96, width: 330, height: 23 };
  await expect.poll(() => screenText(page, settlementDetails)).toBeGreaterThan(120);
  // The map-first settlement manager places its tabs in the upper strip;
  // tapping the legacy panel coordinate would activate Back instead.
  await page.touchscreen.tap(305, 96);
  await page.screenshot({ path: testInfo.outputPath(`settlement-tavern-${browserName}.png`) });
  const hireControl = frame.getByRole('button', { name: 'Hire Hero' });
  await expect(hireControl).toHaveCount(1);
  await expect(hireControl).toBeEnabled();
  // The contextual summary can push Tavern actions below the fold on this
  // landscape profile. Scroll the actual game surface before the physical tap.
  await page.mouse.move(500, 265);
  for (let step = 0; step < 6; step++) await page.mouse.wheel(0, 300);
  const hire = { x: 361, y: 265, width: 114, height: 27 };
  await expect.poll(() => screenText(page, hire)).toBeGreaterThan(80);
  await page.touchscreen.tap(418, 274);
  const hireScreenshot = testInfo.outputPath(`tavern-hire-phone-${browserName}.png`);
  await page.screenshot({ path: hireScreenshot });
  await testInfo.attach(`tavern-hire-phone-${browserName}`, { path: hireScreenshot, contentType: 'image/png' });
  await page.touchscreen.tap(423, 345);
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
  const recruitedHeroCard = { x: 90, y: 128, width: 75, height: 56 };
  await expect.poll(() => screenText(page, recruitedHeroCard)).toBeGreaterThan(50);
  await expect.poll(async () => captionDifference(await screenColumns(page, treasury), treasuryBefore)).toBeGreaterThan(15);
  const capitalCard = { x: 285, y: 112, width: 106, height: 28 };
  await expect.poll(() => screenText(page, capitalCard)).toBeGreaterThan(40);
  const capitalScreenshot = testInfo.outputPath(`capital-after-tavern-hire-${browserName}.png`);
  await page.screenshot({ path: capitalScreenshot });
  await testInfo.attach(`capital-after-tavern-hire-${browserName}`, { path: capitalScreenshot, contentType: 'image/png' });
  expect(errors).toEqual([]);
});
});

test.describe('action queue in phone landscape', () => {
  test.use({ hasTouch: true });
  test('Actions drawer exposes queue controls without ending the turn', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    await page.touchscreen.tap(728, 35);
    const nextHero = { x: 618, y: 332, width: 100, height: 34 };
    const nextCity = { x: 724, y: 332, width: 100, height: 34 };
    await expect.poll(() => screenText(page, nextHero)).toBeGreaterThan(60);
    await expect.poll(() => screenText(page, nextCity)).toBeGreaterThan(60);
    const controlsScreenshot = testInfo.outputPath(`queue-controls-${browserName}.png`);
    await page.screenshot({ path: controlsScreenshot });
    await testInfo.attach(`queue-controls-${browserName}`, { path: controlsScreenshot, contentType: 'image/png' });
    await page.touchscreen.tap(665, 350);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    await page.touchscreen.tap(765, 350);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    await page.mouse.move(760, 235);
    await page.mouse.wheel(0, 520);
    const queueActions = { x: 618, y: 332, width: 210, height: 38 };
    await expect.poll(() => screenText(page, queueActions)).toBeGreaterThan(45);
    const queueScreenshot = testInfo.outputPath(`queue-actions-${browserName}.png`);
    await page.screenshot({ path: queueScreenshot });
    await testInfo.attach(`queue-actions-${browserName}`, { path: queueScreenshot, contentType: 'image/png' });
    expect(await playerStatus(page)).toBeGreaterThan(200);
    expect(errors).toEqual([]);
  });
});

test.describe('recruitment in phone landscape', () => {
  test.use({ hasTouch: true });
test('@fast @settlement @mobile opens recruitment through contextual capital management', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    const firstLesson = { x: 300, y: 62, width: 240, height: 24 };
    await expect.poll(() => screenText(page, firstLesson)).toBeGreaterThan(120);
    await page.touchscreen.tap(200, 335);
    const afterHero = testInfo.outputPath(`recruitment-after-hero-${browserName}.png`);
    await page.screenshot({ path: afterHero });
    await testInfo.attach(`recruitment-after-hero-${browserName}`, { path: afterHero, contentType: 'image/png' });
    await page.touchscreen.tap(270, 333);
    const settlementDetails = { x: 18, y: 96, width: 330, height: 23 };
    await expect.poll(() => screenText(page, settlementDetails)).toBeGreaterThan(120);
    await page.touchscreen.tap(80, 70);
    const recruitmentStage = testInfo.outputPath(`recruitment-stage-${browserName}.png`);
    await page.screenshot({ path: recruitmentStage });
    await testInfo.attach(`recruitment-stage-${browserName}`, { path: recruitmentStage, contentType: 'image/png' });
    const heading = { x: 18, y: 210, width: 300, height: 25 };
    await expect.poll(() => screenText(page, heading)).toBeGreaterThan(100);
    const treasury = { x: 18, y: 16, width: 340, height: 36 };
    const beforePurchase = await screenColumns(page, treasury);
    await page.touchscreen.tap(155, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, treasury), beforePurchase)).toBeGreaterThan(10);
    await page.screenshot({ path: testInfo.outputPath(`recruitment-after-purchase-${browserName}.png`) });
    await page.touchscreen.tap(685, 345);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    expect(errors).toEqual([]);
  });
});

test.describe('army management in phone landscape', () => {
  test.use({ hasTouch: true });
test('@fast @army @settlement transfers troop quantity between army and garrison', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    await page.touchscreen.tap(728, 35);
    const actionsDrawer = testInfo.outputPath(`actions-drawer-${browserName}.png`);
    await page.screenshot({ path: actionsDrawer });
    await testInfo.attach(`actions-drawer-${browserName}`, { path: actionsDrawer, contentType: 'image/png' });
    await page.touchscreen.tap(667, browserName === 'webkit' ? 262 : 300);
    await page.waitForTimeout(250);
    await page.screenshot({ path: testInfo.outputPath(`capital-management-open-${browserName}.png`) });
    await expect.poll(() => screenText(page, { x: 315, y: 20, width: 220, height: 32 })).toBeGreaterThan(120);
    await page.touchscreen.tap(200, 129);
    await page.touchscreen.tap(100, 185);
    await page.screenshot({ path: testInfo.outputPath(`army-management-${browserName}.png`) });
    const roster = { x: 22, y: 255, width: 410, height: 58 };
    const beforeTransfer = await screenColumns(page, roster);
    await page.touchscreen.tap(220, 177);
    await page.screenshot({ path: testInfo.outputPath(`troops-to-army-${browserName}.png`) });
    await expect.poll(async () => captionDifference(await screenColumns(page, roster), beforeTransfer)).toBeGreaterThan(10);
    const afterArmyTransfer = await screenColumns(page, roster);
    const transferScreenshot = testInfo.outputPath(`troops-to-army-${browserName}.png`);
    await page.screenshot({ path: transferScreenshot });
    await testInfo.attach(`troops-to-army-${browserName}`, { path: transferScreenshot, contentType: 'image/png' });
    await page.touchscreen.tap(620, 177);
    await expect.poll(async () => captionDifference(await screenColumns(page, roster), afterArmyTransfer)).toBeGreaterThan(10);
    await page.touchscreen.tap(420, 345);
    await expect.poll(() => playerStatus(page)).toBeGreaterThan(200);
    expect(errors).toEqual([]);
  });
});
