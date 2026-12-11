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
  await painted(page);
  return frame;
}

async function reloadSavedHandoff(page, heading) {
  await page.reload();
  await waitForGame(page);
  await page.mouse.click(423, 193);
  await painted(page);
  await expect.poll(async () => captionDifference(await handoffHeading(page), heading)).toBeLessThan(80);
}

async function handoffHeading(page) {
  // Sample the visible Godot caption without depending on identical font antialiasing.
  const png = await page.screenshot({ clip: { x: 306, y: 158, width: 232, height: 30 }, scale: 'css' });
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

function painted(page) {
  return page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
}

test('browser-confirmed saves survive immediate reload and keep the handoff private', async ({ page, request }) => {
  await request.get('/deploy');
  const frame = await openGame(page);
  await page.mouse.click(729, 193);
  await painted(page);
  const orcHandoff = await handoffHeading(page);
  expect(orcHandoff.reduce((total, count) => total + count, 0)).toBeGreaterThan(200);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, orcHandoff);
  await page.mouse.click(356, 222);
  await painted(page);

  await page.mouse.click(729, 193);
  await painted(page);
  const humanHandoff = await handoffHeading(page);
  expect(captionDifference(humanHandoff, orcHandoff)).toBeGreaterThan(80);
  await page.mouse.click(470, 222);
  await expect(frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  await reloadSavedHandoff(page, humanHandoff);

  await page.mouse.click(356, 222);
  await painted(page);
  await page.mouse.click(729, 193);
  await painted(page);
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
