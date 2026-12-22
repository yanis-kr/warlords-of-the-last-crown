const { test, expect } = require('@playwright/test');
const fs = require('node:fs/promises');

const remote = Boolean(process.env.WARLORDS_WEB_URL);

// Count light-on-dark horizontal edges in the centered menu region of the
// Godot canvas. A uniform gray or blank canvas cannot satisfy this signature.
async function menuInkEdges(dataUrl) {
  const image = new Image();
  image.src = dataUrl;
  await image.decode();
  const canvas = document.createElement('canvas');
  canvas.width = image.width; canvas.height = image.height;
  const context = canvas.getContext('2d', { willReadFrequently: true });
  context.drawImage(image, 0, 0);
  const pixels = context.getImageData(0, 0, image.width, image.height).data;
  let edges = 0;
  for (let y = Math.floor(image.height * 0.25); y < image.height * 0.75; y++) {
    for (let x = Math.floor(image.width * 0.25) + 1; x < image.width * 0.75; x++) {
      const i = (y * image.width + x) * 4;
      const bright = pixels[i] > 150 && pixels[i + 1] > 150 && pixels[i + 2] > 150;
      const prev = i - 4;
      const dark = pixels[prev] < 110 && pixels[prev + 1] < 110 && pixels[prev + 2] < 110;
      if (bright && dark) edges++;
    }
  }
  return edges;
}

async function changedPixels(page, before, after) {
  return page.evaluate(async ([first, second]) => {
    const images = await Promise.all([first, second].map(async src => {
      const image = new Image(); image.src = src; await image.decode(); return image;
    }));
    const canvas = document.createElement('canvas'); canvas.width = 80; canvas.height = 80;
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    const pixels = images.map(image => {
      ctx.drawImage(image, 0, 0, 80, 80);
      return ctx.getImageData(0, 0, 80, 80).data;
    });
    let changed = 0;
    for (let i = 0; i < pixels[0].length; i += 4) {
      if (Math.abs(pixels[0][i] - pixels[1][i]) + Math.abs(pixels[0][i + 1] - pixels[1][i + 1])
          + Math.abs(pixels[0][i + 2] - pixels[1][i + 2]) > 60) changed++;
    }
    return changed;
  }, [before, after]);
}

// The focused Back button has a light outline. Sample away from its centered
// caption and measure that outline in CSS pixels, not device screenshot pixels.
async function backOutline(page, dataUrl) {
  return page.evaluate(async src => {
    const image = new Image(); image.src = src; await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = image.width; canvas.height = image.height;
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(image, 0, 0);
    const pixels = ctx.getImageData(0, 0, image.width, image.height).data;
    const x = Math.floor(image.width * 0.1), rows = [];
    for (let y = Math.floor(image.height * 0.75); y < image.height; y++) {
      const i = (y * image.width + x) * 4;
      // A light outline, or the brass rim the Raven Crown buttons use on the dark carved-oak panel.
      const [r, g, b] = [pixels[i], pixels[i + 1], pixels[i + 2]];
      if ((r > 100 && g > 100 && b > 100) || (r > 140 && g > 100 && r > b + 50)) rows.push(y);
    }
    return rows.length >= 2 ? { top: rows[0], bottom: rows[rows.length - 1] } : null;
  }, dataUrl);
}

test('@fast @startup @mobile starts an exact build without browser errors or layout overflow', async ({ page, request, baseURL }, testInfo) => {
  const viewport = page.viewportSize();
  testInfo.annotations.push({ type: 'evidence', description: `Browser profile ${testInfo.project.name}; viewport ${viewport.width}x${viewport.height}; game UI state: menu and Legend only.` });
  const errors = [];
  const failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('requestfailed', request => failures.push(`${request.method()} ${request.url()}: ${request.failure()?.errorText}`));
  page.on('response', response => { if (response.status() >= 400) failures.push(`HTTP ${response.status()} ${response.url()}`); });
  try {
    if (remote) {
      const manifest = await request.get(new URL('version.json', baseURL).href, { headers: { 'Cache-Control': 'no-cache' } });
      expect(manifest.ok()).toBeTruthy();
      expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
    } else {
      expect((await request.get(`http://127.0.0.1:${process.env.WARLORDS_TEST_PORT || 4179}/deploy`)).ok()).toBeTruthy();
    }
    const packPromise = page.waitForResponse(response => /\/index\.pck(?:\?|$)/.test(response.url()), { timeout: 60000 });
    await page.goto(baseURL);
    const pack = await packPromise;
    expect(pack.ok()).toBeTruthy();
    if (remote) expect(pack.url()).toContain(`/builds/${process.env.WARLORDS_EXPECTED_SHA}/`);
    const frame = page.frameLocator('iframe[title=Game]');
    await expect(frame.locator('#canvas')).toBeVisible({ timeout: 60000 });
    await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
    const blank = await page.evaluate(() => {
      const canvas = document.createElement('canvas');
      canvas.width = 300; canvas.height = 300;
      const context = canvas.getContext('2d');
      context.fillStyle = '#aaa'; context.fillRect(0, 0, 300, 300);
      return canvas.toDataURL('image/png');
    });
    expect(await page.evaluate(menuInkEdges, blank)).toBe(0);
    await expect.poll(async () => {
      const image = await frame.locator('#canvas').screenshot();
      return page.evaluate(menuInkEdges, 'data:image/png;base64,' + image.toString('base64'));
    }, { timeout: 30000 }).toBeGreaterThan(20);
    await expect.poll(() => frame.locator('html').evaluate(element => {
      const canvas = element.querySelector('#canvas');
      const rect = canvas.getBoundingClientRect();
      return element.scrollWidth <= innerWidth && element.scrollHeight <= innerHeight &&
        rect.left >= 0 && rect.top >= 0 && rect.right <= innerWidth + 1 && rect.bottom <= innerHeight + 1;
    })).toBe(true);
    await expect.poll(() => page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth)).toBe(true);
    await expect.poll(() => page.evaluate(() => document.documentElement.scrollHeight <= window.innerHeight)).toBe(true);
    const canvas = frame.locator('#canvas');
    const asData = async () => 'data:image/png;base64,' + (await canvas.screenshot({ scale: 'css' })).toString('base64');
    const menu = await asData();
    const { width, height } = page.viewportSize();
    const activate = async (x, y) => testInfo.project.use.hasTouch
      ? page.touchscreen.tap(x, y) : page.mouse.click(x, y);
    // v0.13: the Legend sits under How to Play (offsets from screen centre scale with the width).
    await activate(width / 2, height / 2 + width * 0.110);
    await expect.poll(async () => changedPixels(page, menu, await asData()), { timeout: 40000 }).toBeGreaterThan(40);
    const howTo = await asData();
    await activate(width / 2, height / 2 + width * 0.087);
    await expect.poll(async () => changedPixels(page, howTo, await asData()), { timeout: 40000 }).toBeGreaterThan(1500);
    const legend = await asData();
    const outline = await backOutline(page, legend);
    expect(outline).not.toBeNull();
    expect(outline.bottom - outline.top).toBeGreaterThanOrEqual(42);
    const legendPath = testInfo.outputPath('legend.png');
    await page.screenshot({ path: legendPath, fullPage: true });
    await testInfo.attach('legend', { path: legendPath, contentType: 'image/png' });
    await activate(width / 2, (outline.top + outline.bottom) / 2);
    await expect.poll(async () => changedPixels(page, legend, await asData()), { timeout: 40000 }).toBeGreaterThan(1500);
    await expect.poll(async () => changedPixels(page, howTo, await asData()), { timeout: 40000 }).toBeLessThan(500);
    await activate(width / 2, height / 2 + width * 0.185);
    await expect.poll(async () => changedPixels(page, menu, await asData()), { timeout: 40000 }).toBeLessThan(500);
    expect(errors).toEqual([]);
    expect(failures).toEqual([]);
  } finally {
    const screenshotPath = testInfo.outputPath('startup.png');
    const errorsPath = testInfo.outputPath('browser-errors.json');
    const profilePath = testInfo.outputPath('profile.json');
    await fs.writeFile(errorsPath, JSON.stringify({ errors, failures }, null, 2));
    await fs.writeFile(profilePath, JSON.stringify({
      project: testInfo.project.name,
      browserName: testInfo.project.use.browserName,
      viewport,
      deviceScaleFactor: testInfo.project.use.deviceScaleFactor,
      touch: testInfo.project.use.hasTouch,
      exactDeployedSha: remote ? process.env.WARLORDS_EXPECTED_SHA : null,
      verifiedStates: ['startup menu', 'Legend'],
      notVerified: ['map directional hit targets', 'carousel gesture ownership', 'selection identity and camera restoration'],
    }, null, 2));
    await page.screenshot({ path: screenshotPath, fullPage: true }).catch(() => {});
    if (await fs.access(screenshotPath).then(() => true, () => false)) {
      await testInfo.attach(`${testInfo.project.name}-startup`, { path: screenshotPath, contentType: 'image/png' });
    }
    await testInfo.attach('browser-errors', { path: errorsPath, contentType: 'application/json' });
    await testInfo.attach('profile-metadata', { path: profilePath, contentType: 'application/json' });
  }
});

test('@fast @mobile Legend respects simulated phone safe insets', async ({ page, request, baseURL }, testInfo) => {
  test.skip(!testInfo.project.name.startsWith('iphone-'), 'Phone safe-area layout check');
  const errors = [], failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('requestfailed', request => failures.push(`${request.method()} ${request.url()}: ${request.failure()?.errorText}`));
  page.on('response', response => { if (response.status() >= 400) failures.push(`HTTP ${response.status()} ${response.url()}`); });
  try {
  if (remote) {
    const manifest = await request.get(new URL('version.json', baseURL).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect(manifest.ok()).toBeTruthy();
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else {
    expect((await request.get(`http://127.0.0.1:${process.env.WARLORDS_TEST_PORT || 4179}/deploy`)).ok()).toBeTruthy();
  }
  const packPromise = remote
    ? page.waitForResponse(response => /\/index\.pck(?:\?|$)/.test(response.url()), { timeout: 60000 })
    : null;
  await page.goto(baseURL);
  if (packPromise) {
    const pack = await packPromise;
    expect(pack.ok()).toBeTruthy();
    expect(pack.url()).toContain(`/builds/${process.env.WARLORDS_EXPECTED_SHA}/`);
  }
  await page.evaluate(() => {
    for (const [side, value] of Object.entries({ top: 12, right: 30, bottom: 16, left: 35 }))
      document.body.style.setProperty(`--game-safe-${side}`, `${value}px`);
  });
  const frame = page.frameLocator('iframe[title=Game]');
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  const iframe = page.locator('iframe[title=Game]');
  const size = page.viewportSize();
  await expect.poll(() => iframe.boundingBox()).toMatchObject({
    x: 35, y: 12, width: size.width - 65, height: size.height - 28,
  });
  const rect = await iframe.boundingBox();
  const canvas = frame.locator('#canvas');
  const asData = async () => 'data:image/png;base64,' + (await canvas.screenshot({ scale: 'css' })).toString('base64');
  await expect.poll(async () => page.evaluate(menuInkEdges, await asData()), { timeout: 30000 }).toBeGreaterThan(20);
  const menu = await asData();
  // v0.13: the Legend sits under How to Play (offsets from screen centre scale with the width).
  await page.touchscreen.tap(rect.x + rect.width / 2, rect.y + rect.height / 2 + rect.width * 0.110);
  await expect.poll(async () => changedPixels(page, menu, await asData()), { timeout: 40000 }).toBeGreaterThan(40);
  const howTo = await asData();
  await page.touchscreen.tap(rect.x + rect.width / 2, rect.y + rect.height / 2 + rect.width * 0.087);
  await expect.poll(async () => changedPixels(page, howTo, await asData()), { timeout: 40000 }).toBeGreaterThan(1500);
  const legend = await asData();
  const outline = await backOutline(page, legend);
  expect(outline).not.toBeNull();
  expect(outline.bottom - outline.top).toBeGreaterThanOrEqual(42);
  const screenshot = testInfo.outputPath('legend-safe-insets.png');
  await page.screenshot({ path: screenshot });
  await testInfo.attach('legend-safe-insets', { path: screenshot, contentType: 'image/png' });
  await page.touchscreen.tap(rect.x + rect.width / 2, rect.y + (outline.top + outline.bottom) / 2);
  await expect.poll(async () => changedPixels(page, howTo, await asData()), { timeout: 40000 }).toBeLessThan(500);
  await page.touchscreen.tap(rect.x + rect.width / 2, rect.y + rect.height / 2 + rect.width * 0.185);
  await expect.poll(async () => changedPixels(page, menu, await asData()), { timeout: 40000 }).toBeLessThan(500);
  expect(errors).toEqual([]);
  expect(failures).toEqual([]);
  } finally {
    const errorsPath = testInfo.outputPath('safe-insets-errors.json');
    await fs.writeFile(errorsPath, JSON.stringify({ errors, failures }, null, 2));
    await testInfo.attach('safe-insets-errors', { path: errorsPath, contentType: 'application/json' });
    await page.screenshot({ path: testInfo.outputPath('safe-insets-final.png') }).catch(() => {});
  }
});
