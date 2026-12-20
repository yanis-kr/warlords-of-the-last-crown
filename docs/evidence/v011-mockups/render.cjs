// Renders the TAD v0.11 mockups (docs/evidence/v011-mockups/src/mockups.html) to PNGs at the two supported
// iPhone portrait sizes. Usage: node docs/evidence/v011-mockups/render.cjs
const { webkit } = require('@playwright/test');
const path = require('path');
const fs = require('fs');
const sizes = { small: [375, 667], large: [430, 932] };
const views = ['hero', 'city', 'transfer', 'tutorial'];
(async () => {
  const browser = await webkit.launch();
  const out = __dirname;
  const url = 'file:///' + path.join(__dirname, 'src', 'mockups.html').replace(/\\/g, '/');
  for (const [name, [w, h]] of Object.entries(sizes)) {
    for (const v of views) {
      const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: 2 });
      await page.goto(`${url}?v=${v}`);
      await page.waitForTimeout(400);
      const file = path.join(out, `mockup-${v}-${name}.png`);
      await page.screenshot({ path: file });
      fs.statSync(file);
      await page.close();
    }
  }
  await browser.close();
})();
