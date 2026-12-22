// v0.11 product acceptance: the complete 43-step Guided Lesson at both iPhone portrait sizes. Each step is driven by a
// real touch on the coach's action button and must visibly advance the lesson (an ignored tap fails, never retried).
// Tutorial progress is deliberately separate from campaign saves, so the authoritative signals here are the lesson's
// own step label (rendered text compared pixel-wise) and the final completed state.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');
const { openGame } = require('../helpers/portrait.cjs');

const BUTTONS = {
  375: { action: [245, 628], restart: [72, 628], exit: [340, 544], strip: { x: 0, y: 515, width: 375, height: 152 } },
  430: { action: [281, 892], restart: [83, 892], exit: [390, 802], strip: { x: 0, y: 770, width: 430, height: 162 } },
};

test('@acceptance tutorial: Guided Lesson walks all 43 steps, resumes after exit, restarts', async ({ page, request }, testInfo) => {
  test.setTimeout(420000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  const frame = await openGame(page, request);
  const size = H.sizeOf(page);
  // The Guided Lesson is not part of the v0.13 primary (Extra Small, iPhone 14) redesign: its coach buttons are measured at
  // 375x667 and 430x932 only, so it runs under the on-demand compatibility profile (#576, npm run test:acceptance:compat).
  test.skip(!BUTTONS[size.width], `tutorial coach coordinates are not measured at ${size.width}px; covered by the compat sizes`);
  const b = BUTTONS[size.width];
  const s = { page, frame, size, testInfo, shots: [] };
  const strip = () => page.screenshot({ clip: b.strip });
  // The step heading and prompt (not the buttons, whose pressed/focus styling differs after a tap) identify the step.
  const head = () => page.screenshot({ clip: { ...b.strip, y: b.strip.y + 8, height: Math.round(b.strip.height * 0.5) } });
  const step = async (title, body) => { try { const out = await test.step(title, body); record(s, title, 'pass'); return out; } catch (e) { record(s, title, 'fail', String(e.message).split('\n')[0]); throw e; } };

  let firstStrip;
  await step('open the Guided Lesson from the New Game menu', async () => {
    const menuStrip = await strip();  // the lesson card now sits at the bottom edge, as in the mockup
    await H.centeredTap(page, [195, 426], 900);
    await H.centeredTap(page, [195, 346], 1000);
    await H.centeredTap(page, [195, 425], 1000);
    await expect.poll(async () => H.screenDiff(page, menuStrip, await strip()), { timeout: 60000, message: 'lesson coach never appeared' }).toBeGreaterThan(200);
    await page.waitForTimeout(2500);
    await H.shot(s, '30-lesson-step-1');
    firstStrip = await head();
  });

  await step('walk steps 1 to 43, each tap advancing the lesson', async () => {
    for (let n = 1; n <= 43; n += 1) {
      const before = await strip();
      await page.touchscreen.tap(...b.action);
      await expect.poll(async () => H.screenDiff(page, before, await strip()), { timeout: 10000, message: `step ${n}: the tap did not advance the lesson (ignored tap)` }).toBeGreaterThan(20);
      await page.waitForTimeout(150);
      if ([10, 20, 30, 40].includes(n)) await H.shot(s, `31-lesson-after-step-${n}`);
    }
    await H.shot(s, '32-lesson-complete');
    const complete = await strip();
    await page.touchscreen.tap(...b.action);
    await page.waitForTimeout(600);
    expect(await H.screenDiff(page, complete, await strip()), 'the completed lesson must not advance further').toBeLessThan(20);
  });

  await step('exit and re-enter: a completed lesson starts again from step 1', async () => {
    await page.touchscreen.tap(...b.exit);
    await page.waitForTimeout(1500);
    await H.centeredTap(page, [195, 426], 900);
    await H.centeredTap(page, [195, 346], 1000);
    await H.centeredTap(page, [195, 425], 3000);
    await H.shot(s, '33-lesson-reentered');
    expect(await H.screenDiff(page, firstStrip, await head()), 'a fresh lesson should show step 1').toBeLessThan(400);
  });

  await step('restart after progress returns to step 1', async () => {
    for (let n = 0; n < 3; n += 1) {
      const before = await strip();
      await page.touchscreen.tap(...b.action);
      await expect.poll(async () => H.screenDiff(page, before, await strip()), { timeout: 10000 }).toBeGreaterThan(20);
    }
    const advanced = await strip();
    await page.touchscreen.tap(...b.restart);
    await expect.poll(async () => H.screenDiff(page, advanced, await strip()), { timeout: 10000, message: 'Restart tap ignored' }).toBeGreaterThan(20);
    await page.waitForTimeout(1500);
    await H.shot(s, '34-lesson-restarted');
    expect(await H.screenDiff(page, firstStrip, await head())).toBeLessThan(400);
    await page.touchscreen.tap(...b.exit);
    await page.waitForTimeout(800);
  });
  expect(errors).toEqual([]);
});
