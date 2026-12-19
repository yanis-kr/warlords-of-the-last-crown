// Fast iPhone-only suite: `npm run test:iphone`.
// - iphone-portrait: every web spec except the size smoke, iPhone 13 portrait, run in parallel.
// - iphone-small / iphone-large: startup, safe-area and orientation smoke on iPhone SE and 14 Pro Max portrait.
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
const smokeOnly = ['profile-smoke.spec.cjs'];
// Landscape-calibrated canvas-coordinate specs awaiting a portrait port. Each is ported together with the
// redesign of the screen it exercises and removed from this list (tracked in #442; all must be gone before
// release, #449). Gameplay coverage in the meantime: the headless Godot suite and the specs that do run.
const awaitingPortraitPort = [
  'campaign-multiday', 'campaign-save', 'construction-cards', 'epic-a-followup-acceptance', 'fresh-start-semantic',
  'guided-lesson', 'report-history', 'semantic-adventure-acceptance', 'settlement-hero-tabs', 'settlement-semantic-acceptance',
].map(name => `${name}.spec.cjs`);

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
    // iPhone portrait is the only supported orientation (TAD v0.10 section 1).
    { name: 'iphone-portrait', use: { ...iphone('iPhone 13'), baseURL: gameURL }, testIgnore: [...stateful, ...smokeOnly, ...awaitingPortraitPort] },
    // Representative small and large iPhone portrait sizes (safe areas included by the device descriptors).
    { name: 'iphone-small', use: { ...iphone('iPhone SE'), baseURL: gameURL }, testMatch: smokeOnly },
    { name: 'iphone-large', use: { ...iphone('iPhone 14 Pro Max'), baseURL: gameURL }, testMatch: smokeOnly },
    { name: 'iphone-upgrade', use: iphone('iPhone 13'), testMatch: stateful, fullyParallel: false,
      dependencies: ['iphone-portrait', 'iphone-small', 'iphone-large'] },
  ],
  webServer: remoteURL ? undefined : {
    command: 'node tests/web/server.cjs', url: `${local}/game/`, reuseExistingServer: !process.env.CI,
  },
});
