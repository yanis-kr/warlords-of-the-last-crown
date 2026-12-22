// Product acceptance suite (v0.11): iPhone portrait only, emulated WebKit at the two TAD sizes.
// Run separately from routine CI: `npm run test:acceptance` (see docs/product-acceptance.md).
// No retries anywhere: an ignored tap or a failed assertion is a defect, never flakiness to hide.
// Set WARLORDS_WEB_URL + WARLORDS_EXPECTED_SHA to run against the deployed build.
const { defineConfig, devices } = require('@playwright/test');
const remoteURL = process.env.WARLORDS_WEB_URL;
const local = `http://127.0.0.1:${process.env.WARLORDS_TEST_PORT || 4179}`; // another worktree may hold the default port
if (remoteURL && !/^[0-9a-f]{40}$/i.test(process.env.WARLORDS_EXPECTED_SHA || '')) {
  throw new Error('Set WARLORDS_EXPECTED_SHA to the full deployed commit when testing WARLORDS_WEB_URL.');
}
const rootURL = remoteURL ? new URL(remoteURL.endsWith('/') ? remoteURL : `${remoteURL}/`).href : `${local}/`;
const gameURL = remoteURL ? rootURL : `${local}/game/`;
const phone = (name, width, height) => ({ ...devices[name], browserName: 'webkit', baseURL: gameURL, viewport: { width, height } });
module.exports = defineConfig({
  testDir: './tests/web/acceptance',
  outputDir: './test-results/acceptance-raw',
  timeout: 300000,
  expect: { timeout: 10000 },
  retries: 0,
  fullyParallel: true,
  workers: process.env.PW_WORKERS ? Number(process.env.PW_WORKERS) : 2,
  reporter: [['list'], ['json', { outputFile: 'test-results/acceptance/results.json' }]],
  use: { headless: true, screenshot: 'off', trace: 'off', video: 'off' },
  projects: [
    // v0.13 primary profile: iPhone 14, 390x844 (Extra Small, Human vs AI Orc). Run with --project=iphone14-390x844.
    { name: 'iphone14-390x844', use: phone('iPhone 14', 390, 844) },
    { name: 'small-375x667', use: phone('iPhone SE', 375, 667) },
    { name: 'large-430x932', use: phone('iPhone 14 Pro Max', 430, 932) },
  ],
  webServer: remoteURL ? undefined : { command: 'node tests/web/server.cjs', url: `${local}/game/`, reuseExistingServer: !process.env.CI },
});
