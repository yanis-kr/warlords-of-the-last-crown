// iPhone portrait helpers (TAD v0.10 section 1). Taps use CSS pixels on the 390x844 iPhone 13 profile;
// semantic controls are located through the accessibility mirror wherever possible.
const { expect } = require('@playwright/test');

async function openGame(page, request) {
  if (!process.env.WARLORDS_WEB_URL) await request.get('/deploy');
  await page.goto(process.env.WARLORDS_WEB_URL || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  // A deployed build streams its assets; give the menu time to settle before the first tap.
  await page.waitForTimeout(process.env.WARLORDS_WEB_URL ? 5000 : 4000);
  return frame;
}

// Menu taps land on a canvas with no accessibility tree, so the only observable response is a changed
// frame. A screen transition may legitimately take a while under CI load, but a tap that never changes the
// screen is ignored player input: it is a failure, never retried (a retry would hide a real touch defect,
// #464). Responses slower than SLOW_RESPONSE_MS are logged so a slow-but-working menu stays visible.
const TRANSITION_ALLOWANCE_MS = 10000;
const STALLED_ALLOWANCE_MS = 45000;
const SLOW_RESPONSE_MS = 2000;

// Frames the page paints in one second: separates "the page is stalled/very slow" from "the page is
// running normally and ignored the tap".
async function framesPerSecond(page) {
  return page.evaluate(() => new Promise(resolve => {
    let frames = 0;
    const start = performance.now();
    const tick = () => {
      frames++;
      if (performance.now() - start >= 1000) resolve(frames);
      else requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
    setTimeout(() => resolve(frames), 3000);
  }));
}

async function waitForChange(page, before, started, limitMs) {
  while (Date.now() - started < limitMs) {
    await page.waitForTimeout(150);
    if (!before.equals(await page.screenshot())) return true;
  }
  return false;
}

async function tapAndExpectScreenChange(page, x, y, label, settleMs) {
  const before = await page.screenshot();
  const started = Date.now();
  await page.touchscreen.tap(x, y);
  let responded = await waitForChange(page, before, started, TRANSITION_ALLOWANCE_MS);
  if (!responded) {
    const fps = await framesPerSecond(page);
    if (fps < 5) {
      // The page is stalled (loaded runner): input is queued, not dropped. Allow for it, and say so.
      console.warn(`[tap] ${label}: page stalled (${fps} fps) after ${Date.now() - started} ms; waiting longer`);
      responded = await waitForChange(page, before, started, STALLED_ALLOWANCE_MS);
    }
    if (!responded) {
      throw new Error(`Tap at (${x}, ${y}) "${label}" was ignored: screen unchanged after ${Date.now() - started} ms with the page painting ${fps} fps`);
    }
  }
  const elapsed = Date.now() - started;
  if (elapsed > SLOW_RESPONSE_MS) console.warn(`[tap] ${label} responded after ${elapsed} ms`);
  await page.waitForTimeout(settleMs);
}

// Menu -> New Game -> New Small Campaign -> Skip Introduction, then wait for the adventure map.
async function startSmallCampaign(page, frame) {
  // v0.13 menu: the hot-seat Small campaign lives under Settings > Advanced Setup.
  await tapAndExpectScreenChange(page, 195, 426, 'Settings', 800);
  await tapAndExpectScreenChange(page, 195, 346, 'Advanced Setup', 800);
  await tapAndExpectScreenChange(page, 195, 327, 'New Small Campaign', 1000);
  await tapAndExpectScreenChange(page, 260, 403, 'Skip Introduction', 0);
  const region = frame.getByRole('region', { name: 'Adventure map' });
  await expect(region.getByRole('button', { name: /Capital/ }).first()).toBeVisible({ timeout: 40000 });
  return region;
}

async function centerOf(locator) {
  const box = await locator.boundingBox();
  expect(box, 'control must be laid out').toBeTruthy();
  return { x: box.x + box.width / 2, y: box.y + box.height / 2, box };
}

async function tap(page, locator) {
  const c = await centerOf(locator);
  await page.touchscreen.tap(c.x, c.y);
  return c;
}

async function doubleTap(page, locator) {
  const c = await centerOf(locator);
  await page.touchscreen.tap(c.x, c.y);
  await page.waitForTimeout(100);
  await page.touchscreen.tap(c.x, c.y);
  return c;
}

module.exports = { openGame, startSmallCampaign, tapAndExpectScreenChange, centerOf, tap, doubleTap };
