// Cross-platform acceptance (TAD v0.15): iPad WebKit, desktop Chromium and mobile Chromium, all emulated.
// The iPhone keeps its own suites (playwright.iphone.config.cjs, playwright.acceptance.config.cjs). No retries.
const { defineConfig, devices } = require('@playwright/test');
const base = require('./playwright.iphone.config.cjs');

const baseURL = base.projects[0].use.baseURL;
const ipad = name => ({ use: { ...devices[name], browserName: 'webkit', baseURL }, metadata: { rotates: true } });
const desktop = (width, height) => ({ use: { browserName: 'chromium', viewport: { width, height }, baseURL }, metadata: {} });

module.exports = defineConfig({
  testDir: './tests/web/platforms',
  outputDir: './test-results/platforms',
  timeout: 480000,
  expect: { timeout: 10000 },
  retries: 0,
  fullyParallel: true,
  workers: process.env.PW_WORKERS ? Number(process.env.PW_WORKERS) : 2,
  reporter: [['list']],
  use: { headless: true, screenshot: 'only-on-failure', trace: 'off', video: 'off' },
  projects: [
    { name: 'ipad-portrait', ...ipad('iPad (gen 11)') },
    { name: 'ipad-landscape', ...ipad('iPad (gen 11) landscape') },
    { name: 'desktop-chromium', ...desktop(1280, 720) },
    { name: 'desktop-chromium-large', ...desktop(1920, 1080) },
    // One pixel per point: without a GPU, Chromium needs minutes for the full resolution of a phone.
    { name: 'android-chromium', use: { ...devices['Pixel 7'], deviceScaleFactor: 1, browserName: 'chromium', baseURL }, metadata: {} },
    // The iPhone has its own suites; here it only plays the largest map.
    { name: 'iphone-maps', testMatch: 'maps.spec.cjs', use: { ...devices['iPhone 13'], browserName: 'webkit', baseURL }, metadata: {} },
  ],
  webServer: base.webServer,
});
