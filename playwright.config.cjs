const { defineConfig, devices } = require('@playwright/test');
module.exports = defineConfig({
  testDir: './tests/web', testIgnore: ['profile-smoke.spec.cjs', 'city-portrait.spec.cjs'], timeout: 30000,
  outputDir: './test-results/standard',
  use: { baseURL: 'http://127.0.0.1:4179', headless: true },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
    { name: 'webkit', use: { ...devices['Desktop Safari'] } },
  ],
  webServer: { command: 'node tests/web/server.cjs', url: 'http://127.0.0.1:4179/game/', reuseExistingServer: false },
});
