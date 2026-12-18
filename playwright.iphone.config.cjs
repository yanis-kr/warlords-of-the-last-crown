// Fast iPhone-only suite: `npm run test:iphone`.
// - iphone-landscape: every web spec except the multi-device profile specs, run in parallel.
// - iphone-portrait: startup/safe-area smoke in portrait.
// - iphone-upgrade: service-worker migration specs; they toggle global state on the test
//   server (/deploy, /reset), so they run alone after the parallel projects finish.
// Set WARLORDS_WEB_URL + WARLORDS_EXPECTED_SHA to test a deployed build instead.
const { defineConfig, devices } = require('@playwright/test');
const remoteURL = process.env.WARLORDS_WEB_URL;
const local = 'http://127.0.0.1:4179';
if (remoteURL && !/^[0-9a-f]{40}$/i.test(process.env.WARLORDS_EXPECTED_SHA || '')) {
  throw new Error('Set WARLORDS_EXPECTED_SHA to the full deployed commit when testing WARLORDS_WEB_URL.');
}
const rootURL = remoteURL ? new URL(remoteURL.endsWith('/') ? remoteURL : `${remoteURL}/`).href : `${local}/`;
const gameURL = remoteURL ? rootURL : `${local}/game/`;
const iphone = name => ({ ...devices[name], browserName: 'webkit' });
const stateful = ['upgrade.spec.cjs'];
const profileOnly = ['profile-smoke.spec.cjs', 'profile-map-acceptance.spec.cjs'];

module.exports = defineConfig({
  testDir: './tests/web',
  outputDir: './test-results/iphone',
  timeout: 90000,
  expect: { timeout: 10000 },
  fullyParallel: true,
  workers: process.env.PW_WORKERS ? Number(process.env.PW_WORKERS) : 3,
  reporter: [['list']],
  use: { baseURL: rootURL, headless: true, screenshot: 'only-on-failure', trace: 'off', video: 'off' },
  projects: [
    { name: 'iphone-landscape', use: iphone('iPhone 13 landscape'), testIgnore: [...stateful, ...profileOnly] },
    { name: 'iphone-portrait', use: { ...iphone('iPhone 13'), baseURL: gameURL }, testMatch: 'profile-smoke.spec.cjs' },
    { name: 'iphone-upgrade', use: iphone('iPhone 13 landscape'), testMatch: stateful, fullyParallel: false,
      dependencies: ['iphone-landscape', 'iphone-portrait'] },
  ],
  webServer: remoteURL ? undefined : {
    command: 'node tests/web/server.cjs', url: `${local}/game/`, reuseExistingServer: !process.env.CI,
  },
});
