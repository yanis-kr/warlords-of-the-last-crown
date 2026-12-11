const { test, expect } = require('@playwright/test');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

async function openGame(page) {
  await page.goto('/game/');
  return waitForGame(page);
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
  let resumeY;
  await expect.poll(async () => {
    resumeY = await firstCampaignButtonCenter(page);
    if (!resumeY) return 0;
    return screenText(page, { x: 338, y: resumeY - 9, width: 172, height: 18 });
  }).toBeGreaterThan(160);
  await page.mouse.click(423, resumeY);
  await expect.poll(async () => captionDifference(await handoffHeading(page), heading)).toBeLessThan(80);
}

async function firstCampaignButtonCenter(page) {
  // Resume is the first startup action. CenterContainer moves it as other choices are added.
  const top = 45;
  const strip = await page.screenshot({ clip: { x: 502, y: top, width: 1, height: 210 }, scale: "css" });
  return page.evaluate(async ({ encoded, top }) => {
    const image = new Image();
    image.src = "data:image/png;base64," + encoded;
    await image.decode();
    const canvas = document.createElement("canvas");
    canvas.width = 1;
    canvas.height = image.height;
    const context = canvas.getContext("2d", { willReadFrequently: true });
    context.drawImage(image, 0, 0);
    const pixels = context.getImageData(0, 0, 1, canvas.height).data;
    let start = -1;
    for (let y = 0; y < canvas.height; y++) {
      const buttonBackground = pixels[y * 4 + 2] < 45;
      if (buttonBackground && start < 0) start = y;
      if (!buttonBackground && start >= 0) {
        if (y - start >= 28 && y - start <= 44) return top + Math.floor((start + y) / 2);
        start = -1;
      }
    }
    return 0;
  }, { encoded: strip.toString("base64"), top });
}

function handoffHeading(page) {
  return screenColumns(page, { x: 306, y: 158, width: 232, height: 30 });
}

async function screenColumns(page, clip) {
  // Sample the visible Godot caption without depending on identical font antialiasing.
  const png = await page.screenshot({ clip, scale: 'css' });
  return page.evaluate(async encoded => {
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
      if (rgba[i] > 135) columns[(i / 4) % image.width]++;
    }
    return columns;
  }, png.toString('base64'));
}

function captionDifference(first, second) {
  return first.reduce((total, value, i) => total + Math.abs(value - second[i]), 0);
}

async function screenText(page, clip) {
  const columns = await screenColumns(page, clip);
  return columns.reduce((total, count) => total + count, 0);
}

async function endTurn(page) {
  const currentPlayer = { x: 620, y: 52, width: 212, height: 33 };
  await expect.poll(() => screenText(page, currentPlayer)).toBeGreaterThan(200);
  await page.mouse.click(729, 193);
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
  await request.get('/deploy');
  const frame = await openGame(page);
  const newCampaign = { x: 325, y: 161, width: 196, height: 22 };
  await expect.poll(() => screenText(page, newCampaign)).toBeGreaterThan(160);
  await page.mouse.click(423, 172);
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

  test('touch controls reach the first battle prompt', async ({ page, request }) => {
    await request.get('/deploy');
    await openGame(page);

    const startButton = { x: 352, y: 287, width: 140, height: 22 };
    await expect.poll(() => screenText(page, startButton), { timeout: 15000 }).toBeGreaterThan(120);
    await page.touchscreen.tap(422, 298);

    // The exported Godot canvas exposes the lesson visually.
    const lesson = { x: 12, y: 22, width: 440, height: 18 };
    await expect.poll(() => screenText(page, lesson)).toBeGreaterThan(180);
    const opening = await screenColumns(page, lesson);
    await page.touchscreen.tap(250, 224);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), opening)).toBeGreaterThan(120);

    const approach = await screenColumns(page, lesson);
    const movement = { x: 646, y: 163, width: 97, height: 18 };
    const startingMovement = await screenColumns(page, movement);
    await page.touchscreen.tap(338, 218);
    await expect.poll(async () => captionDifference(await screenColumns(page, movement), startingMovement)).toBeGreaterThan(0);
    await page.touchscreen.tap(338, 218);

    const attackButton = { x: 648, y: 295, width: 155, height: 18 };
    await expect.poll(() => screenText(page, attackButton)).toBeGreaterThan(180);
    await expect.poll(async () => captionDifference(await screenColumns(page, lesson), approach)).toBeGreaterThan(120);
  });
});
