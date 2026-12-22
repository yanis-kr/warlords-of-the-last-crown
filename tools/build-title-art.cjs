// Draws the main-menu title (issue #609): an original crown, shield and crossed swords in vector, with the project's own
// brass raven and the project's title face. Nothing here is needed at run time.
// Run: node tools/build-title-art.cjs [output.png]
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..');
const out = path.resolve(process.argv[2] || path.join(root, 'assets/raven_crown/interface/title-crest.png'));
const data = (file, mime) => `data:${mime};base64,${fs.readFileSync(path.join(root, file)).toString('base64')}`;
const W = 1080;
// The drawing is laid out on a 1080-wide sheet; the picture is cut to the crest and lettering.
const CUT = { x: 132, y: 22, width: 816, height: 860 };

const sword = `
  <g>
    <path d="M-15 -330 L0 -372 L15 -330 L15 120 L-15 120 Z" fill="url(#steel)" stroke="#1a130b" stroke-width="5"/>
    <path d="M0 -360 L0 118" stroke="#5b6672" stroke-width="4"/>
    <path d="M-86 112 Q0 142 86 112 L92 134 Q0 170 -92 134 Z" fill="url(#gold)" stroke="#241606" stroke-width="5"/>
    <circle cx="-92" cy="122" r="15" fill="url(#gold)" stroke="#241606" stroke-width="5"/>
    <circle cx="92" cy="122" r="15" fill="url(#gold)" stroke="#241606" stroke-width="5"/>
    <rect x="-14" y="150" width="28" height="96" rx="8" fill="#4a1f16" stroke="#1a0c06" stroke-width="5"/>
    <path d="M-14 170 L14 182 M-14 192 L14 204 M-14 214 L14 226" stroke="#c9973a" stroke-width="5"/>
    <circle cx="0" cy="264" r="25" fill="url(#gold)" stroke="#241606" stroke-width="5"/>
    <circle cx="0" cy="264" r="10" fill="#8f1f1f" stroke="#3a0b0b" stroke-width="3"/>
  </g>`;
const leaf = 'M0 0 Q22 -26 58 -22 Q44 10 0 0 Z';
const laurel = side => {
  let s = '';
  for (let i = 0; i < 8; i++) {
    const a = (118 - i * 17) * Math.PI / 180, x = 205 * Math.cos(a), y = 212 * Math.sin(a);
    const turn = 90 - (118 - i * 17);
    s += `<g transform="translate(${x} ${y}) rotate(${-turn - 62})"><path d="${leaf}" fill="url(#gold)" stroke="#3b2608" stroke-width="3.5"/></g>`;
    s += `<g transform="translate(${x} ${y}) rotate(${-turn - 128})"><path d="${leaf}" fill="url(#goldDark)" stroke="#3b2608" stroke-width="3.5"/></g>`;
  }
  return `<g transform="scale(${side} 1)">${s}</g>`;
};
const gem = (x, y, r, a, b) => `<g transform="translate(${x} ${y})"><ellipse rx="${r + 5}" ry="${r + 5}" fill="#3b2608"/><ellipse rx="${r}" ry="${r}" fill="${a}"/><path d="M${-r * .6} ${-r * .1} Q${-r * .4} ${-r * .75} ${r * .25} ${-r * .65}" stroke="${b}" stroke-width="${r * .28}" fill="none" stroke-linecap="round"/></g>`;
const shield = k => `M0 ${-190 * k} C${70 * k} ${-168 * k} ${125 * k} ${-168 * k} ${168 * k} ${-186 * k} C${176 * k} ${-40 * k} ${168 * k} ${92 * k} 0 ${204 * k} C${-168 * k} ${92 * k} ${-176 * k} ${-40 * k} ${-168 * k} ${-186 * k} C${-125 * k} ${-168 * k} ${-70 * k} ${-168 * k} 0 ${-190 * k} Z`;
const crown = `
  <path d="M-168 92 L-196 -48 L-116 18 L-88 -92 L-34 6 L0 -132 L34 6 L88 -92 L116 18 L196 -48 L168 92 Z" fill="url(#gold)" stroke="#2c1a06" stroke-width="8" stroke-linejoin="round"/>
  <path d="M-150 70 L-170 -8 L-108 44 L-84 -40 L-36 40 L0 -78 L36 40 L84 -40 L108 44 L170 -8 L150 70 Z" fill="url(#goldDark)" opacity=".55"/>
  <path d="M-176 84 Q0 122 176 84 L170 140 Q0 180 -170 140 Z" fill="url(#gold)" stroke="#2c1a06" stroke-width="8" stroke-linejoin="round"/>
  <path d="M-168 98 Q0 136 168 98" stroke="#fff0b8" stroke-width="5" fill="none" opacity=".8"/>
  ${gem(0, 138, 17, '#a51d22', '#ffb3a8')}${gem(-72, 131, 12, '#1d4fa3', '#b8d6ff')}${gem(72, 131, 12, '#1d4fa3', '#b8d6ff')}${gem(-132, 119, 9, '#a51d22', '#ffb3a8')}${gem(132, 119, 9, '#a51d22', '#ffb3a8')}
  ${[[-196, -58, 14], [-88, -104, 15], [0, -148, 19], [88, -104, 15], [196, -58, 14]].map(([x, y, r]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="url(#pearl)" stroke="#2c1a06" stroke-width="6"/>`).join('')}`;
const title = (text, y, size, spacing = 0) => `
  <g font-family="Title" font-size="${size}" text-anchor="middle" letter-spacing="${spacing}">
    <text x="${W / 2}" y="${y + 9}" stroke="#000" stroke-opacity=".5" stroke-width="30" stroke-linejoin="round" filter="url(#soft)">${text}</text>
    <text x="${W / 2}" y="${y}" stroke="#1d1006" stroke-width="22" stroke-linejoin="round">${text}</text>
    <text x="${W / 2}" y="${y}" stroke="#a87525" stroke-width="9" stroke-linejoin="round">${text}</text>
    <text x="${W / 2}" y="${y}" fill="url(#letters)">${text}</text>
  </g>`;

const html = `<!doctype html><style>@font-face{font-family:Title;src:url(${data('assets/fonts/pirata-one.ttf', 'font/ttf')})}body{margin:0}</style>
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${CUT.width}" height="${CUT.height}" viewBox="${CUT.x} ${CUT.y} ${CUT.width} ${CUT.height}">
<defs>
  <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a6"/><stop offset=".35" stop-color="#e2ae45"/><stop offset=".62" stop-color="#a8711f"/><stop offset=".8" stop-color="#d9a441"/><stop offset="1" stop-color="#7a4c10"/></linearGradient>
  <linearGradient id="goldDark" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9822b"/><stop offset="1" stop-color="#5a370c"/></linearGradient>
  <linearGradient id="letters" gradientUnits="objectBoundingBox" x1="0" y1=".12" x2="0" y2=".92"><stop offset="0" stop-color="#fff6d2"/><stop offset=".45" stop-color="#f6d483"/><stop offset=".56" stop-color="#d99b37"/><stop offset="1" stop-color="#f2cc75"/></linearGradient>
  <linearGradient id="steel" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#f3f7fa"/><stop offset=".5" stop-color="#aab6c1"/><stop offset=".52" stop-color="#7c8894"/><stop offset="1" stop-color="#cfd8df"/></linearGradient>
  <radialGradient id="field" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#2f5196"/><stop offset=".55" stop-color="#1a2f63"/><stop offset="1" stop-color="#0b1531"/></radialGradient>
  <radialGradient id="pearl" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fffdf0"/><stop offset=".5" stop-color="#f0cf85"/><stop offset="1" stop-color="#8f6018"/></radialGradient>
  <filter id="soft" x="-20%" y="-40%" width="140%" height="180%"><feGaussianBlur stdDeviation="12"/></filter>
  <filter id="drop" x="-20%" y="-20%" width="140%" height="150%"><feDropShadow dx="0" dy="10" stdDeviation="12" flood-color="#000" flood-opacity=".6"/></filter>
  <filter id="ravenLight" x="-10%" y="-10%" width="120%" height="120%"><feColorMatrix values="1.45 .1 0 0 .05  .1 1.3 0 0 .03  0 .1 1.1 0 0  0 0 0 1 0"/><feDropShadow dx="0" dy="6" stdDeviation="5" flood-color="#000" flood-opacity=".7"/></filter>
  <clipPath id="clip"><path d="${shield(0.86)}"/></clipPath>
</defs>
<g filter="url(#drop)">
  <g transform="translate(${W / 2} 372)">
    <g transform="rotate(48) scale(.9)">${sword}</g><g transform="rotate(-48) scale(.9)">${sword}</g>
    ${laurel(1)}${laurel(-1)}
    <path d="${shield(1)}" fill="url(#gold)" stroke="#241606" stroke-width="9"/>
    <path d="${shield(0.9)}" fill="#2c1a06"/>
    <path d="${shield(0.86)}" fill="url(#field)"/>
    <g clip-path="url(#clip)" opacity=".16" stroke="#cfe0ff" stroke-width="3" fill="none">
      ${Array.from({ length: 13 }, (_, i) => `<path d="M${-260 + i * 44} -220 L${-40 + i * 44} 240 M${260 - i * 44} -220 L${40 - i * 44} 240"/>`).join('')}
    </g>
    <path d="${shield(0.8)}" fill="none" stroke="#c9973a" stroke-width="3" opacity=".9"/>
    <image href="${data('assets/raven_crown/interface/raven.png', 'image/png')}" x="-118" y="-100" width="222" height="222" filter="url(#ravenLight)"/>
  </g>
  <g transform="translate(${W / 2} 150) scale(.7)">${crown}</g>
</g>
${title('Warlords', 706, 212, 2)}
${title('of the Last Crown', 842, 118, 2)}
</svg>`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: CUT.width, height: CUT.height }, deviceScaleFactor: 1 });
  await page.setContent(html);
  await page.evaluate(() => Promise.all([document.fonts.load('40px Title'), ...[...document.images].map(i => i.decode())]).then(() => document.fonts.ready));
  await page.waitForTimeout(200);
  await page.screenshot({ path: out, omitBackground: true });
  await browser.close();
  console.log(out, fs.statSync(out).size);
})();
