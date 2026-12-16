const { test, expect } = require('@playwright/test');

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
  await expect.poll(() => screenText(page, continueButton), { timeout: 15000 }).toBeGreaterThan(110);
  await page.mouse.click(423, 223);
  await expect.poll(async () => captionDifference(await handoffHeading(page), heading), { timeout: 20000 }).toBeLessThan(80);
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

async function passIntroduction(page, control = 'begin', touch = false) {
  // A new campaign opens with the story; both Begin Campaign and Skip Introduction lead to the first turn.
  const begin = { x: 280, y: 281, width: 108, height: 17 };
  const skip = { x: 452, y: 281, width: 116, height: 17 };
  await expect.poll(async () => Math.min(await screenText(page, begin), await screenText(page, skip)), { timeout: 15000 })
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

async function endTurn(page, touch = false) {
  const currentPlayer = { x: 620, y: 52, width: 212, height: 33 };
  await expect.poll(() => screenText(page, currentPlayer)).toBeGreaterThan(200);
  if (touch) await page.touchscreen.tap(729, 175);
  else await page.mouse.click(729, 175);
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

test('browser-confirmed saves survive immediate reload and keep the handoff private', async ({ page, request }) => {
  await prepareTarget(request);
  const frame = await openGame(page);
  const newCampaign = { x: 325, y: 139, width: 196, height: 22 };
  await expect.poll(() => screenText(page, newCampaign)).toBeGreaterThan(160);
  await page.mouse.click(423, 150);
  await passIntroduction(page);
  await endTurn(page);
  const orcHandoff = await readHandoffHeading(page);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, orcHandoff);
  await page.mouse.click(356, 222);

  await endTurn(page);
  const humanHandoff = await readHandoffHeading(page);
  expect(captionDifference(humanHandoff, orcHandoff)).toBeGreaterThan(80);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, humanHandoff);

  await page.mouse.click(356, 222);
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

  test('menu remains usable within simulated landscape safe areas', async ({ page, request }) => {
    await prepareTarget(request);
    await page.goto('/game/');
    await page.evaluate(() => {
      const root = document.documentElement;
      for (const [side, value] of Object.entries({ top: 4, right: 36, bottom: 21, left: 47 })) {
        root.style.setProperty('--game-safe-' + side, value + 'px');
      }
    });
    await waitForGame(page);
    const frame = page.locator('iframe[title=Game]');
    await expect.poll(() => frame.boundingBox()).toMatchObject({ x: 47, y: 4, width: 761, height: 365 });
    const center = { x: 325, y: 115, width: 205, height: 95 };
    const before = await screenColumns(page, center);
    await page.touchscreen.tap(427, 166);
    await expect.poll(async () => captionDifference(await screenColumns(page, center), before)).toBeGreaterThan(300);
    await expect.poll(() => screenText(page, { x: 340, y: 130, width: 170, height: 23 })).toBeGreaterThan(120);
    await page.touchscreen.tap(355, 304);
    const lesson = { x: 59, y: 22, width: 400, height: 20 };
    await expect.poll(() => screenText(page, lesson)).toBeGreaterThan(150);
    const initialLesson = await screenColumns(page, lesson);
    await page.touchscreen.tap(256, 214);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), initialLesson)).toBeGreaterThan(120);
  });

  test('touch controls reach the first battle prompt', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);

    const startButton = { x: 285, y: 311, width: 120, height: 22 };
    await expect.poll(() => screenText(page, startButton), { timeout: 15000 }).toBeGreaterThan(120);
    await page.touchscreen.tap(345, 323);

    // The exported Godot canvas exposes the lesson visually.
    const lesson = { x: 12, y: 22, width: 440, height: 18 };
    await expect.poll(() => screenText(page, lesson)).toBeGreaterThan(180);
    const opening = await screenColumns(page, lesson);
    await page.touchscreen.tap(240, 224);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), opening)).toBeGreaterThan(120);

    const approach = await screenColumns(page, lesson);
    const movement = { x: 625, y: 150, width: 100, height: 21 };
    const startingMovement = await screenColumns(page, movement);
    await page.touchscreen.tap(328, 218);
    await expect.poll(async () => captionDifference(await screenColumns(page, movement), startingMovement)).toBeGreaterThan(0);
    await page.touchscreen.tap(328, 218);

    const attackButton = { x: 630, y: 342, width: 175, height: 28 };
    await expect.poll(() => screenText(page, attackButton)).toBeGreaterThan(180);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), approach)).toBeGreaterThan(120);
    if (browserName === 'chromium') {
      const player = { x: 625, y: 66, width: 180, height: 22 };
      const bottomAction = { x: 720, y: 335, width: 95, height: 25 };
      const playerBefore = await screenColumns(page, player);
      const lessonBefore = await screenColumns(page, lesson);
      const movementBefore = await screenColumns(page, movement);
      const bottomBefore = await screenColumns(page, bottomAction);
      const cdp = await page.context().newCDPSession(page);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 740, y: 355 }] });
      for (const y of [330, 300, 270, 240, 210]) {
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: 740, y }] });
        await page.waitForTimeout(60);
      }
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await cdp.detach();
      await expect.poll(async () => captionDifference(await screenColumns(page, bottomAction), bottomBefore)).toBeGreaterThan(80);
      expect(captionDifference(await screenColumns(page, player), playerBefore)).toBeLessThan(80);
      expect(captionDifference(await screenColumns(page, lesson), lessonBefore)).toBeLessThan(80);
      expect(captionDifference(await screenColumns(page, movement), movementBefore)).toBeLessThan(80);
      // Management and Kingdom stay available with the selected hero, so
      // scrolling to the bottom places the attack action higher in the panel.
      await page.touchscreen.tap(710, 250);
      await expect.poll(async () => captionDifference(await screenColumns(page, lesson), lessonBefore)).toBeGreaterThan(120);
    } else {
      await page.touchscreen.tap(710, 315);
    }
    await page.screenshot({ path: testInfo.outputPath(`attack-dialog-${browserName}.png`) });
    const dialogHeading = { x: 280, y: 70, width: 285, height: 24 };
    await expect.poll(() => screenText(page, dialogHeading)).toBeGreaterThan(120);
    const confirmationLesson = await screenColumns(page, lesson);
    await page.touchscreen.tap(220, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), confirmationLesson)).toBeGreaterThan(120);
    await page.touchscreen.tap(710, browserName === 'chromium' ? 250 : 315);
    await expect.poll(() => screenText(page, dialogHeading)).toBeGreaterThan(120);
    await page.touchscreen.tap(620, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), confirmationLesson)).toBeGreaterThan(120);
    await page.waitForTimeout(1000);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-after-battle-${browserName}.png`) });
    await page.touchscreen.tap(510, 323);
    await page.waitForTimeout(500);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-after-report-${browserName}.png`) });
    await page.touchscreen.tap(328, 218);
    await page.touchscreen.tap(328, 218);
    await page.waitForTimeout(500);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-neutral-offer-${browserName}.png`) });
    const neutralHeading = { x: 350, y: 72, width: 150, height: 22 };
    await expect.poll(() => screenText(page, neutralHeading)).toBeGreaterThan(100);
    const offerLesson = await screenColumns(page, lesson);
    await page.touchscreen.tap(150, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), offerLesson)).toBeGreaterThan(100);
    await page.touchscreen.tap(328, 218);
    await expect.poll(() => screenText(page, neutralHeading)).toBeGreaterThan(100);
    await page.touchscreen.tap(690, 345);
    const quoteHeading = { x: 330, y: 72, width: 185, height: 22 };
    await expect.poll(() => screenText(page, quoteHeading)).toBeGreaterThan(100);
    await page.screenshot({ path: testInfo.outputPath(`tutorial-neutral-quote-${browserName}.png`) });
    const quoteLesson = await screenColumns(page, lesson);
    await page.touchscreen.tap(690, 345);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), quoteLesson)).toBeGreaterThan(100);
    expect(errors).toEqual([]);
  });
});

test.describe('Standard setup in landscape', () => {
  test.use({ hasTouch: true });

  test('chooses mixed factions and resumes the concealed handoff', async ({ page, request }) => {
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
    await verifyConfiguredHandoff(page, frame);
  });
});

test.describe('Large setup in landscape', () => {
  test.use({ hasTouch: true });

  test('reaches all six seats and resumes after a private Hard turn', async ({ page, request, browserName }) => {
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
    await verifyConfiguredHandoff(page, frame);
  });
});

async function verifyConfiguredHandoff(page, frame) {
  const faction = { x: 580, y: 72, width: 240, height: 31 };
  const terrain = { x: 203, y: 185, width: 90, height: 50 };
  await expect.poll(() => screenText(page, faction)).toBeGreaterThan(240);
  const firstHuman = await screenColumns(page, faction);
  await expect.poll(() => screenText(page, terrain, 80)).toBeGreaterThan(230);
  await page.touchscreen.tap(700, 180);
  await confirmEndTurnWarning(page, true);
  const readyButton = { x: 331, y: 210, width: 53, height: 25 };
  await expect.poll(() => screenText(page, readyButton)).toBeGreaterThan(75);
  const handoff = await readHandoffHeading(page);
  await expect.poll(() => screenText(page, terrain, 80)).toBeLessThan(20);
  await page.touchscreen.tap(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, handoff);
  await expect.poll(() => screenText(page, terrain, 80)).toBeLessThan(20);
  await page.touchscreen.tap(356, 222);
  await expect.poll(() => screenText(page, faction)).toBeGreaterThan(240);
  await expect.poll(async () =>
    captionDifference(await screenColumns(page, faction), firstHuman)).toBeGreaterThan(80);
  await expect.poll(() => screenText(page, terrain, 80)).toBeGreaterThan(230);
}

test.describe('capital selection in phone landscape', () => {
test.use({ hasTouch: true });
test('End Turn warning can be canceled or confirmed', async ({ page, request }, testInfo) => {
  await prepareTarget(request);
  await openGame(page);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.touchscreen.tap(423, 150);
  await passIntroduction(page, 'skip', true);
  const player = { x: 620, y: 52, width: 212, height: 33 };
  await expect.poll(() => screenText(page, player)).toBeGreaterThan(200);
  const before = await screenColumns(page, player);
  await page.touchscreen.tap(729, 175);
  const warning = { x: 355, y: 88, width: 135, height: 22 };
  await expect.poll(() => screenText(page, warning)).toBeGreaterThan(100);
  await testInfo.attach('unfinished-actions-warning', { body: await page.screenshot(), contentType: 'image/png' });
  await page.touchscreen.tap(423, 240);
  await expect.poll(async () => captionDifference(await screenColumns(page, player), before)).toBeLessThan(80);
  await endTurn(page, true);
  await readHandoffHeading(page);
});
test('capital visitor can be selected after requesting a Tavern hire in phone landscape', async ({ page, request, browserName }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await prepareTarget(request);
  const frame = await openGame(page);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.touchscreen.tap(423, 150);
  await passIntroduction(page, 'skip', true);
  await expect.poll(() => screenText(page, { x: 620, y: 52, width: 212, height: 33 })).toBeGreaterThan(200);
  await endTurn(page, true);
  await readHandoffHeading(page);
  await page.touchscreen.tap(356, 222);
  await expect.poll(() => screenText(page, { x: 620, y: 52, width: 212, height: 33 })).toBeGreaterThan(200);
  await endTurn(page, true);
  await readHandoffHeading(page);
  await page.touchscreen.tap(356, 222);
  const kingdom = { x: 720, y: browserName === 'webkit' ? 278 : 310, width: 90, height: 28 };
  await expect.poll(() => screenText(page, kingdom)).toBeGreaterThan(80);
  const treasury = { x: 642, y: 91, width: 65, height: 20 };
  const treasuryBefore = await screenColumns(page, treasury);
  await page.touchscreen.tap(765, browserName === 'webkit' ? 292 : 325);
  const tabs = { x: 24, y: 55, width: 260, height: 35 };
  await expect.poll(() => screenText(page, tabs)).toBeGreaterThan(120);
  await page.screenshot({ path: testInfo.outputPath(`kingdom-overview-${browserName}.png`) });
  await page.touchscreen.tap(165, 70);
  await expect.poll(() => screenText(page, { x: 360, y: 330, width: 80, height: 28 })).toBeGreaterThan(80);
  await page.screenshot({ path: testInfo.outputPath(`kingdom-settlement-${browserName}.png`) });
  await page.touchscreen.tap(95, 345);
  await expect.poll(() => screenText(page, { x: 315, y: 20, width: 220, height: 34 })).toBeGreaterThan(80);
  await page.screenshot({ path: testInfo.outputPath(`city-management-${browserName}.png`) });
  const cityBody = { x: 100, y: 160, width: 500, height: 115 };
  const troopBody = await screenColumns(page, cityBody);
  await page.touchscreen.tap(130, 80);
  await expect.poll(async () => captionDifference(await screenColumns(page, cityBody), troopBody)).toBeGreaterThan(100);
  await page.screenshot({ path: testInfo.outputPath(`city-recruitment-${browserName}.png`) });
  const recruitmentBody = await screenColumns(page, cityBody);
  await page.touchscreen.tap(227, 80);
  await expect.poll(async () => captionDifference(await screenColumns(page, cityBody), recruitmentBody)).toBeGreaterThan(100);
  await page.screenshot({ path: testInfo.outputPath(`city-construction-${browserName}.png`) });
  const constructionBody = await screenColumns(page, cityBody);
  await page.touchscreen.tap(305, 80);
  await expect.poll(async () => captionDifference(await screenColumns(page, cityBody), constructionBody)).toBeGreaterThan(100);
  await page.screenshot({ path: testInfo.outputPath(`city-tavern-${browserName}.png`) });
  await page.touchscreen.tap(52, 80);
  const viewportProfiles = testInfo.project.name.startsWith('iphone-') ? [] : testInfo.project.name.startsWith('ipad-') ? [
    { name: 'tablet', width: 1024, height: 768 },
  ] : [
    { name: 'phone-portrait', width: 390, height: 844 },
    { name: 'tablet', width: 1024, height: 768 },
    { name: 'desktop', width: 1280, height: 720 },
  ];
  for (const profile of viewportProfiles) {
    await page.setViewportSize({ width: profile.width, height: profile.height });
    await expect.poll(() => page.locator('iframe[title=Game]').boundingBox()).toMatchObject({
      width: profile.width, height: profile.height,
    });
    await page.screenshot({ path: testInfo.outputPath(`city-${profile.name}-${browserName}.png`) });
    if (profile.name === 'phone-portrait') {
      const roster = { x: 10, y: 300, width: 370, height: 55 };
      const beforeSide = await page.screenshot({ clip: roster, scale: 'css' });
      await page.touchscreen.tap(280, 234);
      await expect.poll(async () => (await page.screenshot({ clip: roster, scale: 'css' })).equals(beforeSide)).toBe(false);
      await page.screenshot({ path: testInfo.outputPath(`city-portrait-garrison-${browserName}.png`) });
    }
  }
  await page.setViewportSize({ width: 844, height: 390 });
  await expect.poll(() => page.locator('iframe[title=Game]').boundingBox()).toMatchObject({ width: 844, height: 390 });
  await page.touchscreen.tap(210, 350);
  await expect.poll(() => screenText(page, { x: 360, y: 330, width: 80, height: 28 })).toBeGreaterThan(80);
  await page.touchscreen.tap(400, 345);
  const hire = { x: 290, y: 238, width: 130, height: 35 };
  await expect.poll(() => screenText(page, hire)).toBeGreaterThan(80);
  const hireBefore = await screenColumns(page, { x: 288, y: 175, width: 245, height: 70 });
  await page.touchscreen.tap(350, 255);
  const confirmation = { x: 288, y: 220, width: 245, height: 25 };
  await expect.poll(() => screenText(page, confirmation)).toBeGreaterThan(100);
  await expect.poll(async () => captionDifference(await screenColumns(page, { x: 288, y: 175, width: 245, height: 70 }), hireBefore)).toBeGreaterThan(100);
  const hireScreenshot = testInfo.outputPath(`tavern-hire-phone-${browserName}.png`);
  await page.screenshot({ path: hireScreenshot });
  await testInfo.attach(`tavern-hire-phone-${browserName}`, { path: hireScreenshot, contentType: 'image/png' });
  await page.touchscreen.tap(490, 265);
  await expect.poll(() => screenText(page, tabs)).toBeGreaterThan(120);
  await page.touchscreen.tap(720, 345);
  await expect.poll(() => screenText(page, kingdom)).toBeGreaterThan(80);
  await expect.poll(async () => captionDifference(await screenColumns(page, treasury), treasuryBefore)).toBeGreaterThan(15);
  const dial = { x: 610, y: 190, width: 205, height: 140 };
  const beforeSelection = await screenColumns(page, dial);
  await page.touchscreen.tap(207, 110);
  await expect.poll(() => screenText(page, dial)).toBeGreaterThan(250);
  await expect.poll(async () => captionDifference(await screenColumns(page, dial), beforeSelection)).toBeGreaterThan(200);
  const selectedDial = await screenColumns(page, dial);
  const selectedScreenshot = testInfo.outputPath(`capital-selected-phone-${browserName}.png`);
  await page.screenshot({ path: selectedScreenshot });
  await testInfo.attach(`capital-selected-phone-${browserName}`, { path: selectedScreenshot, contentType: 'image/png' });
  await page.touchscreen.tap(713, browserName === 'webkit' ? 235 : 257);
  await expect.poll(() => screenText(page, kingdom)).toBeGreaterThan(80);
  await endTurn(page, true);
  const savedHandoff = await readHandoffHeading(page);
  await page.touchscreen.tap(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, savedHandoff);
  await page.touchscreen.tap(356, 222);
  await endTurn(page, true);
  await readHandoffHeading(page);
  await page.touchscreen.tap(356, 222);
  await expect.poll(() => screenText(page, kingdom)).toBeGreaterThan(80);
  const resumedBeforeSelection = await screenColumns(page, dial);
  await page.touchscreen.tap(207, 110);
  await expect.poll(() => screenText(page, dial)).toBeGreaterThan(250);
  await expect.poll(async () => captionDifference(await screenColumns(page, dial), resumedBeforeSelection)).toBeGreaterThan(200);
  await expect.poll(async () => captionDifference(await screenColumns(page, dial), selectedDial)).toBeLessThan(80);
  const resumedScreenshot = testInfo.outputPath(`capital-reselected-after-reload-${browserName}.png`);
  await page.screenshot({ path: resumedScreenshot });
  await testInfo.attach(`capital-reselected-after-reload-${browserName}`, { path: resumedScreenshot, contentType: 'image/png' });
  expect(errors).toEqual([]);
});
});

test.describe('action queue in phone landscape', () => {
  test.use({ hasTouch: true });
  test('Next City, Next Hero, Wait and Done navigate without ending the turn', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    const player = { x: 620, y: 52, width: 212, height: 33 };
    await expect.poll(() => screenText(page, player)).toBeGreaterThan(200);
    const beforeTurn = await screenColumns(page, player);
    await page.touchscreen.tap(207, 110);
    const hint = { x: 620, y: 112, width: 205, height: 23 };
    await expect.poll(() => screenText(page, hint)).toBeGreaterThan(100);
    const heroHint = await screenColumns(page, hint);
    const exposeQueue = async () => {
      await page.mouse.move(745, 300);
      await page.mouse.wheel(0, 1000);
      await expect.poll(() => screenText(page, { x: 735, y: 308, width: 65, height: 25 })).toBeGreaterThan(45);
    };
    await exposeQueue();
    const controlsScreenshot = testInfo.outputPath(`queue-controls-${browserName}.png`);
    await page.screenshot({ path: controlsScreenshot });
    await testInfo.attach(`queue-controls-${browserName}`, { path: controlsScreenshot, contentType: 'image/png' });
    await page.touchscreen.tap(765, 274);
    await expect.poll(async () => captionDifference(await screenColumns(page, hint), heroHint)).toBeGreaterThan(100);
    const cityHint = await screenColumns(page, hint);
    await exposeQueue();
    await page.touchscreen.tap(660, 274);
    await expect.poll(async () => captionDifference(await screenColumns(page, hint), heroHint)).toBeLessThan(80);
    await exposeQueue();
    await page.touchscreen.tap(765, 321);
    await expect.poll(async () => captionDifference(await screenColumns(page, hint), cityHint)).toBeLessThan(80);
    await exposeQueue();
    await page.touchscreen.tap(660, 321);
    await expect.poll(async () => captionDifference(await screenColumns(page, hint), cityHint)).toBeGreaterThan(100);
    expect(captionDifference(await screenColumns(page, player), beforeTurn)).toBeLessThan(80);
    const completedScreenshot = testInfo.outputPath(`queue-completed-${browserName}.png`);
    await page.screenshot({ path: completedScreenshot });
    await testInfo.attach(`queue-completed-${browserName}`, { path: completedScreenshot, contentType: 'image/png' });
    expect(errors).toEqual([]);
  });
});

test.describe('recruitment in phone landscape', () => {
  test.use({ hasTouch: true });
  test('opens recruitment from Kingdom with fixed actions', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    const kingdom = { x: 720, y: browserName === 'webkit' ? 278 : 310, width: 90, height: 28 };
    await expect.poll(() => screenText(page, kingdom)).toBeGreaterThan(80);
    await page.touchscreen.tap(765, browserName === 'webkit' ? 292 : 325);
    await expect.poll(() => screenText(page, { x: 24, y: 55, width: 260, height: 35 })).toBeGreaterThan(120);
    await page.touchscreen.tap(150, 345);
    const heading = { x: 350, y: 67, width: 145, height: 24 };
    await expect.poll(() => screenText(page, heading)).toBeGreaterThan(100);
    const treasury = { x: 95, y: 231, width: 175, height: 22 };
    const beforePurchase = await screenColumns(page, treasury);
    await page.screenshot({ path: testInfo.outputPath(`recruitment-${browserName}.png`) });
    await page.touchscreen.tap(420, 317);
    await expect.poll(async () => captionDifference(await screenColumns(page, treasury), beforePurchase)).toBeGreaterThan(10);
    await page.touchscreen.tap(690, 317);
    await expect.poll(() => screenText(page, { x: 24, y: 55, width: 260, height: 35 })).toBeGreaterThan(120);
    expect(errors).toEqual([]);
  });
});

test.describe('army management in phone landscape', () => {
  test.use({ hasTouch: true });
  test('taps and drags troop slots between rosters', async ({ page, request, browserName }, testInfo) => {
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    await prepareTarget(request);
    await openGame(page);
    await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
    await page.touchscreen.tap(423, 150);
    await passIntroduction(page, 'skip', true);
    await expect.poll(() => screenText(page, { x: 620, y: 52, width: 212, height: 33 })).toBeGreaterThan(200);
    await page.touchscreen.tap(207, 110);
    await page.mouse.move(745, 300);
    await page.mouse.wheel(0, 1000);
    const manageY = browserName === 'webkit' ? 248 : 227;
    await expect.poll(() => screenText(page, { x: 615, y: manageY - 15, width: 95, height: 30 })).toBeGreaterThan(60);
    await page.touchscreen.tap(660, manageY);
    await expect.poll(() => screenText(page, { x: 320, y: 67, width: 205, height: 22 })).toBeGreaterThan(100);
    await page.screenshot({ path: testInfo.outputPath(`army-management-${browserName}.png`) });
    await page.mouse.move(700, 180);
    await page.mouse.wheel(0, 400);
    await page.waitForTimeout(300);
    await page.screenshot({ path: testInfo.outputPath(`settlement-slots-${browserName}.png`) });
    await page.touchscreen.tap(620, 232);
    await page.screenshot({ path: testInfo.outputPath(`settlement-destination-${browserName}.png`) });
    const roster = { x: 23, y: 97, width: 215, height: 20 };
    const beforeTransfer = await screenColumns(page, roster);
    await page.touchscreen.tap(220, 185);
    await expect.poll(async () => captionDifference(await screenColumns(page, roster), beforeTransfer)).toBeGreaterThan(10);
    const afterTap = await screenColumns(page, roster);
    if (browserName === 'chromium') {
      const cdp = await page.context().newCDPSession(page);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 320, y: 232, id: 1 }] });
      for (let i = 1; i <= 20; i++) {
        await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: 320 + 15 * i, y: 232 - 47 * i / 20, id: 1 }] });
      }
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await cdp.detach();
    } else {
      await page.mouse.move(320, 232);
      await page.mouse.down();
      await page.mouse.move(620, 185, { steps: 20 });
      await page.mouse.up();
    }
    await expect.poll(async () => captionDifference(await screenColumns(page, roster), afterTap)).toBeGreaterThan(10);
    await page.mouse.move(700, 180);
    await page.mouse.wheel(0, 240);
    await page.waitForTimeout(300);
    await page.screenshot({ path: testInfo.outputPath(`settlement-reserves-${browserName}.png`) });
    const stock = { x: 70, y: 112, width: 190, height: 20 };
    const beforePurchase = await screenColumns(page, stock);
    await page.touchscreen.tap(420, 180);
    await expect.poll(() => screenText(page, { x: 350, y: 67, width: 145, height: 24 })).toBeGreaterThan(100);
    await page.touchscreen.tap(420, 317);
    await page.touchscreen.tap(690, 317);
    await expect.poll(() => screenText(page, { x: 320, y: 67, width: 205, height: 22 })).toBeGreaterThan(100);
    await page.mouse.move(700, 180);
    await page.mouse.wheel(0, 640);
    await expect.poll(async () => captionDifference(await screenColumns(page, stock), beforePurchase)).toBeGreaterThan(10);
    await page.mouse.wheel(0, -1000);
    await page.touchscreen.tap(420, 317);
    await expect.poll(() => screenText(page, { x: 620, y: 52, width: 212, height: 33 })).toBeGreaterThan(200);
    expect(errors).toEqual([]);
  });
});

test('Recruit All previews and commits a garrison purchase in phone landscape', async ({ page, request, browserName }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await request.get('/deploy');
  await openGame(page);
  await expect.poll(() => screenText(page, { x: 325, y: 139, width: 196, height: 22 })).toBeGreaterThan(160);
  await page.mouse.click(423, 150);
  await passIntroduction(page, 'skip');
  await expect.poll(() => screenText(page, { x: 620, y: 52, width: 212, height: 33 })).toBeGreaterThan(200);
  await page.mouse.click(765, browserName === 'webkit' ? 292 : 325);
  await expect.poll(() => screenText(page, { x: 24, y: 55, width: 260, height: 35 })).toBeGreaterThan(120);
  await page.mouse.click(150, 345);
  await expect.poll(() => screenText(page, { x: 325, y: 67, width: 200, height: 24 })).toBeGreaterThan(100);
  await page.mouse.move(700, 220);
  await page.mouse.wheel(0, 600);
  await expect.poll(() => screenText(page, { x: 330, y: 203, width: 180, height: 25 })).toBeGreaterThan(80);
  const treasury = { x: 95, y: 100, width: 145, height: 22 };
  const beforePurchase = await screenColumns(page, treasury);
  await page.mouse.click(400, 217);
  await expect.poll(() => screenText(page, { x: 345, y: 67, width: 160, height: 24 })).toBeGreaterThan(100);
  await expect.poll(() => screenText(page, { x: 23, y: 268, width: 340, height: 22 })).toBeGreaterThan(150);
  await page.screenshot({ path: testInfo.outputPath(`recruit-all-preview-${browserName}.png`) });
  await page.mouse.click(620, 317);
  await expect.poll(() => screenText(page, { x: 325, y: 67, width: 200, height: 24 })).toBeGreaterThan(100);
  await expect.poll(async () => captionDifference(await screenColumns(page, treasury), beforePurchase)).toBeGreaterThan(10);
  expect(errors).toEqual([]);
});
