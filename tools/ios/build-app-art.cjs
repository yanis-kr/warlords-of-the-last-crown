// Resize the approved #787 artwork, preserving the entire crown and text-free valley.
// Pass the directory containing iOS-App-Icon.png and launch@2x.png from the linked art package.
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

async function build(source) {
  if (!source) throw new Error('Usage: node tools/ios/build-app-art.cjs <approved-art-directory>');
  const output = path.resolve(__dirname, '../../platform/ios');
  const browser = await chromium.launch(process.env.CHROME_CHANNEL ? { channel: process.env.CHROME_CHANNEL } : {});
  try {
    const page = await browser.newPage({ viewport: { width: 1024, height: 1024 } });
    const original = fs.readFileSync(path.join(source, 'iOS-App-Icon.png'));
    await page.setContent('<style>body{margin:0}</style><img width="1024" height="1024" src="data:image/png;base64,' + original.toString('base64') + '">');
    await page.evaluate(async () => {
      const image = document.images[0];
      await image.decode();
      if (image.naturalWidth !== image.naturalHeight || image.naturalWidth < 1024) throw new Error('Expected a square crown master');
    });
    await page.screenshot({ path: path.join(output, 'app-icon.png') });
    fs.copyFileSync(path.join(source, 'launch@2x.png'), path.join(output, 'launch.png'));
  } finally {
    await browser.close();
  }
}

build(process.argv[2]).catch(error => {
  console.error(error);
  process.exitCode = 1;
});
