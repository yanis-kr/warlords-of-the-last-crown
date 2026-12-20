const { test, expect } = require('./helpers/test.cjs');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

// v0.11 final integration: the deterministic showcase save (four improvement sites, an adjacent army,
// artifacts, a garrisoned capital) is resumed at both supported iPhone sizes and the affected screens are
// captured for inspection against the approved mockups. Every tap is a real touch.
test.setTimeout(240000);

async function openShowcase(page, request, testInfo, w, h) {
  const fixture = path.resolve(__dirname, '../../build/test-fixtures/showcase.save');
  test.skip(!fs.existsSync(fixture), 'showcase fixture not generated');
  const bytes = [...fs.readFileSync(fixture)];
  await seedAndResumeRouteConsent(page, { request, fixtureBytes: bytes, testInfo, finalViewport: { width: w, height: h } });
  return async (name) => {
    await page.waitForTimeout(900);
    const png = await page.screenshot();
    fs.mkdirSync('test-results/final-screens', { recursive: true });
    fs.writeFileSync(`test-results/final-screens/${name}-${w}x${h}.png`, png);
    await testInfo.attach(`${name}-${w}x${h}`, { body: png, contentType: 'image/png' });
  };
}

for (const [w, h] of [[375, 667], [430, 932]]) {
  test(`@extended @settlement @mobile final screens at ${w}x${h}: map sites, hero sheet, meet and exchange`, async ({ page, request }, testInfo) => {
    const shot = await openShowcase(page, request, testInfo, w, h);
    await shot('map-sites');
    await page.touchscreen.tap(Math.round(188 * w / 375), Math.round(372 * h / 667));
    await page.waitForTimeout(600);
    await page.touchscreen.tap(Math.round(222 * w / 375), 58);
    await shot('hero-sheet');
    await page.touchscreen.tap(Math.round(298 * w / 375), w === 375 ? 416 : 476);
    await shot('meet-and-exchange');
  });

  test(`@extended @settlement @mobile final screens at ${w}x${h}: city scene`, async ({ page, request }, testInfo) => {
    const shot = await openShowcase(page, request, testInfo, w, h);
    // Capital card: select, centre, open — as the player does.
    for (let i = 0; i < 3; i += 1) {
      await page.touchscreen.tap(Math.round(203 * w / 390), h - 41);
      await page.waitForTimeout(500);
    }
    await shot('city');
    await page.mouse.move(w / 2, h / 2);
    await page.mouse.wheel(0, 380);
    await shot('city-garrison');
    await page.mouse.wheel(0, 700);
    await shot('city-troops');
  });
}
