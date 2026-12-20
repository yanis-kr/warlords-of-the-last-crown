// Rasterises the improvement-site proposals to 192x192 transparent map sprites (#470).
// Usage: node docs/evidence/v011-sites/render-sites.cjs
const { webkit } = require('@playwright/test');
const path = require('path');
const { pathToFileURL } = require('url');
(async () => {
  const browser = await webkit.launch();
  const page = await browser.newPage({ viewport: { width: 800, height: 220 }, deviceScaleFactor: 1 });
  await page.goto(pathToFileURL(path.join(__dirname, 'sites.html')).href);
  for (const name of ['fountain', 'lodge', 'library', 'academy']) {
    await page.locator('#' + name).screenshot({ path: path.join(__dirname, '..', '..', '..', 'assets', 'map-markers', `site-${name}.png`), omitBackground: true });
  }
  await browser.close();
})();
