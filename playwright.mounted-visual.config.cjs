// Pictures of the six Human hero identities for #765, on emulated device profiles (not physical devices).
// Needs build/web of this checkout and the saves from tests/fixtures/generate_mounted_identity_saves.gd.
// One profile at a time: three at once lose their WebGL context on a normal PC.
// Uses its own port and never a server that already runs: one from another worktree would serve another build.
process.env.WARLORDS_TEST_PORT ||= '48765';
const { defineConfig, devices } = require('@playwright/test');
const base = require('./playwright.iphone.config.cjs');
const { defaultBrowserType: _phone, ...iphone } = devices['iPhone 13'];
const { defaultBrowserType: _tablet, ...ipad } = devices['iPad (gen 11)'];
module.exports = defineConfig({
  testDir: './tests/web', testMatch: 'mounted-identity.visual.cjs',
  timeout: 900000, workers: 1, reporter: 'list', outputDir: './test-results/mounted-identity',
  use: { baseURL: base.projects[0].use.baseURL, headless: true, hasTouch: true },
  projects: [
    { name: 'iphone', use: { ...iphone, browserName: 'webkit', viewport: { width: 390, height: 844 } } },
    { name: 'ipad', use: { ...ipad, browserName: 'webkit' } },
    { name: 'desktop', use: { browserName: 'chromium', viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2, hasTouch: true } },
  ], webServer: base.webServer && { ...base.webServer, reuseExistingServer: false },
});
