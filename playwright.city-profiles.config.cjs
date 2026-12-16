const { defineConfig, devices } = require('@playwright/test');

// The city flow starts in landscape. Tablet and desktop contexts additionally
// capture resized viewports; the iPhone context stays in landscape.
// Run with the focused city-flow grep.
module.exports = defineConfig({
  testDir: './tests/web', testMatch: 'campaign-save.spec.cjs', timeout: 90000, workers: 1,
  outputDir: './test-results/city-profiles',
  use: { baseURL: 'http://127.0.0.1:4179', headless: true },
  projects: [
    { name: 'iphone-webkit', use: { ...devices['iPhone 13 landscape'], browserName: 'webkit' } },
    { name: 'ipad-webkit', use: { ...devices['iPad Pro 11'], browserName: 'webkit' } },
    { name: 'desktop-chromium', use: { ...devices['Desktop Chrome'], browserName: 'chromium' } },
  ],
  webServer: { command: 'node tests/web/server.cjs', url: 'http://127.0.0.1:4179/game/', reuseExistingServer: false },
});
