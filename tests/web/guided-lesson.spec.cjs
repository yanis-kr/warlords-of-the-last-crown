const { test, expect } = require('./helpers/test.cjs');

const remoteURL = process.env.WARLORDS_WEB_URL
  ? new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href
  : null;

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(120000);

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

// Canvas coordinates in the 844x390 landscape profile (menu: New Game, then Guided Lesson;
// lesson bar: Continue / Restart / Exit at the top right).
const NEW_GAME = [422, 171];
const GUIDED_LESSON = [421, 320];
const CONTINUE = [665, 37];
const RESTART = [733, 37];
const EXIT = [800, 37];
const CAPITAL_TILE = [421, 250];

test('@extended @tutorial Guided Lesson opens from the menu, advances with Continue, restarts and exits', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  if (remoteURL) {
    const manifest = await request.get(new URL('version.json', remoteURL).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else {
    await request.get('/deploy');
  }
  await page.goto(remoteURL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible({ timeout: 60000 });
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  await page.waitForTimeout(2500);
  const box = await canvas.boundingBox();
  // Park the pointer afterwards so hover highlights do not pollute pixel comparisons.
  const tap = async ([x, y]) => { await page.mouse.click(box.x + x, box.y + y); await page.mouse.move(box.x + 420, box.y + 385); };
  const shot = () => canvas.screenshot({ scale: 'css' });

  const menu = await shot();
  await tap(NEW_GAME);
  await expect.poll(async () => changed(page, menu, await shot())).toBeGreaterThan(5000);
  const chooser = await shot();
  await tap(GUIDED_LESSON);
  await expect.poll(async () => changed(page, chooser, await shot())).toBeGreaterThan(5000);
  const lesson = await shot();
  await testInfo.attach('guided-lesson-step-1.png', { body: lesson, contentType: 'image/png' });
  // The lesson is an isolated game: the shared map region and its capital are exposed semantically.
  await expect(frame.getByRole('button', { name: 'Human Capital' })).toBeVisible();
  await page.waitForTimeout(1000);
  const lessonText = await page.screenshot({ scale: 'css', clip: { x: box.x, y: box.y, width: 420, height: 50 } });

  // Step 1 targets the capital tile: tapping the highlighted tile is the real control for the step.
  const firstStrip = await page.screenshot({ scale: 'css', clip: { x: box.x, y: box.y, width: 420, height: 50 } });
  await tap(CAPITAL_TILE);
  await expect.poll(async () => changed(page, firstStrip, await page.screenshot({ scale: 'css', clip: { x: box.x, y: box.y, width: 420, height: 50 } }))).toBeGreaterThan(40);
  await tap(CONTINUE);
  await expect.poll(async () => changed(page, lesson, await shot())).toBeGreaterThan(200);
  const second = await shot();
  await tap(CONTINUE);
  await expect.poll(async () => changed(page, second, await shot())).toBeGreaterThan(200);
  await testInfo.attach('guided-lesson-step-3.png', { body: await shot(), contentType: 'image/png' });

  // Compare only the progress/prompt text strip (steps 1 and 3 share the same map view).
  const strip = () => page.screenshot({ scale: 'css', clip: { x: box.x, y: box.y, width: 420, height: 50 } });
  const stepThreeText = await strip();
  await tap(RESTART);
    expect(await changed(page, lessonText, stepThreeText)).toBeGreaterThan(40);
  await expect.poll(async () => changed(page, lessonText, await strip()), { timeout: 10000 }).toBeLessThan(40);
  const restarted = await shot();

  await tap(EXIT);
  await expect.poll(async () => changed(page, restarted, await shot())).toBeGreaterThan(5000);
  expect(errors).toEqual([]);
});

test('@extended @tutorial Guided Lesson walks all 43 steps to completion through Continue', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  if (remoteURL) {
    const manifest = await request.get(new URL('version.json', remoteURL).href, { headers: { 'Cache-Control': 'no-cache' } });
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else {
    await request.get('/deploy');
  }
  await page.goto(remoteURL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible({ timeout: 60000 });
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  await page.waitForTimeout(2500);
  const box = await canvas.boundingBox();
  const tap = async ([x, y]) => { await page.mouse.click(box.x + x, box.y + y); await page.mouse.move(box.x + 420, box.y + 385); };
  const strip = () => page.screenshot({ scale: 'css', clip: { x: box.x, y: box.y, width: 420, height: 50 } });
  await tap(NEW_GAME);
  await page.waitForTimeout(800);
  await tap(GUIDED_LESSON);
  await page.waitForTimeout(1500);
  // Every Continue must visibly advance the progress/prompt strip; the 43rd completes the lesson.
  for (let step = 1; step <= 43; step++) {
    const before = await strip();
    await tap(CONTINUE);
    await expect.poll(async () => changed(page, before, await strip()), { timeout: 10000, message: `step ${step} did not change the lesson strip` }).toBeGreaterThan(20);
    await page.waitForTimeout(150);
  }
  await testInfo.attach('guided-lesson-complete.png', { body: await canvas.screenshot({ scale: 'css' }), contentType: 'image/png' });
  const complete = await strip();
  await tap(CONTINUE);
  await page.waitForTimeout(500);
  expect(await changed(page, complete, await strip())).toBeLessThan(20);
  await tap(EXIT);
  await page.waitForTimeout(800);
  expect(errors).toEqual([]);
});
