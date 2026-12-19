const { test } = require('./helpers/test.cjs');
const { openGame, startSmallCampaign } = require('./helpers/portrait.cjs');
test('shot', async ({ page, request }) => {
  test.setTimeout(120000);
  const frame = await openGame(page, request);
  await startSmallCampaign(page, frame);
  await page.waitForTimeout(2000);
  await page.touchscreen.tap(203, 623); await page.waitForTimeout(700);
  await page.touchscreen.tap(203, 623); await page.waitForTimeout(100); await page.touchscreen.tap(203, 623);
  await page.waitForTimeout(1500);
  await page.screenshot({ path: 'test-results/s-0.png' });
  const taps = (process.env.TAPS || '').split(';').filter(Boolean); let i = 1;
  for (const t of taps) { const [x, y] = t.split(',').map(Number); await page.touchscreen.tap(x, y); await page.waitForTimeout(900); await page.screenshot({ path: `test-results/s-${i++}.png` }); }
});
