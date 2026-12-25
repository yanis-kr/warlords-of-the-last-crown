// Draws the iOS launch picture, the title crest on the menu's navy, into platform/ios. It is committed; run this only to change it.
// The app icon beside it comes from tools/raven_crown/build_menu_art.py.
// Run: node tools/ios/build-app-art.cjs   (needs npm ci and npx playwright install chromium)
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '../..');
const out = path.join(root, 'platform/ios');
const NAVY = '#0c1630'; // RavenTheme.NAVY_DEEP, also the boot colour in prepare-project.cjs

// A square that fits any screen: iOS scales it to the shorter side and fills the rest with the same navy.
const crest = fs.readFileSync(path.join(root, 'assets/raven_crown/interface/title-crest.png')).toString('base64');
const launch = `<div style="width:1290px;height:1290px;background:${NAVY};display:grid;place-items:center"><img src="data:image/png;base64,${crest}"></div>`;

(async () => {
  const browser = await chromium.launch();
  for (const [name, size, html] of [['launch.png', 1290, launch]]) {
    const page = await browser.newPage({ viewport: { width: size, height: size }, deviceScaleFactor: 1 });
    await page.setContent(`<!doctype html><style>body{margin:0}</style>${html}`);
    await page.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
    await page.screenshot({ path: path.join(out, name) });
    console.log(name, fs.statSync(path.join(out, name)).size);
  }
  await browser.close();
})();
