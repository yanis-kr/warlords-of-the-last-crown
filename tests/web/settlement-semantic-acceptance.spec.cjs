const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { screenText, seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

test('@extended @settlement visited settlement Recruit All preview, cancel and commit preserve visible values', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('response', response => { if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => errors.push(`${request.failure()?.errorText} ${request.url()}`));
  const remote = process.env.WARLORDS_WEB_URL;
  if (remote) {
    const manifest = await request.get(new URL('version.json', remote.endsWith('/') ? remote : `${remote}/`).href);
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else await request.get('/deploy');
  await page.goto(remote || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  const box = await canvas.boundingBox();
  const click = (x, y) => page.mouse.click(box.x + x, box.y + y);
  const screenAt = (x, y, width, height) => screenText(page, { x: box.x + x, y: box.y + y, width, height });
  // The existing landscape startup controls are canvas-only.
  await click(422, 165);
  await expect.poll(() => screenAt(325, 139, 196, 22)).toBeGreaterThan(160);
  await click(422, 146);
  await expect.poll(() => screenAt(428, 264, 165, 50), { timeout: 15000 }).toBeGreaterThan(80);
  await click(510, 289);
  const map = frame.getByRole('region', { name: 'Adventure map' });
  async function activate(name) {
    const control = map.getByRole('button', { name, exact: true });
    await expect(control).toBeEnabled();
    await control.focus();
    await control.press('Enter');
  }
  await activate('Human Capital');
  const details = map.getByRole('region', { name: 'Settlement details' });
  await expect(details).toContainText('Garrison · 10 / 30');
  await expect(details).toContainText('Visiting army · 24 / 60');
  await activate('Open recruitment');
  await expect(details).toContainText('Available · 12 / 32');
  await expect(details).toContainText('Treasury · 400 gold');
  await activate('Recruit All for Garrison');
  await expect(details).toContainText('Destination · Garrison');
  await expect(details).toContainText('Spearmen · Selected 12');
  await expect(details).toContainText('Recruit 12 · Cost 120 gold · Gold remaining 280');
  await page.screenshot({ path: testInfo.outputPath('recruit-all-preview.png') });
  await activate('Cancel');
  await expect(details).toContainText('Garrison · 10 / 30');
  await expect(details).toContainText('Available · 12 / 32');
  await expect(details).toContainText('Treasury · 400 gold');
  await activate('Recruit All for Garrison');
  await activate('Confirm Recruit All');
  await expect(details).toContainText('Garrison · 22 / 30');
  await expect(details).toContainText('Available · 0 / 32');
  await expect(details).toContainText('Treasury · 280 gold');
  await page.screenshot({ path: testInfo.outputPath('recruit-all-committed.png') });
  expect(errors).toEqual([]);
});

for (const commitRemote of [false, true]) test(`@extended @settlement remote settlement ${commitRemote ? 'commits garrison recruitment' : 'dismissal reopens when the army returns'}`, async ({ page, request }, testInfo) => {
  const fixture = path.resolve(__dirname, '../../build/test-fixtures/gate-target-known.save');
  expect(fs.existsSync(fixture), `Generate ${fixture} before Playwright`).toBeTruthy();
  const failedRequests = [];
  page.on('response', response => { if (response.status() >= 400) failedRequests.push(`${response.status()} ${response.url()}`); });
  page.on('requestfailed', request => failedRequests.push(`${request.failure()?.errorText} ${request.url()}`));
  const { frame, errors } = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo,
  });
  const map = frame.getByRole('region', { name: 'Adventure map' });
  async function activate(name) {
    const control = map.getByRole('button', { name, exact: true });
    await expect(control).toBeEnabled();
    await control.focus();
    await control.press('Enter');
  }
  await activate('Human Capital');
  const details = map.getByRole('region', { name: 'Settlement details' });
  await expect(details).toContainText('Visiting army · none');
  await expect(map.getByRole('button', { name: 'Confirm transfer', exact: true })).toBeDisabled();
  await activate('Open recruitment');
  await expect(map.getByRole('button', { name: 'Recruit All for Visiting Army', exact: true })).toHaveCount(0);
  await expect(details).toContainText('Available · 12 / 32');
  await expect(details).toContainText('Treasury · 400 gold');
  await activate('Recruit All for Garrison');
  await expect(details).toContainText('Spearmen · Selected 12');
  await expect(details).toContainText('Recruit 12 · Cost 120 gold · Gold remaining 280');
  await activate('Cancel');
  await expect(details).toContainText('Garrison · 10 / 30');
  await expect(details).toContainText('Available · 12 / 32');
  await expect(details).toContainText('Treasury · 400 gold');
  if (commitRemote) {
    await activate('Recruit All for Garrison');
    await activate('Confirm Recruit All');
    await expect(details).toContainText('Garrison · 22 / 30');
    await expect(details).toContainText('Available · 0 / 32');
    await expect(details).toContainText('Treasury · 280 gold');
    await page.screenshot({ path: testInfo.outputPath('remote-recruit-all-committed.png') });
    expect(errors).toEqual([]);
    expect(failedRequests).toEqual([]);
    return;
  }
  await activate('Dismiss available actions');
  await expect(map.getByRole('button', { name: 'Dismiss available actions', exact: true })).toBeDisabled();
  await activate('Back');
  const names = await map.getByRole('button').allTextContents();
  const hero = names.find(name => / · \d+(?: !)?$/.test(name));
  expect(hero).toBeTruthy();
  await activate(hero);
  await activate('Move West');
  await activate('Human Capital');
  await expect(details).toContainText('Visiting army · 24 / 60');
  await expect(details).toContainText('Visiting army recruitment');
  await expect(map.getByRole('button', { name: 'Dismiss available actions', exact: true })).toBeEnabled();
  await page.screenshot({ path: testInfo.outputPath('returning-visitor-opportunity.png') });
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('@extended @settlement duplicate Confirm Recruit All activations commit exactly once and conserve troops and gold', async ({ page, request }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  const remote = process.env.WARLORDS_WEB_URL;
  if (remote) {
    const manifest = await request.get(new URL('version.json', remote.endsWith('/') ? remote : `${remote}/`).href);
    expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
  } else await request.get('/deploy');
  await page.goto(remote || '/game/');
  const frame = page.frameLocator('iframe[title="Game"]');
  const canvas = frame.locator('#canvas');
  await expect(canvas).toBeVisible();
  await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
  const box = await canvas.boundingBox();
  const click = (x, y) => page.mouse.click(box.x + x, box.y + y);
  const screenAt = (x, y, width, height) => screenText(page, { x: box.x + x, y: box.y + y, width, height });
  await click(422, 165);
  await expect.poll(() => screenAt(325, 139, 196, 22)).toBeGreaterThan(160);
  await click(422, 146);
  await expect.poll(() => screenAt(428, 264, 165, 50), { timeout: 15000 }).toBeGreaterThan(80);
  await click(510, 289);
  const map = frame.getByRole('region', { name: 'Adventure map' });
  async function activate(name) {
    const control = map.getByRole('button', { name, exact: true });
    await expect(control).toBeEnabled();
    await control.focus();
    await control.press('Enter');
  }
  await activate('Human Capital');
  const details = map.getByRole('region', { name: 'Settlement details' });
  await expect(details).toContainText('Garrison · 10 / 30');
  await activate('Open recruitment');
  await expect(details).toContainText('Available · 12 / 32');
  await expect(details).toContainText('Treasury · 400 gold');
  await activate('Recruit All for Garrison');
  const confirm = map.getByRole('button', { name: 'Confirm Recruit All', exact: true });
  await expect(confirm).toBeEnabled();
  await confirm.focus();
  // Two activations in the same instant must still be one command.
  await page.keyboard.press('Enter');
  await page.keyboard.press('Enter');
  await expect(details).toContainText('Garrison · 22 / 30');
  await expect(details).toContainText('Available · 0 / 32');
  await expect(details).toContainText('Treasury · 280 gold');
  // A late repeat after the commit is a no-op: troops (10 + 12 = 22) and gold (400 - 120 = 280) are conserved.
  await page.waitForTimeout(500);
  await page.keyboard.press('Enter');
  await page.waitForTimeout(300);
  await expect(details).toContainText('Garrison · 22 / 30');
  await expect(details).toContainText('Treasury · 280 gold');
  await page.screenshot({ path: testInfo.outputPath('recruit-all-duplicate-activation.png') });
  expect(errors).toEqual([]);
});
