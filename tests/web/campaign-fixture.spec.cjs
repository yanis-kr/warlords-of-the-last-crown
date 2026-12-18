const { test, expect } = require('./helpers/test.cjs');
const fs = require('node:fs');
const path = require('node:path');
const { playerStatus, seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

const fixturePath = path.resolve(__dirname, '../../build/test-fixtures/route-consent.save');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

test('deterministic route fixture resumes through the ordinary Continue menu', async ({ page, request }, testInfo) => {
  expect(fs.existsSync(fixturePath), `Generate ${fixturePath} before Playwright`).toBeTruthy();
  const fixtureBytes = [...fs.readFileSync(fixturePath)];
  const { errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo });
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(160);
  expect(errors).toEqual([]);
});
