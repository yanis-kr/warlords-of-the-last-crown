const { defineConfig, devices } = require('@playwright/test');

const projects = [
  ['phone-compact-chromium', devices['Pixel 7'], 320, 568],
  ['phone-portrait-webkit', devices['iPhone 13'], 390, 844],
  ['phone-landscape-webkit', devices['iPhone 13 landscape'], 844, 390],
  ['tablet-webkit', devices['iPad Pro 11'], 768, 1024],
  ['desktop-chromium', devices['Desktop Chrome'], 1280, 720],
].map(([name, device, width, height]) => ({
  name,
  use: {
    ...device,
    viewport: { width, height },
    screen: { width, height },
    browserName: name.endsWith('chromium') ? 'chromium' : 'webkit',
  },
}));

const remote = process.env.WARLORDS_WEB_URL;
const baseURL = remote
  ? new URL(remote.endsWith('/') ? remote : `${remote}/`).href
  : 'http://127.0.0.1:4179/game/';
if (remote && !/^[0-9a-f]{40}$/i.test(process.env.WARLORDS_EXPECTED_SHA || '')) {
  throw new Error('Set WARLORDS_EXPECTED_SHA to the full deployed commit when testing WARLORDS_WEB_URL.');
}

module.exports = defineConfig({
  testDir: './tests/web',
  testMatch: 'profile-map-acceptance.spec.cjs',
  timeout: 120000,
  workers: 1,
  outputDir: './test-results/map-profiles',
  use: { baseURL, headless: true, screenshot: 'only-on-failure', trace: 'retain-on-failure' },
  projects,
  webServer: remote ? undefined : {
    command: 'node tests/web/server.cjs',
    url: 'http://127.0.0.1:4179/game/',
    reuseExistingServer: false,
  },
});
