const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

test('@extended @settlement visiting hero tabs preserve keyboard focus when switching', async ({ page, request }, testInfo) => {
  const fixture = path.resolve(__dirname, '../../build/test-fixtures/settlement-heroes.save');
  expect(fs.existsSync(fixture), `Generate ${fixture} before Playwright`).toBeTruthy();
  const failedRequests = [];
  page.on('response', response => { if (response.status() >= 400) failedRequests.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => failedRequests.push(`${request.failure()?.errorText} ${request.url()}`));
  const { frame, errors } = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo,
  });
  const map = frame.getByRole('region', { name: 'Adventure map' });
  const city = map.getByRole('button', { name: 'Human Capital', exact: true });
  await city.focus();
  await city.press('Enter');
  const mira = map.getByRole('button', { name: 'Mira', exact: true });
  const rowan = map.getByRole('button', { name: 'Rowan', exact: true });
  await mira.focus();
  await mira.press('Enter');
  await expect(mira).toHaveAttribute('aria-pressed', 'true');
  await expect(mira).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(rowan).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(rowan).toHaveAttribute('aria-pressed', 'true');
  await expect(rowan).toBeFocused();
  await page.keyboard.press('Shift+Tab');
  await expect(mira).toBeFocused();
  await page.keyboard.press('Enter');
  await expect(mira).toHaveAttribute('aria-pressed', 'true');
  await expect(mira).toBeFocused();
  await expect(map.getByRole('button', { name: 'Rowan', exact: true })).toHaveAttribute('aria-pressed', 'false');
  await page.screenshot({ path: testInfo.outputPath('settlement-hero-tabs.png') });
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});
