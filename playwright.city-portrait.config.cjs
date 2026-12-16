const { defineConfig, devices } = require('@playwright/test');
module.exports = defineConfig({
  testDir: './tests/web', testMatch: 'city-portrait.spec.cjs', timeout: 90000, workers: 1,
  outputDir: './test-results/city-portrait',
  use: { ...devices['iPhone 13'], browserName: 'webkit', baseURL: 'http://127.0.0.1:4179', headless: true, screenshot: 'only-on-failure' },
  webServer: { command: 'node tests/web/server.cjs', url: 'http://127.0.0.1:4179/game/', reuseExistingServer: false },
});

