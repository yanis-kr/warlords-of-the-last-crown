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
    // The battle brought a level: that question opens by itself first (#726).
    await expect(frame.getByRole('button', {name: 'Decide Later', exact: true})).toBeVisible({timeout: 30000});
    await tap('Decide Later');
    await expect(frame.getByRole('button', {name: 'Collect Loot', exact: true})).toBeVisible();
    await page.screenshot({path: testInfo.outputPath('helm-battlefield.png')});
    await tap('Collect Loot');
  }
  // The relics are together: the player is asked, and only a yes begins the forging (#693).
  await expect(frame.getByRole('button', {name: 'Not Now', exact: true})).toBeVisible({timeout: 30000});
  await page.screenshot({path: testInfo.outputPath('xs-crown-question.png')});
  if (full) {
    await tap('Not Now');
    await expect(frame.getByRole('button', {name: 'Not Now', exact: true})).toHaveCount(0);
    await tap('Forge Crown');
    await expect(frame.getByRole('button', {name: 'Not Now', exact: true})).toBeVisible();
  }
  await tap('Forge Crown');
  await expect(frame.getByRole('button', {name: 'Not Now', exact: true})).toHaveCount(0);
  // Forging takes a day (#789): the other kingdom's day report opens with the warning, and its turn ends without an answer.
  const button = name => frame.getByRole('button', name instanceof RegExp ? {name} : {name, exact: true});
  const endTurn = async next => {
    await tap('End Turn');
    await expect(button('Continue playing').or(button(next))).toBeVisible({timeout: 30000});
    if (await button('Continue playing').count()) await tap('End Turn');
    await expect(button(next)).toBeVisible({timeout: 30000});
  };
  if (!full) {
    // The battle brought a level; its question opens once the Crown is settled (#726).
    await expect(button('Decide Later')).toBeVisible({timeout: 30000});
    await tap('Decide Later');
  }
  await endTurn('Ready');
  await tap('Ready');
  await expect(report).toContainText('is forging the Crown!', {timeout: 30000});
  await expect(button(/^Aldric holds /)).toHaveCount(1);
  await page.screenshot({path: testInfo.outputPath('xs-crown-warning.png')});
  await tap('Continue');
  await endTurn('Hero Histories');
  await frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  await expect(frame.getByRole('button', {name: 'Hero Histories', exact: true})).toBeVisible();
  await page.screenshot({path: testInfo.outputPath('xs-crown-ending.png')});
  expect(errors).toEqual([]);
});

test('@fast the city screen leads to the next city and to one on the world map', async ({page, request}, testInfo) => {
  test.setTimeout(180000);
  const {controlNames, tapControl} = require('./helpers/menu.cjs');
  const fixtureBytes = [...fs.readFileSync(path.join(path.dirname(fixturePath), 'two-cities.save'))];
  const {frame, errors} = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes, testInfo, finalViewport: {width: 390, height: 844}
  });
  const tap = name => tapControl(page, frame, name);
  const shown = async name => expect.poll(() => controlNames(frame)).toContain(`${name}, show it on the world map`);
  await tap('Aldric · 1');
  await tap('Enter City');
  await shown('Blue Capital');
  await page.screenshot({path: testInfo.outputPath('city-small-map.png')});
  await tap('Next city: Orange Capital');
  await shown('Orange Capital');
  await tap('Orange Capital, show it on the world map');
  const inWindow = await controlNames(frame);
  expect(inWindow, 'the large map blocks the city behind it').not.toContain('Next city: Blue Capital');
  expect(inWindow).toEqual(expect.arrayContaining(['Close', 'Blue Capital', 'Orange Capital, shown']));
  await page.screenshot({path: testInfo.outputPath('city-large-map.png')});
  await tap('Blue Capital');
  await shown('Blue Capital');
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

test('@fast a victory shows its score, takes a name and stays in the Hall of Fame after a reload', async ({page, request}, testInfo) => {
  test.setTimeout(180000);
  const { tapControl } = require('./helpers/menu.cjs');
  const fixtureBytes = [...fs.readFileSync(path.join(path.dirname(fixturePath), 'xs-won.save'))];
  const { errors } = await seedAndResumeRouteConsent(page, {
    request, fixtureBytes, testInfo, finalViewport: {width: 390, height: 844}, expectMap: false
  });
  const frame = page.frameLocator('iframe[title="Game"]');
  const tap = name => tapControl(page, frame, name);
  const shown = frame.locator('body');
  // (1,000 for the map + 18 days x 20 + 200 for one lost battle) x 1.5
  await expect(shown).toContainText('2,340', {timeout: 30000});
  await expect(shown).toContainText('Won on day 12');
  page.once('dialog', dialog => dialog.accept('Berta "the Bold"'));
  await tap('Change Name');
  await page.screenshot({path: testInfo.outputPath('victory-score.png')});
  await tap('Hall of Fame');
  await expect(shown).toContainText('Berta "the Bold"');
  await page.waitForTimeout(1500);  // the browser stores the file
  await page.reload();
  await expect(frame.locator('#status')).toBeHidden({timeout: 45000});
  await tap('Hall of Fame');
  await expect(shown).toContainText('Berta "the Bold"');
  await expect(shown).toContainText('2,340');
  await page.screenshot({path: testInfo.outputPath('hall-of-fame.png')});
  expect(errors).toEqual([]);
});
