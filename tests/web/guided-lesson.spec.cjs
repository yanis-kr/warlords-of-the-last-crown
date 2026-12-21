const { test, expect } = require('./helpers/test.cjs');
const { openGame } = require('./helpers/portrait.cjs');

// iPhone portrait (390x664 CSS px): menu -> New Game -> Guided Lesson; the lesson card sits at the bottom edge.
const SETTINGS = [195, 426];
const ADVANCED_SETUP = [195, 346];
const GUIDED_LESSON = [195, 425];
const CONTINUE = [256, 623];
const RESTART = [74, 623];
const EXIT = [355, 541];
const STRIP = { x: 0, y: 513, width: 390, height: 151 };
const HEAD = { x: 0, y: 523, width: 390, height: 62 };  // step label, progress bar and prompt (no buttons: their pressed state differs)
const STEP_LABEL = { x: 0, y: 523, width: 200, height: 24 };

test.setTimeout(240000);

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

async function openLesson(page, request) {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  await openGame(page, request);
  await page.touchscreen.tap(...SETTINGS);
  await page.waitForTimeout(900);
  await page.touchscreen.tap(...ADVANCED_SETUP);
  await page.waitForTimeout(1000);
  const menuStrip = await page.screenshot({ clip: STRIP });
  await page.touchscreen.tap(...GUIDED_LESSON);
  // The lesson bar replaces the menu's top strip; wait for it (slow CI runners need far more than a fixed delay).
  await expect.poll(async () => changed(page, menuStrip, await strip(page)), { timeout: 60000 }).toBeGreaterThan(200);
  await page.waitForTimeout(2500);
  return errors;
}

const strip = page => page.screenshot({ clip: STRIP });
const tap = (page, point) => page.touchscreen.tap(...point);

test('@extended @tutorial portrait Guided Lesson: coach, Continue, restart, resume and exit', async ({ page, request }, testInfo) => {
  const errors = await openLesson(page, request);
  const first = await strip(page);
  const firstHead = await page.screenshot({ clip: HEAD });
  await testInfo.attach('guided-lesson-step-1.png', { body: await page.screenshot(), contentType: 'image/png' });
  await tap(page, CONTINUE);
  await expect.poll(async () => changed(page, first, await strip(page)), { timeout: 10000 }).toBeGreaterThan(20);
  for (let step = 0; step < 3; step++) {
    const before = await strip(page);
    await tap(page, CONTINUE);
    await expect.poll(async () => changed(page, before, await strip(page)), { timeout: 10000 }).toBeGreaterThan(20);
  }
  await page.waitForTimeout(1500);  // let the card finish re-rendering before the label is recorded
  const stepFive = await page.screenshot({ clip: STEP_LABEL });
  await testInfo.attach('guided-lesson-step-5.png', { body: await page.screenshot(), contentType: 'image/png' });

  // Exit, re-enter: the lesson resumes at the saved step instead of step 1.
  await tap(page, EXIT);
  await page.waitForTimeout(1200);
  await tap(page, SETTINGS);
  await page.waitForTimeout(900);
  await tap(page, ADVANCED_SETUP);
  await page.waitForTimeout(1000);
  await tap(page, GUIDED_LESSON);
  await page.waitForTimeout(1800);
  expect(await changed(page, stepFive, await page.screenshot({ clip: STEP_LABEL }))).toBeLessThan(10);

  // Restart returns to step 1.
  await tap(page, RESTART);
  await expect.poll(async () => changed(page, firstHead, await page.screenshot({ clip: HEAD })), { timeout: 10000 }).toBeLessThan(200);
  await tap(page, EXIT);
  await page.waitForTimeout(800);
  expect(errors).toEqual([]);
});

test('@extended @tutorial @combat @movement @reports portrait Guided Lesson walks all 43 steps to completion through Continue', async ({ page, request }, testInfo) => {
  const errors = await openLesson(page, request);
  for (let step = 1; step <= 43; step++) {
    const before = await strip(page);
    await tap(page, CONTINUE);
    await expect.poll(async () => changed(page, before, await strip(page)), { timeout: 10000, message: `step ${step} did not change the lesson strip` }).toBeGreaterThan(20);
    await page.waitForTimeout(150);
  }
  await testInfo.attach('guided-lesson-complete.png', { body: await page.screenshot(), contentType: 'image/png' });
  const complete = await strip(page);
  await tap(page, CONTINUE);
  await page.waitForTimeout(500);
  expect(await changed(page, complete, await strip(page))).toBeLessThan(20);
  await tap(page, EXIT);
  await page.waitForTimeout(800);
  expect(errors).toEqual([]);
});
