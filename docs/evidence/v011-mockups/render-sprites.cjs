// Rasterises the approved village and town proposals to 384x384 map sprites (#467).
// Usage: node docs/evidence/v011-mockups/render-sprites.cjs
const { webkit } = require('@playwright/test');
const path = require('path');
const { pathToFileURL } = require('url');
(async () => {
  const browser = await webkit.launch();
  const page = await browser.newPage({ viewport: { width: 1240, height: 800 }, deviceScaleFactor: 1 });
  await page.goto(pathToFileURL(path.join(__dirname, 'src', 'stages.html')).href);
  const svgs = page.locator('#row svg');
  const names = ['village-3x3.png', 'town-3x3.png'];
  for (let i = 0; i < names.length; i++) {
    const svg = svgs.nth(i);
    await svg.evaluate(el => { el.style.width = '384px'; el.style.height = '384px'; el.style.borderRadius = '0'; });
    await svg.screenshot({ path: path.join(__dirname, '..', '..', '..', 'assets', 'map-markers', names[i]) });
  }
  await browser.close();
})();
