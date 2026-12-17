const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

const fixturePath = path.resolve(__dirname, '../../build/test-fixtures/route-consent.save');
const directions = [
  'Move North', 'Move North East', 'Move East', 'Move South East',
  'Move South', 'Move South West', 'Move West', 'Move North West',
];
const actionNames = new Set([
  'Done', 'Clear', 'Move to Today’s Stop', 'Move', 'Attack', 'Cancel',
  'Approach and attack', 'Continue attack', 'Cancel attack order',
  'Continue offer approach', 'Cancel offer approach', 'Hero and army details',
  'Manage settlement', 'Artifacts 0', 'Wait', 'Next hero', 'Next settlement',
]);

test.use({ viewport: { width: 844, height: 390 } });
test.setTimeout(90000);

async function activateByKeyboard(locator) {
  await locator.focus();
  await locator.press('Enter');
}

async function changedPixels(page, first, second, clip = null) {
  return page.evaluate(async ([firstUrl, secondUrl, clip]) => {
    const images = await Promise.all([firstUrl, secondUrl].map(async source => {
      const image = new Image();
      image.src = source;
      await image.decode();
      return image;
    }));
    const x = clip?.x ?? 0, y = clip?.y ?? 0;
    const width = clip?.width ?? Math.min(images[0].width, images[1].width);
    const height = clip?.height ?? Math.min(images[0].height, images[1].height);
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    const pixels = images.map(image => {
      context.drawImage(image, x, y, width, height, 0, 0, width, height);
      return context.getImageData(0, 0, width, height).data;
    });
    let changed = 0;
    for (let index = 0; index < pixels[0].length; index += 4) {
      const delta = Math.abs(pixels[0][index] - pixels[1][index])
        + Math.abs(pixels[0][index + 1] - pixels[1][index + 1])
        + Math.abs(pixels[0][index + 2] - pixels[1][index + 2]);
      if (delta > 60) changed++;
    }
    return changed;
  }, [
    `data:image/png;base64,${first.toString('base64')}`,
    `data:image/png;base64,${second.toString('base64')}`,
    clip,
  ]);
}

test('adventure semantic controls and known-target consent preserve visible disclosure', async ({ page, request }, testInfo) => {
  expect(fs.existsSync(fixturePath), `Generate ${fixturePath} before Playwright`).toBeTruthy();
  const fixtureBytes = [...fs.readFileSync(fixturePath)];
  const { frame, errors } = await seedAndResumeRouteConsent(page, { request, fixtureBytes, testInfo });
  const region = frame.getByRole('region', { name: 'Adventure map' });
  const canvas = frame.locator('#canvas');
  await expect(region).toBeAttached();

  for (const name of directions) {
    await expect(region.getByRole('button', { name, exact: true })).toHaveCount(1);
  }
  const allNames = await region.getByRole('button').evaluateAll(buttons =>
    buttons.map(button => button.getAttribute('aria-label') || button.textContent || '').map(name => name.trim()));
  const heroName = allNames.find(name => / · \d+(?: !)?$/.test(name));
  expect(heroName, `Expected a visible hero card among: ${allNames.join(' | ')}`).toBeTruthy();
  const heroButton = region.getByRole('button', { name: heroName, exact: true });
  await expect(heroButton).toHaveAttribute('aria-pressed', 'false');
  const mapCrop = { x: 267, y: 67, width: 310, height: 310 };
  const mapBeforeHeroSelection = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('map-before-hero-selection.png', {
    body: mapBeforeHeroSelection,
    contentType: 'image/png',
  });
  await activateByKeyboard(heroButton);
  await expect(heroButton).toHaveAttribute('aria-pressed', 'true');
  const mapAfterHeroSelection = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('map-after-hero-selection.png', {
    body: mapAfterHeroSelection,
    contentType: 'image/png',
  });
  // This pixel diff documents visible map-focus feedback separately from the
  // semantic pressed state, which is the authoritative selected-hero signal.
  expect(await changedPixels(page, mapBeforeHeroSelection, mapAfterHeroSelection, mapCrop))
    .toBeGreaterThan(20);

  const settlementName = allNames.find(name =>
    !directions.includes(name) &&
    !/^Move (North|South|East|West)/.test(name) &&
    !/ · \d+(?: !)?$/.test(name) &&
    !actionNames.has(name));
  expect(settlementName, `Expected a visible settlement card among: ${allNames.join(' | ')}`).toBeTruthy();

  const settlement = region.getByRole('button', { name: settlementName, exact: true });
  const canvasBox = await canvas.boundingBox();
  expect(canvasBox).toBeTruthy();
  await activateByKeyboard(settlement);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(0);
  // The unified carousel stays available while the map controls are hidden.
  // The card stays available in the unified carousel while management is open.
  // `aria-current` is only exposed after returning to the map view.
  await expect(settlement).toBeAttached();
  await expect(region.getByRole('button', { name: 'Show on Map', exact: true })).toBeAttached();
  const managementShot = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('settlement-management.png', { body: managementShot, contentType: 'image/png' });

  // The map controls leave the semantic region while settlement management is open.
  // Return through the panel's visible Show on Map action, then verify focus restoration.
  const showOnMap = region.getByRole('button', { name: 'Show on Map', exact: true });
  await expect(showOnMap).toBeAttached();
  await activateByKeyboard(showOnMap);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toHaveCount(1);
  const restoredSettlement = region.getByRole('button', { name: settlementName, exact: true });
  await expect(restoredSettlement).toHaveAttribute('aria-current', 'location');
  const mapAfterReturn = await canvas.screenshot({ scale: 'css' });
  expect(await changedPixels(page, managementShot, mapAfterReturn)).toBeGreaterThan(100);

  const restoredHero = region.locator('button[aria-pressed="true"]');
  await expect(restoredHero).toHaveCount(1);
  await activateByKeyboard(restoredHero);
  await expect(restoredHero).toHaveAttribute('aria-pressed', 'true');
  await expect(restoredSettlement).not.toHaveAttribute('aria-current', 'location');

  // Canvas map tiles remain visual controls; tap the fixture's known target at
  // its measured center, then assert the accessible confirmation uses only the
  // known Poor-disclosure forecast and supports visible cancellation.
  const beforeTargetTap = await canvas.screenshot({ scale: 'css' });
  await page.mouse.click(canvasBox.x + 454, canvasBox.y + 177);
  const status = region.getByRole('status');
  await expect(status).toBeAttached({ timeout: 10000 });
  const disclosure = await status.innerText();
  expect(disclosure).toMatch(/Unknown|1–20|Expected contact/i);
  expect(disclosure.toLowerCase()).not.toContain('spearmen');
  await testInfo.attach('known-target-consent.png', {
    body: await canvas.screenshot({ scale: 'css' }),
    contentType: 'image/png',
  });

  const cancel = region.getByRole('button', { name: 'Cancel', exact: true });
  await expect(cancel).toBeEnabled();
  await activateByKeyboard(cancel);
  await expect(region.getByRole('status')).toHaveCount(0);
  const afterCancel = await canvas.screenshot({ scale: 'css' });
  expect(await changedPixels(page, beforeTargetTap, afterCancel, mapCrop)).toBeLessThan(250);

  await page.mouse.click(canvasBox.x + 454, canvasBox.y + 177);
  await expect(status).toBeAttached({ timeout: 10000 });
  const confirm = region.getByRole('button', { name: /^(Approach and attack|Attack)$/ });
  await expect(confirm).toBeEnabled();
  await activateByKeyboard(confirm);
  const afterConfirm = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('known-target-confirmed-outcome.png', { body: afterConfirm, contentType: 'image/png' });
  expect(await changedPixels(page, beforeTargetTap, afterConfirm, mapCrop)).toBeGreaterThan(20);
  expect(errors).toEqual([]);
});
