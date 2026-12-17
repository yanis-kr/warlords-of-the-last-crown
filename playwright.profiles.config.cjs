const { defineConfig, devices } = require('@playwright/test');
const remote = process.env.WARLORDS_WEB_URL;
const baseURL = remote ? new URL(remote.endsWith('/') ? remote : `${remote}/`).href : 'http://127.0.0.1:4179/game/';
if (remote && !/^[0-9a-f]{40}$/i.test(process.env.WARLORDS_EXPECTED_SHA || '')) {
  throw new Error('Set WARLORDS_EXPECTED_SHA to the full deployed commit when testing WARLORDS_WEB_URL.');
}
module.exports = defineConfig({
  testDir: './tests/web', testMatch: 'profile-smoke.spec.cjs', timeout: 90000, workers: 1,
  outputDir: './test-results/profiles',
  use: { baseURL, headless: true, screenshot: 'only-on-failure', trace: 'retain-on-failure' },
  projects: [
    { name: 'iphone-portrait-webkit', use: { ...devices['iPhone 13'], browserName: 'webkit' } },
    { name: 'iphone-landscape-webkit', use: { ...devices['iPhone 13 landscape'], browserName: 'webkit' } },
    { name: 'ipad-webkit', use: { ...devices['iPad Pro 11'], browserName: 'webkit' } },
    { name: 'android-chromium', use: { ...devices['Pixel 7'], browserName: 'chromium' } },
    { name: 'desktop-chromium', use: { ...devices['Desktop Chrome'], browserName: 'chromium' } },
  ],
  webServer: remote ? undefined : { command: 'node tests/web/server.cjs', url: 'http://127.0.0.1:4179/game/', reuseExistingServer: false },
});
