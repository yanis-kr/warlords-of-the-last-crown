// Renders the settlement stage sheet proposal (#467): node docs/evidence/v011-mockups/render-stages.cjs
const { webkit } = require('@playwright/test');
const path = require('path');
const { pathToFileURL } = require('url');
(async () => {
  const browser = await webkit.launch();
  const page = await browser.newPage({ viewport: { width: 1240, height: 800 }, deviceScaleFactor: 1 });
  await page.goto(pathToFileURL(path.join(__dirname, 'src', 'stages.html')).href);
  await page.waitForTimeout(400);
  await page.screenshot({ path: path.join(__dirname, 'settlement-stage-sheet.png'), fullPage: true });
  await browser.close();
})();
