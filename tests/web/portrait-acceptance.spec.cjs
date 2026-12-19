// iPhone portrait acceptance (TAD v0.10 #449). Canvas taps use CSS pixels on the iPhone 13 profile (390x664 viewport).
const { test, expect } = require('./helpers/test.cjs');
const { openGame, startSmallCampaign } = require('./helpers/portrait.cjs');

const END_TURN = [353, 23];
const CONFIRM_END = [195, 400];
const CONTINUE_PLAYING = [195, 362];
const READY = [145, 347];
const SAVE_CAMPAIGN = [231, 347];
const DAY_REPORT_CONTINUE = [195, 358];
const CITY_CARD = [203, 623];
const TAB_TROOPS = [39, 89];
const TAB_TAVERN = [229, 89];
const HIRE_HERO = [195, 403];
const CITY_BACK = [195, 625];
const MARKET_PLOT = [61, 288];
const START_CONSTRUCTION = [195, 372];
const GOLD_CLIP = { x: 215, y: 12, width: 112, height: 24 };

const tap = async (page, [x, y], wait = 900) => { await page.touchscreen.tap(x, y); await page.waitForTimeout(wait); };
const mapVisible = region => region.getByRole('button', { name: 'Move North', exact: true });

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
async function passTurn(page) {
  await tap(page, END_TURN);
  await tap(page, CONFIRM_END);
  await tap(page, READY, 1200);
  await tap(page, DAY_REPORT_CONTINUE, 1200);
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
  await tap(page, SAVE_CAMPAIGN, 1500);

  await page.reload();
  const reloaded = page.frameLocator('iframe[title="Game"]');
  await expect(reloaded.locator('#status')).toBeHidden({ timeout: 60000 });
  await page.waitForTimeout(2000);
  await testInfo.attach('menu-after-reload.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, [195, 350], 2000);
  await expect(mapVisible(reloaded.getByRole('region', { name: 'Adventure map' }))).toBeHidden();
  await tap(page, READY, 1200);
  await tap(page, DAY_REPORT_CONTINUE, 1200);
  await expect(mapVisible(reloaded.getByRole('region', { name: 'Adventure map' }))).toBeVisible();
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
  await tap(page, TAB_TAVERN, 1200);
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
