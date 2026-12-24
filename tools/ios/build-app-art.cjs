// Draws the iOS app icon and launch picture into platform/ios. Both are committed; run this only to change them.
// The icon is the crown of tools/build-title-art.cjs on the menu's navy; the launch picture is the existing title crest.
// Run: node tools/ios/build-app-art.cjs   (needs npm ci and npx playwright install chromium)
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '../..');
const out = path.join(root, 'platform/ios');
const NAVY = '#0c1630'; // RavenTheme.NAVY_DEEP, also the boot colour in prepare-project.cjs

const gem = (x, y, r, a, b) => `<g transform="translate(${x} ${y})"><circle r="${r + 5}" fill="#3b2608"/><circle r="${r}" fill="${a}"/><path d="M${-r * .6} ${-r * .1} Q${-r * .4} ${-r * .75} ${r * .25} ${-r * .65}" stroke="${b}" stroke-width="${r * .28}" fill="none" stroke-linecap="round"/></g>`;
const pearls = [[-196, -58, 14], [-88, -104, 15], [0, -148, 19], [88, -104, 15], [196, -58, 14]]
  .map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="url(#pearl)" stroke="#2c1a06" stroke-width="6"/>`).join('');

// Apple rounds the corners and rejects transparency, so the picture is a full opaque square.
const icon = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
<defs>
  <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a6"/><stop offset=".35" stop-color="#e2ae45"/><stop offset=".62" stop-color="#a8711f"/><stop offset=".8" stop-color="#d9a441"/><stop offset="1" stop-color="#7a4c10"/></linearGradient>
  <linearGradient id="goldDark" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9822b"/><stop offset="1" stop-color="#5a370c"/></linearGradient>
  <radialGradient id="field" cx=".5" cy=".42" r=".72"><stop offset="0" stop-color="#2f5196"/><stop offset=".55" stop-color="#1a2f63"/><stop offset="1" stop-color="${NAVY}"/></radialGradient>
  <radialGradient id="pearl" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fffdf0"/><stop offset=".5" stop-color="#f0cf85"/><stop offset="1" stop-color="#8f6018"/></radialGradient>
  <filter id="drop" x="-20%" y="-20%" width="140%" height="150%"><feDropShadow dx="0" dy="8" stdDeviation="9" flood-color="#000" flood-opacity=".6"/></filter>
</defs>
<rect width="1024" height="1024" fill="url(#field)"/>
<g opacity=".12" stroke="#cfe0ff" stroke-width="5" fill="none">
  ${Array.from({ length: 21 }, (_, i) => `<path d="M${-512 + i * 104} 0 L${i * 104} 1024 M${1536 - i * 104} 0 L${1024 - i * 104} 1024"/>`).join('')}
</g>
<g transform="translate(512 502) scale(1.92)" filter="url(#drop)">
  <path d="M-168 92 L-196 -48 L-116 18 L-88 -92 L-34 6 L0 -132 L34 6 L88 -92 L116 18 L196 -48 L168 92 Z" fill="url(#gold)" stroke="#2c1a06" stroke-width="8" stroke-linejoin="round"/>
  <path d="M-150 70 L-170 -8 L-108 44 L-84 -40 L-36 40 L0 -78 L36 40 L84 -40 L108 44 L170 -8 L150 70 Z" fill="url(#goldDark)" opacity=".55"/>
  <path d="M-176 84 Q0 122 176 84 L170 140 Q0 180 -170 140 Z" fill="url(#gold)" stroke="#2c1a06" stroke-width="8" stroke-linejoin="round"/>
  <path d="M-168 98 Q0 136 168 98" stroke="#fff0b8" stroke-width="5" fill="none" opacity=".8"/>
  ${gem(0, 138, 17, '#a51d22', '#ffb3a8')}${gem(-72, 131, 12, '#1d4fa3', '#b8d6ff')}${gem(72, 131, 12, '#1d4fa3', '#b8d6ff')}${gem(-132, 119, 9, '#a51d22', '#ffb3a8')}${gem(132, 119, 9, '#a51d22', '#ffb3a8')}
  ${pearls}
</g></svg>`;

// A square that fits any screen: iOS scales it to the shorter side and fills the rest with the same navy.
const crest = fs.readFileSync(path.join(root, 'assets/raven_crown/interface/title-crest.png')).toString('base64');
const launch = `<div style="width:1290px;height:1290px;background:${NAVY};display:grid;place-items:center"><img src="data:image/png;base64,${crest}"></div>`;

(async () => {
  const browser = await chromium.launch();
  for (const [name, size, html] of [['app-icon.png', 1024, icon], ['launch.png', 1290, launch]]) {
    const page = await browser.newPage({ viewport: { width: size, height: size }, deviceScaleFactor: 1 });
    await page.setContent(`<!doctype html><style>body{margin:0}svg{display:block}</style>${html}`);
    await page.evaluate(() => Promise.all([...document.images].map(image => image.decode())));
    await page.screenshot({ path: path.join(out, name) });
    console.log(name, fs.statSync(path.join(out, name)).size);
  }
  await browser.close();
})();
