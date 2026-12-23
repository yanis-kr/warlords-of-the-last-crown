const { test, expect } = require('./helpers/test.cjs');
const fs = require('node:fs');
const path = require('node:path');
const { playerStatus, seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

const fixturePath = path.resolve(__dirname, '../../build/test-fixtures/route-consent.save');


test.setTimeout(90000);

test('deterministic route fixture resumes through the ordinary Continue menu', async ({ page, request }, testInfo) => {
  expect(fs.existsSync(fixturePath), `Generate ${fixturePath} before Playwright`).toBeTruthy();
  const fixtureBytes = [...fs.readFileSync(fixturePath)];
  const { errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo });
  await expect.poll(() => playerStatus(page)).toBeGreaterThan(160);
  expect(errors).toEqual([]);
});

for (const full of [false, true]) test(full
  ? '@fast XS full backpack leaves the Helm for Collect Loot'
  : '@fast XS last rival hero surrenders the Helm before Crown victory', async ({ page, request }, testInfo) => {
  test.setTimeout(180000);
  const { tapControl } = require('./helpers/menu.cjs');
  const fixtureBytes = [...fs.readFileSync(path.join(path.dirname(fixturePath), full ? 'xs-full.save' : 'xs-crown.save'))];
  const { errors } = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes, testInfo, finalViewport: {width: 390, height: 844}
  });
  const frame = page.frameLocator('iframe[title="Game"]');
  const tap = name => tapControl(page, frame, name);
  await tap('Aldric · 1');
  await tap('Show or hide the movement dial');
  await tap('Move East');
  await tap('Attack');
  const report = frame.getByRole('region', { name: 'Settlement details' });
  await expect(report).toContainText(full ? 'Use Collect Loot' : 'Helm of Sovereignty · +300 XP', {timeout: 30000});
  await expect(report).toContainText('Helm of Sovereignty');
  await page.screenshot({path: testInfo.outputPath(full ? 'helm-overflow.png' : 'helm-recovered.png')});
  await tap('Done');
  if (full) {
    await expect(frame.getByRole('button', {name: 'Collect Loot', exact: true})).toBeVisible();
    await page.screenshot({path: testInfo.outputPath('helm-battlefield.png')});
    await tap('Collect Loot');
  }
  await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  await expect(frame.getByRole('button', {name: 'Hero Histories', exact: true})).toBeVisible();
  await page.screenshot({path: testInfo.outputPath('xs-crown-ending.png')});
  expect(errors).toEqual([]);
});

test('@fast XS visit, dismiss and reopen Dragon Lair without moving', async ({page, request}, testInfo) => {
  test.setTimeout(180000);
  const {tapControl} = require('./helpers/menu.cjs');
  const fixtureBytes = [...fs.readFileSync(path.join(path.dirname(fixturePath), 'xs-dragon.save'))];
  const {frame, errors} = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes, testInfo, finalViewport: {width: 390, height: 844}
  });
  const tap = name => tapControl(page, frame, name);
  await tap('Aldric · 1');
  await tap('Show or hide the movement dial');
  await tap('Move East');
  const panel = frame.getByRole('region', {name: 'Settlement details'});
  await expect(panel).toContainText('Dragon Lair');
  await expect(panel).toContainText('Leadership');
  await tap('Done');
  await page.screenshot({path: testInfo.outputPath('lair-action.png')});
  await tap('Recruit Dragons');
  await expect(panel).toContainText('1000 gold each');
  await tap('Buy for Army');
  await expect(panel).toContainText('In army 1');
  await expect(panel).toContainText('Treasury · 200 gold');
  await expect(panel).toContainText('reserve is empty');
  await page.screenshot({path: testInfo.outputPath('lair-recruited.png')});
  expect(errors).toEqual([]);
});
