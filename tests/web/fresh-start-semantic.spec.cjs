const { test, expect } = require('./helpers/test.cjs');

const remoteURL = process.env.WARLORDS_WEB_URL
  ? new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href
  : null;

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

async function changedPixels(page, first, second) {
  return page.evaluate(async ([firstSource, secondSource]) => {
    const images = await Promise.all([firstSource, secondSource].map(async source => {
      const image = new Image();
      image.src = source;
      await image.decode();
      return image;
    }));
    const canvas = document.createElement('canvas');
    canvas.width = Math.min(images[0].width, images[1].width);
    canvas.height = Math.min(images[0].height, images[1].height);
    const context = canvas.getContext('2d', { willReadFrequently: true });
    const pixelSets = images.map(image => {
      context.drawImage(image, 0, 0, canvas.width, canvas.height);
      return context.getImageData(0, 0, canvas.width, canvas.height).data;
    });
    let changed = 0;
    for (let index = 0; index < pixelSets[0].length; index += 4) {
      const delta = Math.abs(pixelSets[0][index] - pixelSets[1][index])
        + Math.abs(pixelSets[0][index + 1] - pixelSets[1][index + 1])
        + Math.abs(pixelSets[0][index + 2] - pixelSets[1][index + 2]);
      if (delta > 60) changed++;
    }
    return changed;
  }, [
    `data:image/png;base64,${first.toString('base64')}`,
    `data:image/png;base64,${second.toString('base64')}`,
  ]);
}

async function lightPixels(page, buffer, clip) {
  return page.evaluate(async ([source, clip]) => {
    const image = new Image();
    image.src = source;
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = clip.width;
    canvas.height = clip.height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, clip.x, clip.y, clip.width, clip.height, 0, 0, clip.width, clip.height);
    const pixels = context.getImageData(0, 0, clip.width, clip.height).data;
    let count = 0;
    for (let index = 0; index < pixels.length; index += 4) {
      if (pixels[index] + pixels[index + 1] + pixels[index + 2] > 300) count++;
    }
    return count;
  }, [`data:image/png;base64,${buffer.toString('base64')}`, clip]);
}

test('@fast @startup fresh campaign publishes accessible map controls after Skip Introduction', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  if (remoteURL) {
    const manifest = await request.get(new URL('version.json', remoteURL).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect(manifest.ok()).toBeTruthy();
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  }
  await page.goto(remoteURL || '/game/');

  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible({ timeout: 60000 });
  // Wait for the engine to finish booting; under parallel load the menu paints well after the canvas appears.
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  const box = await canvas.boundingBox();
  expect(box).not.toBeNull();
  const initialCanvasPath = testInfo.outputPath('fresh-start-initial-canvas.png');
  const initialCanvas = await canvas.screenshot({ path: initialCanvasPath, scale: 'css' });
  await testInfo.attach('fresh-start-initial-canvas.png', { path: initialCanvasPath, contentType: 'image/png' });

  // These canvas coordinates match the centered New Game / New Extra Small
  // Campaign / Skip Introduction controls in the 844×390 profile screenshots.
  await expect.poll(async () => lightPixels(page, await canvas.screenshot({ scale: 'css' }),
    { x: 270, y: 134, width: 300, height: 42 }), { timeout: 40000 }).toBeGreaterThan(30);
  const menu = await canvas.screenshot({ scale: 'css' });
  await page.mouse.click(box.x + 422, box.y + 171);
  await expect.poll(async () => changedPixels(page, menu, await canvas.screenshot({ scale: 'css' })))
    .toBeGreaterThan(5000);
  const setup = await canvas.screenshot({ scale: 'css' });
  await expect.poll(() => lightPixels(page, setup, { x: 270, y: 128, width: 300, height: 42 }))
    .toBeGreaterThan(30);
  await testInfo.attach('fresh-campaign-setup.png', { body: setup, contentType: 'image/png' });
  await page.mouse.click(box.x + 422, box.y + 146);
  await expect.poll(async () => changedPixels(page, setup, await canvas.screenshot({ scale: 'css' })))
    .toBeGreaterThan(5000);
  const introduction = await canvas.screenshot({ scale: 'css' });
  await expect.poll(() => lightPixels(page, introduction, { x: 420, y: 270, width: 180, height: 42 }))
    .toBeGreaterThan(30);
  await testInfo.attach('fresh-campaign-introduction.png', { body: introduction, contentType: 'image/png' });
  await page.mouse.click(box.x + 510, box.y + 289);

  const map = await frame.getByRole('region', { name: 'Adventure map' });
  await expect(map).toBeVisible();
  await expect.poll(async () => changedPixels(page, introduction, await canvas.screenshot({ scale: 'css' })))
    .toBeGreaterThan(5000);
  const mapPath = testInfo.outputPath('fresh-campaign-map.png');
  await canvas.screenshot({ path: mapPath, scale: 'css' });
  await testInfo.attach('fresh-campaign-map.png', { path: mapPath, contentType: 'image/png' });

  const directions = [
    'Move North', 'Move North East', 'Move East', 'Move South East',
    'Move South', 'Move South West', 'Move West', 'Move North West',
  ];
  for (const name of directions) {
    await expect(map.getByRole('button', { name, exact: true })).toHaveCount(1);
  }
  const labels = await map.getByRole('button').evaluateAll(buttons =>
    buttons.map(button => button.getAttribute('aria-label') || button.textContent || '').map(label => label.trim()));
  const heroName = labels.find(label => / · \d+(?: !)?$/.test(label));
  expect(heroName, `Expected the fresh-start hero roster among: ${labels.join(' | ')}`).toBeTruthy();
  const hero = map.getByRole('button', { name: heroName, exact: true });
  await expect(hero).toHaveAttribute('aria-pressed', 'false');
  await hero.focus();
  await hero.press('Enter');
  await expect(hero).toHaveAttribute('aria-pressed', 'true');
  expect(errors).toEqual([]);
});
