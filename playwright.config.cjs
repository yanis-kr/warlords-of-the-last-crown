const { defineConfig, devices } = require('@playwright/test');
const remoteURL = process.env.WARLORDS_WEB_URL;
const baseURL = remoteURL
  ? new URL(remoteURL.endsWith('/') ? remoteURL : `${remoteURL}/`).href
  : 'http://127.0.0.1:4179';
if (remoteURL && !/^[0-9a-f]{40}$/i.test(process.env.WARLORDS_EXPECTED_SHA || '')) {
  throw new Error('Set WARLORDS_EXPECTED_SHA to the full deployed commit when testing WARLORDS_WEB_URL.');
}
module.exports = defineConfig({
  testDir: './tests/web', testIgnore: ['profile-smoke.spec.cjs', 'profile-map-acceptance.spec.cjs'], timeout: 30000,
  outputDir: './test-results/standard',
  use: { baseURL, headless: true, screenshot: 'only-on-failure', trace: 'retain-on-failure' },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
    { name: 'webkit', use: { ...devices['Desktop Safari'] } },
  ],
  webServer: remoteURL ? undefined : {
    command: 'node tests/web/server.cjs', url: 'http://127.0.0.1:4179/game/', reuseExistingServer: false,
  },
});
