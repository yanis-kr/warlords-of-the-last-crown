const fs = require('node:fs');
const path = require('node:path');
const { chromium, request } = require('@playwright/test');
const { seedAndResumeRouteConsent } = require('../web/helpers/campaign-fixture.cjs');

async function main() {
  const [fixturePath, outputDirectory] = process.argv.slice(2);
  const expectedSha = process.env.WARLORDS_EXPECTED_SHA;
  if (!fixturePath || !outputDirectory || !/^[0-9a-f]{40}$/i.test(expectedSha || '')) {
    throw new Error('Usage: set WARLORDS_WEB_URL and WARLORDS_EXPECTED_SHA, then pass <fixture.save> <output-directory>');
  }
  fs.mkdirSync(outputDirectory, { recursive: true });
  const absoluteOutput = path.resolve(outputDirectory);
  const helperDirectory = path.join(absoluteOutput, '.helper-output');
  fs.mkdirSync(helperDirectory, { recursive: true });
  const testInfo = { outputPath: name => path.join(helperDirectory, name) };
  const buildLabel = expectedSha.slice(0, 7);
  const screenshots = [
    `deployed-${buildLabel}-chromium-844x390.png`,
    `deployed-${buildLabel}-chromium-390x844.png`,
    `deployed-${buildLabel}-chromium-1280x720.png`,
  ];
  const fixtureBytes = [...fs.readFileSync(fixturePath)];
  const browser = await chromium.launch({ headless: true });
  const api = await request.newContext();
  const page = await browser.newPage({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 1 });
  const errors = [];
  const failures = [];
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('pageerror', error => errors.push(error.message));
  page.on('requestfailed', item => failures.push(`${item.method()} ${item.url()}: ${item.failure()?.errorText}`));
  page.on('response', response => {
    if (response.status() >= 400) failures.push(`HTTP ${response.status()} ${response.url()}`);
  });
  try {
    const result = await seedAndResumeRouteConsent(page, {
      request: api,
      fixtureBytes,
      testInfo,
    });
    errors.push(...result.errors);
    await page.mouse.move(840, 380);
    await page.waitForTimeout(4000);
    await page.screenshot({ path: path.join(absoluteOutput, screenshots[0]) });
    await page.setViewportSize({ width: 390, height: 844 });
    await page.waitForTimeout(1000);
    await page.screenshot({ path: path.join(absoluteOutput, screenshots[1]) });
    await page.setViewportSize({ width: 1280, height: 720 });
    await page.waitForTimeout(1000);
    await page.screenshot({ path: path.join(absoluteOutput, screenshots[2]) });
    const report = {
      expectedSha,
      errors,
      failures,
      screenshots,
    };
    process.stdout.write(`${JSON.stringify(report, null, 2)}\n`);
    if (errors.length || failures.length) process.exitCode = 1;
  } finally {
    fs.rmSync(helperDirectory, { recursive: true, force: true });
    await api.dispose();
    await browser.close();
  }
}

main().catch(error => {
  process.stderr.write(`${error.stack || error}\n`);
  process.exitCode = 1;
});
