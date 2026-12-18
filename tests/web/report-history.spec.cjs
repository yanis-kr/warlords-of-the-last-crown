const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

test('@extended @reports retained battle history is readable and keeps focus when rounds expand', async ({ page, request }, testInfo) => {
  const fixture = path.resolve(__dirname, '../../build/test-fixtures/report-history.save');
  expect(fs.existsSync(fixture), `Generate ${fixture} before Playwright`).toBeTruthy();
  const failedRequests = [];
  page.on('response', response => { if (response.status() >= 400) failedRequests.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => failedRequests.push(`${request.failure()?.errorText} ${request.url()}`));
  const { frame, errors } = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo,
  });
  const map = frame.getByRole('region', { name: 'Adventure map' });
  // The status-bar Actions button is canvas-only in this landscape viewport; open the drawer by pointer.
  const box = await frame.locator('#canvas').boundingBox();
  await page.mouse.click(box.x + 730, box.y + 36);
  const messages = map.getByRole('button', { name: 'Messages', exact: true });
  await messages.focus();
  await messages.press('Enter');
  await expect(map.getByRole('button', { name: 'Back', exact: true })).toBeVisible();
  // Visible report text is exposed through the semantic status region.
  await expect(map.getByRole('status')).toContainText('Battle at');
  await expect(map.getByRole('status')).toContainText('Victory');
  const toggle = map.getByRole('button', { name: /^Battle rounds · Day \d+ · \d+, \d+$/ });
  await expect(toggle).toBeVisible();
  const name = await toggle.getAttribute('aria-label');
  await toggle.focus();
  await toggle.press('Enter');
  // Expanding rebuilds the mirror; the same control must keep keyboard focus and its accessible name.
  const same = map.getByRole('button', { name, exact: true });
  await expect(same).toBeFocused();
  await expect(map.getByRole('status')).toContainText('Round 1');
  await same.press('Enter');
  await expect(same).toBeFocused();
  await expect(map.getByRole('status')).not.toContainText('Round 1');
  await page.screenshot({ path: testInfo.outputPath('report-history.png') });
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});
