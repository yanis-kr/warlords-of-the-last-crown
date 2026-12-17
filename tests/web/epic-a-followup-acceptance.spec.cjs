const { test, expect } = require('@playwright/test');
const fs = require('node:fs');
const path = require('node:path');
const { seedAndResumeRouteConsent } = require('./helpers/campaign-fixture.cjs');

const routeFixturePath = path.resolve(__dirname, '../../build/test-fixtures/route-consent.save');
const fogVariantFixturePath = path.resolve(__dirname, '../../build/test-fixtures/route-consent-hidden-force.save');
const persistentFixturePath = path.resolve(__dirname, '../../build/test-fixtures/persistent-attack-day-stop.save');
const unchangedPersistentFixturePath = path.resolve(__dirname, '../../build/test-fixtures/persistent-attack-day-stop-unchanged.save');
const gateUnknownFixturePath = path.resolve(__dirname, '../../build/test-fixtures/gate-target-unknown.save');
const gateKnownFixturePath = path.resolve(__dirname, '../../build/test-fixtures/gate-target-known.save');
const gateMetadataPath = path.resolve(__dirname, '../../build/test-fixtures/gate-target-fixture.json');
const queueFixturePath = path.resolve(__dirname, '../../build/test-fixtures/queue-navigation.save');
const queueMetadataPath = path.resolve(__dirname, '../../build/test-fixtures/queue-navigation-fixture.json');
const directions = [
  'Move North', 'Move North East', 'Move East', 'Move South East',
  'Move South', 'Move South West', 'Move West', 'Move North West',
];
const viewport = { width: 844, height: 390 };
const mapCrop = { x: 267, y: 67, width: 310, height: 310 };

test.use({ viewport });
test.setTimeout(120000);

async function activate(locator) {
  await locator.focus();
  await locator.press('Enter');
}

async function openActionsDrawer(page, canvas, testInfo, artifactName) {
  const before = await canvas.screenshot({ scale: 'css' });
  const box = await canvas.boundingBox();
  expect(box).toBeTruthy();
  // The visible status-bar Actions button is at the top right in this fixed
  // 844x390 landscape acceptance viewport. Semantic proxies mirror only
  // controls that are already visible, so use the real canvas button first.
  await page.mouse.click(box.x + 730, box.y + 36);
  const after = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach(`${artifactName}-actions-drawer.png`, { body: after, contentType: 'image/png' });
  expect(await pixelDelta(page, before, after, { x: 568, y: 60, width: 268, height: 320 }))
    .toBeGreaterThan(50);
}

async function pixelDelta(page, first, second, clip) {
  return page.evaluate(async ([firstUrl, secondUrl, clip]) => {
    const images = await Promise.all([firstUrl, secondUrl].map(async source => {
      const image = new Image(); image.src = source; await image.decode(); return image;
    }));
    const canvas = document.createElement('canvas'); canvas.width = clip.width; canvas.height = clip.height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    const buffers = images.map(image => {
      context.clearRect(0, 0, clip.width, clip.height);
      context.drawImage(image, clip.x, clip.y, clip.width, clip.height, 0, 0, clip.width, clip.height);
      return context.getImageData(0, 0, clip.width, clip.height).data;
    });
    let changed = 0;
    for (let i = 0; i < buffers[0].length; i += 4) {
      const d = Math.abs(buffers[0][i] - buffers[1][i])
        + Math.abs(buffers[0][i + 1] - buffers[1][i + 1])
        + Math.abs(buffers[0][i + 2] - buffers[1][i + 2]);
      if (d > 60) changed++;
    }
    return changed;
  }, [
    `data:image/png;base64,${first.toString('base64')}`,
    `data:image/png;base64,${second.toString('base64')}`,
    clip,
  ]);
}

async function startFixture(page, request, testInfo, fixturePath) {
  expect(fs.existsSync(fixturePath), `Generate fixture ${fixturePath} before Playwright`).toBeTruthy();
  const failedRequests = [];
  page.on('requestfailed', failed => failedRequests.push(`${failed.method()} ${failed.url()}: ${failed.failure()?.errorText}`));
  page.on('response', response => {
    if (response.status() >= 400) failedRequests.push(`HTTP ${response.status()} ${response.url()}`);
  });
  const { frame, errors } = await seedAndResumeRouteConsent(page, {
    request,
    fixtureBytes: [...fs.readFileSync(fixturePath)],
    testInfo,
  });
  const region = frame.getByRole('region', { name: 'Adventure map' });
  const canvas = frame.locator('#canvas');
  await expect(region).toBeAttached();
  return { frame, region, canvas, errors, failedRequests };
}

async function selectFixtureHero(region) {
  for (const name of directions) {
    await expect(region.getByRole('button', { name, exact: true })).toHaveCount(1);
  }
  const labels = await region.getByRole('button').evaluateAll(buttons =>
    buttons.map(button => (button.getAttribute('aria-label') || button.textContent || '').trim()));
  const heroName = labels.find(name => / · \d+(?: !)?$/.test(name));
  expect(heroName, `Expected a hero card among ${labels.join(' | ')}`).toBeTruthy();
  const hero = region.getByRole('button', { name: heroName, exact: true });
  if (await hero.getAttribute('aria-pressed') === 'false') await activate(hero);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');
  return hero;
}

function tilePoint(tile, focus = { x: 7, y: 8 }) {
  // Selecting a hero focuses TerrainBoard on that tile. _default_cell_size()
  // then floors the centered 310px board span / FOCUS_SPAN (11), and _origin()
  // places the selected tile at the board center. This is the post-selection
  // state used by target taps in these browser scenarios.
  const cell = Math.floor(Math.min(mapCrop.width, mapCrop.height) / 11);
  return {
    x: mapCrop.x + mapCrop.width / 2 + (tile.x - focus.x) * cell,
    y: mapCrop.y + mapCrop.height / 2 + (tile.y - focus.y) * cell,
  };
}

test('route preview refresh and clear are visible on the map', async ({ page, request }, testInfo) => {
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, routeFixturePath);
  await selectFixtureHero(region);
  const before = await canvas.screenshot({ scale: 'css' });
  const canvasBox = await canvas.boundingBox();
  expect(canvasBox).toBeTruthy();
  const firstTile = tilePoint({ x: 10, y: 8 });
  await page.mouse.click(canvasBox.x + firstTile.x, canvasBox.y + firstTile.y);
  const tappedRoute = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('route-preview-after-visible-tile-tap.png', { body: tappedRoute, contentType: 'image/png' });
  expect(await pixelDelta(page, before, tappedRoute, mapCrop)).toBeGreaterThan(10);
  await expect(region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ })).toHaveCount(0);
  await openActionsDrawer(page, canvas, testInfo, 'route-preview');
  // Opening Actions must refresh semantic roles for controls that just became
  // visible; this assertion catches a stale mirror without a follow-up action.
  await expect(region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ })).toBeVisible();
  await expect(region.getByRole('status')).toContainText(/Tap again|Route to Day/);
  const firstRoute = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('route-preview-first-destination.png', { body: firstRoute, contentType: 'image/png' });
  expect(await pixelDelta(page, before, firstRoute, mapCrop)).toBeGreaterThan(10);

  const refreshedTile = tilePoint({ x: 11, y: 8 });
  await page.mouse.click(canvasBox.x + refreshedTile.x, canvasBox.y + refreshedTile.y);
  const refreshedRouteStatus = region.getByRole('status');
  await expect(refreshedRouteStatus).toBeAttached();
  await expect(region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ })).toBeVisible();
  const refreshed = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('route-preview-refreshed-destination.png', { body: refreshed, contentType: 'image/png' });
  expect(await pixelDelta(page, firstRoute, refreshed, mapCrop)).toBeGreaterThan(5);

  await activate(region.getByRole('button', { name: 'Clear', exact: true }));
  await expect(region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ })).toHaveCount(0);
  await expect(region.getByRole('status')).toHaveCount(0);
  const cleared = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('route-preview-cleared.png', { body: cleared, contentType: 'image/png' });
  expect(await pixelDelta(page, refreshed, cleared, mapCrop)).toBeGreaterThan(10);

  const mapBeforeSettlement = await canvas.screenshot({ scale: 'css' });
  const settlement = region.getByRole('button', { name: 'Human Capital', exact: true });
  await activate(settlement);
  await expect(region.getByRole('button', { name: 'Show on Map', exact: true })).toBeVisible();
  const management = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('settlement-camera-management.png', { body: management, contentType: 'image/png' });
  await activate(region.getByRole('button', { name: 'Show on Map', exact: true }));
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  const mapAfterReturn = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('settlement-camera-return.png', { body: mapAfterReturn, contentType: 'image/png' });
  expect(await pixelDelta(page, mapBeforeSettlement, mapAfterReturn, mapCrop)).toBeGreaterThan(10);
  // This proves visible map framing changed on the user-facing return action;
  // it does not assert the hidden camera target or camera coordinates.
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('paired hidden-force saves disclose the same visible target information', async ({ page, request, browserName }, testInfo) => {
  test.skip(browserName !== 'chromium', 'Paired context pixel and status comparison is run once in Chromium.');
  const baseline = await startFixture(page, request, testInfo, routeFixturePath);
  await selectFixtureHero(baseline.region);
  const selectedCanvas = await baseline.canvas.screenshot({ scale: 'css' });
  await fs.promises.writeFile(testInfo.outputPath('paired-fog-before-target.png'), selectedCanvas);
  const target = tilePoint({ x: 14, y: 8 });
  const box = await baseline.canvas.boundingBox();
  expect(box).toBeTruthy();
  await page.mouse.click(box.x + target.x, box.y + target.y);
  const targetCanvas = await baseline.canvas.screenshot({ scale: 'css' });
  await fs.promises.writeFile(testInfo.outputPath('paired-fog-target-open.png'), targetCanvas);
  // Target confirmation uses the visible action label chosen by the modal;
  // the current poor-odds path labels its primary action "Approach and attack".
  const baselineAttack = baseline.region.getByRole('button', { name: /^(Attack|Approach and attack)$/ });
  await expect(baselineAttack).toBeVisible();
  const baselineStatus = baseline.region.getByRole('status');
  await expect(baselineStatus).toContainText(/Enemy information/);
  const publicDisclosure = await baselineStatus.innerText();
  const baselineImage = await baseline.canvas.screenshot({ scale: 'css' });
  await testInfo.attach('paired-fog-baseline-target.png', { body: baselineImage, contentType: 'image/png' });
  expect(baseline.errors).toEqual([]);
  expect(baseline.failedRequests).toEqual([]);

  const context = await page.context().browser().newContext({ viewport, screen: viewport, hasTouch: true, isMobile: true });
  const pairedPage = await context.newPage();
  try {
    const paired = await startFixture(pairedPage, request, testInfo, fogVariantFixturePath);
    await selectFixtureHero(paired.region);
    const pairedBox = await paired.canvas.boundingBox();
    expect(pairedBox).toBeTruthy();
    await pairedPage.mouse.click(pairedBox.x + target.x, pairedBox.y + target.y);
    await expect(paired.region.getByRole('button', { name: /^(Attack|Approach and attack)$/ })).toBeVisible();
    const pairedStatus = paired.region.getByRole('status');
    await expect(pairedStatus).toContainText(/Enemy information/);
    const hiddenDisclosure = await pairedStatus.innerText();
    expect(hiddenDisclosure).toBe(publicDisclosure);
    const pairedImage = await paired.canvas.screenshot({ scale: 'css' });
    await testInfo.attach('paired-fog-hidden-force-target.png', { body: pairedImage, contentType: 'image/png' });
    // This comparison is about presented target/status pixels only. Identical
    // visible output supplements the fixture's authoritative paired preview
    // assertion; screenshots do not establish hidden world equality.
    const targetCrop = { x: target.x - 38, y: target.y - 38, width: 76, height: 76 };
    expect(await pixelDelta(pairedPage, baselineImage, pairedImage, targetCrop)).toBeLessThan(100);
    expect(paired.errors).toEqual([]);
    expect(paired.failedRequests).toEqual([]);
  } finally {
    await context.close();
  }
});

test('unchanged saved order waits for visible turn handoff before direct continuation', async ({ page, request }, testInfo) => {
  test.fixme(true,
    'NOT VERIFIED: the normal two-player turn/Ready flow returns to the order owner without a visible saved-order control; need a deterministic inert-opponent fixture before deciding whether this is UI or fixture behavior. Local evidence: after two visible End Turn/confirmation/Ready cycles, Actions exposed only movement, Warlord cards, and Human Capital; no Continue attack.');
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, unchangedPersistentFixturePath);
  await selectFixtureHero(region);
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toHaveCount(0);
  await openActionsDrawer(page, canvas, testInfo, 'unchanged-order-before-handoff');
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toBeVisible();
  const beforeHandoff = await canvas.screenshot({ scale: 'css' });
  const box = await canvas.boundingBox();
  expect(box).toBeTruthy();
  // The order belongs to Player 1. Exercise both visible turns: the first
  // Ready action hands control to Player 2, whose End Turn/Ready returns to
  // Player 1. This keeps campaign ownership grounded in the rendered UI.
  for (const [turn, prefix] of [[1, 'first'], [2, 'second']]) {
    const beforeTurn = await canvas.screenshot({ scale: 'css' });
    await page.mouse.click(box.x + 796, box.y + 36);
    const warning = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`unchanged-order-${prefix}-end-turn-warning.png`, { body: warning, contentType: 'image/png' });
    expect(await pixelDelta(page, beforeTurn, warning, mapCrop)).toBeGreaterThan(20);
    await page.mouse.click(box.x + 423, box.y + 292);
    const handoff = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`unchanged-order-${prefix}-handoff.png`, { body: handoff, contentType: 'image/png' });
    expect(await pixelDelta(page, warning, handoff, mapCrop)).toBeGreaterThan(20);
    await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toHaveCount(0);
    await page.mouse.click(box.x + 356, box.y + 222);
    const returned = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`unchanged-order-${prefix}-ready-map.png`, { body: returned, contentType: 'image/png' });
    expect(await pixelDelta(page, handoff, returned, mapCrop)).toBeGreaterThan(20);
    if (turn === 1) await expect(region.getByRole('button', { name: /Warlord 2 · 1/ })).toBeVisible();
  }
  // The visible second Ready action returns the campaign to the saved-order
  // owner; no hidden player/turn field is read by this browser assertion.
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  await selectFixtureHero(region);
  await openActionsDrawer(page, canvas, testInfo, 'unchanged-order-after-handoff');
  const continueOrder = region.getByRole('button', { name: 'Continue attack', exact: true });
  const afterHandoffLabels = await region.getByRole('button').evaluateAll(buttons => buttons
    .map(button => (button.getAttribute('aria-label') || button.textContent || '').trim()));
  const afterHandoff = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('unchanged-order-after-handoff-actions.png', { body: afterHandoff, contentType: 'image/png' });
  expect(afterHandoffLabels, `Visible post-handoff actions: ${afterHandoffLabels.join(' | ')}`).toContain('Continue attack');
  await expect(continueOrder).toBeVisible();
  const beforeContinue = await canvas.screenshot({ scale: 'css' });
  await activate(continueOrder);
  const afterContinue = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('unchanged-order-explicit-continuation.png', { body: afterContinue, contentType: 'image/png' });
  expect(await pixelDelta(page, beforeContinue, afterContinue, mapCrop)).toBeGreaterThan(20);
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toHaveCount(0);
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('known castle wall previews and enters its visible gate; unknown gate stays private', async ({ page, request }, testInfo) => {
  // This case boots two independent fixture campaigns and uses the deployed
  // site; allow for the extra web export startup while keeping a hard bound.
  test.setTimeout(240000);
  expect(fs.existsSync(gateMetadataPath), 'Generate gate fixture metadata before Playwright').toBeTruthy();
  const fixture = JSON.parse(fs.readFileSync(gateMetadataPath, 'utf8'));
  const gate = fixture.gate, wall = fixture.wall, focus = fixture.focus;
  const clickWall = async (targetPage, canvas) => {
    const box = await canvas.boundingBox();
    expect(box).toBeTruthy();
    const tile = tilePoint(wall, focus);
    await targetPage.mouse.click(box.x + tile.x, box.y + tile.y);
  };
  const unknown = await startFixture(page, request, testInfo, gateUnknownFixturePath);
  await selectFixtureHero(unknown.region);
  const hiddenBefore = await unknown.canvas.screenshot({ scale: 'css' });
  await testInfo.attach('unknown-gate-before-wall-tap.png', { body: hiddenBefore, contentType: 'image/png' });
  await clickWall(page, unknown.canvas);
  const hiddenAfter = await unknown.canvas.screenshot({ scale: 'css' });
  await testInfo.attach('unknown-gate-wall-tap.png', { body: hiddenAfter, contentType: 'image/png' });
  await expect(unknown.region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ })).toHaveCount(0);
  const unknownStatus = unknown.region.getByRole('status');
  if (await unknownStatus.count()) {
    const text = (await unknownStatus.innerText()).toLowerCase();
    expect(text).not.toContain('gate');
    expect(text).not.toContain(`${gate.x}, ${gate.y}`);
  }
  expect(unknown.errors).toEqual([]);
  expect(unknown.failedRequests).toEqual([]);

  const context = await page.context().browser().newContext({ viewport, screen: viewport });
  const knownPage = await context.newPage();
  try {
    const known = await startFixture(knownPage, request, testInfo, gateKnownFixturePath);
    await selectFixtureHero(known.region);
    await clickWall(knownPage, known.canvas);
    const preview = await known.canvas.screenshot({ scale: 'css' });
    await testInfo.attach('known-gate-wall-route-preview.png', { body: preview, contentType: 'image/png' });
    await openActionsDrawer(knownPage, known.canvas, testInfo, 'known-gate-route-preview');
    const gateMove = known.region.getByRole('button', { name: /^(Move|Move to Today’s Stop)$/ });
    await expect(gateMove).toBeVisible();
    expect(await pixelDelta(knownPage, hiddenBefore, preview, mapCrop)).toBeGreaterThan(10);
    // The scouted wall exposes an explicit Move action; activate that visible
    // control to follow the route through the known gate.
    await activate(gateMove);
    const entered = await known.canvas.screenshot({ scale: 'css' });
    await testInfo.attach('known-gate-confirmed-entry.png', { body: entered, contentType: 'image/png' });
    expect(await pixelDelta(knownPage, preview, entered, mapCrop)).toBeGreaterThan(10);
    expect(known.errors).toEqual([]);
    expect(known.failedRequests).toEqual([]);
  } finally {
    await context.close();
  }
});

test('visible action queue advances between hero and settlement and returns to the map', async ({ page, request }, testInfo) => {
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, queueFixturePath);
  await selectFixtureHero(region);
  await openActionsDrawer(page, canvas, testInfo, 'queue-navigation');
  // Queue navigation follows the currently focused visible army. Select its
  // map tile through canvas input, matching the normal user path and headless
  // fixture setup (_on_tile_pressed(home)) before invoking Next Hero.
  expect(fs.existsSync(queueMetadataPath), 'Generate queue fixture metadata before Playwright').toBeTruthy();
  const { home } = JSON.parse(fs.readFileSync(queueMetadataPath, 'utf8'));
  const canvasBox = await canvas.boundingBox();
  expect(canvasBox).toBeTruthy();
  const homePoint = tilePoint(home, home);
  await page.mouse.click(canvasBox.x + homePoint.x, canvasBox.y + homePoint.y);
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  const heroLabels = await region.getByRole('button').evaluateAll(buttons => buttons
    .map(button => (button.getAttribute('aria-label') || button.textContent || '').trim())
    .filter(label => / · \d+(?: !)?$/.test(label)));
  expect(heroLabels.length, 'fixture must expose multiple hero cards for queue navigation').toBeGreaterThan(1);
  await expect(region.getByRole('button', { name: 'Next Hero', exact: true })).toBeVisible();
  const beforeHero = await canvas.screenshot({ scale: 'css' });
  await activate(region.getByRole('button', { name: 'Next Hero', exact: true }));
  const afterHero = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('queue-next-hero-visible-result.png', { body: afterHero, contentType: 'image/png' });
  // Queue navigation moves the map focus to the next actionable army. Hero
  // card aria-pressed tracks the explicitly selected hero card, so it is not
  // used as a proxy for army queue focus.
  expect(await pixelDelta(page, beforeHero, afterHero, mapCrop)).toBeGreaterThan(10);
  const nextCity = region.getByRole('button', { name: 'Next City', exact: true });
  await expect(nextCity).toBeVisible();
  const beforeCity = await canvas.screenshot({ scale: 'css' });
  await activate(nextCity);
  const afterCity = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('queue-next-city-visible-result.png', { body: afterCity, contentType: 'image/png' });
  expect(await pixelDelta(page, beforeCity, afterCity, mapCrop)).toBeGreaterThan(10);
  // Next City centers the owned settlement; direct selection of its visible
  // carousel card opens management as the user-facing follow-up.
  await activate(region.getByRole('button', { name: 'Human Capital', exact: true }));
  await expect(region.getByRole('button', { name: 'Show on Map', exact: true })).toBeVisible();
  const cityManagement = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('queue-next-city-management.png', { body: cityManagement, contentType: 'image/png' });
  await activate(region.getByRole('button', { name: 'Show on Map', exact: true }));
  await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
  const returned = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('queue-city-return-map.png', { body: returned, contentType: 'image/png' });
  expect(await pixelDelta(page, afterHero, returned, mapCrop)).toBeGreaterThan(10);
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('saved attack order can be canceled or resumed into fresh visible consent', async ({ page, request }, testInfo) => {
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, persistentFixturePath);
  await selectFixtureHero(region);
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toHaveCount(0);
  await expect(region.getByRole('button', { name: 'Cancel attack', exact: true })).toHaveCount(0);
  await openActionsDrawer(page, canvas, testInfo, 'persistent-order-cancel');
  const before = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('persistent-order-resumed.png', { body: before, contentType: 'image/png' });
  const continueOrder = region.getByRole('button', { name: 'Continue attack', exact: true });
  const cancelOrder = region.getByRole('button', { name: 'Cancel attack', exact: true });
  await expect(continueOrder).toBeVisible();
  await expect(cancelOrder).toBeVisible();

  await activate(cancelOrder);
  await expect(continueOrder).toHaveCount(0);
  await expect(cancelOrder).toHaveCount(0);
  const canceled = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('persistent-order-canceled.png', { body: canceled, contentType: 'image/png' });
  expect(await pixelDelta(page, before, canceled, mapCrop)).toBeGreaterThan(10);
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('saved attack order continuation asks for current target-specific consent', async ({ page, request }, testInfo) => {
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, persistentFixturePath);
  await selectFixtureHero(region);
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toHaveCount(0);
  await expect(region.getByRole('button', { name: 'Cancel attack', exact: true })).toHaveCount(0);
  await openActionsDrawer(page, canvas, testInfo, 'persistent-order-continue');
  const before = await canvas.screenshot({ scale: 'css' });
  const continueOrder = region.getByRole('button', { name: 'Continue attack', exact: true });
  await expect(continueOrder).toBeVisible();
  await activate(continueOrder);
  const status = region.getByRole('status');
  await expect(status).toBeAttached();
  await expect(status).toContainText(/Army at 14, 8|Spearmen: 3/);
  await expect(region.getByRole('button', { name: 'Cancel', exact: true })).toBeVisible();
  const consent = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('persistent-order-fresh-consent.png', { body: consent, contentType: 'image/png' });
  expect(await pixelDelta(page, before, consent, mapCrop)).toBeGreaterThan(10);
  expect((await status.innerText()).toLowerCase()).not.toContain('hidden');
  await activate(region.getByRole('button', { name: 'Cancel', exact: true }));
  // Canceling the fresh confirmation must leave the saved order available and
  // the campaign map in place; this is visible UI evidence, not a state API.
  await expect(region.getByRole('button', { name: 'Continue attack', exact: true })).toBeVisible();
  await expect(region.getByRole('button', { name: 'Cancel attack', exact: true })).toBeVisible();
  const afterCancel = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('persistent-order-consent-canceled-order-preserved.png', {
    body: afterCancel, contentType: 'image/png',
  });
  expect(await pixelDelta(page, before, afterCancel, mapCrop)).toBeLessThan(40);
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('map pan and zoom respond to pointer input without moving the carousel', async ({ page, request, browserName }, testInfo) => {
  test.skip(browserName !== 'chromium', 'CDP touch emulation is Chromium-specific.');
  const { region, canvas, errors, failedRequests } = await startFixture(page, request, testInfo, routeFixturePath);
  const hero = await selectFixtureHero(region);
  const before = await canvas.screenshot({ scale: 'css' });
  const box = await canvas.boundingBox();
  expect(box).toBeTruthy();
  // The landscape carousel overlays y=52..136 of map_shell (screen y≈96..180)
  // and intercepts input. Keep the gesture in the unobstructed map band.
  await page.mouse.move(box.x + 385, box.y + 220);
  await page.mouse.down();
  await page.mouse.move(box.x + 410, box.y + 240, { steps: 5 });
  await page.mouse.up();
  const panned = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('map-pan-visible.png', { body: panned, contentType: 'image/png' });
  expect(await pixelDelta(page, before, panned, mapCrop)).toBeGreaterThan(40);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');

  await page.mouse.move(box.x + 400, box.y + 220);
  await page.mouse.wheel(0, -120);
  const zoomed = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('map-zoom-visible.png', { body: zoomed, contentType: 'image/png' });
  expect(await pixelDelta(page, panned, zoomed, mapCrop)).toBeGreaterThan(40);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');

  // Browser touch pinch is emulated with two real input touch points. Evidence
  // is limited to rendered map pixels; it does not inspect camera internals.
  const client = await page.context().newCDPSession(page);
  const mid = { x: Math.round(box.x + 420), y: Math.round(box.y + 235) };
  await client.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [
    { x: mid.x - 35, y: mid.y, id: 1 }, { x: mid.x + 35, y: mid.y, id: 2 },
  ] });
  await client.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [
    { x: mid.x - 48, y: mid.y, id: 1 }, { x: mid.x + 48, y: mid.y, id: 2 },
  ] });
  await client.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
  const pinched = await canvas.screenshot({ scale: 'css' });
  await testInfo.attach('map-pinch-visible.png', { body: pinched, contentType: 'image/png' });
  expect(await pixelDelta(page, zoomed, pinched, mapCrop)).toBeGreaterThan(20);
  await expect(hero).toHaveAttribute('aria-pressed', 'true');
  expect(errors).toEqual([]);
  expect(failedRequests).toEqual([]);
});

test('phone portrait map responds to real touch pan and two-finger pinch', async ({ page, request, browserName }, testInfo) => {
  test.skip(browserName !== 'chromium', 'Touch pinch evidence uses Chromium CDP input emulation.');
  const expectedSha = process.env.WARLORDS_EXPECTED_SHA;
  if (process.env.WARLORDS_WEB_URL) {
    const manifest = await request.get(new URL('version.json', process.env.WARLORDS_WEB_URL.endsWith('/')
      ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href,
    { headers: { 'Cache-Control': 'no-cache' } });
    expect(manifest.ok()).toBeTruthy();
    expect((await manifest.json()).commit).toBe(expectedSha);
  }
  const remote = process.env.WARLORDS_WEB_URL
    ? new URL(process.env.WARLORDS_WEB_URL.endsWith('/') ? process.env.WARLORDS_WEB_URL : `${process.env.WARLORDS_WEB_URL}/`).href
    : 'http://127.0.0.1:4179/game/';
  const context = await page.context().browser().newContext({
    viewport: { width: 390, height: 844 }, screen: { width: 390, height: 844 },
    deviceScaleFactor: 3, isMobile: true, hasTouch: true,
  });
  const phone = await context.newPage();
  const errors = [], failedRequests = [];
  phone.on('pageerror', error => errors.push(error.message));
  phone.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  phone.on('requestfailed', failed => failedRequests.push(`${failed.method()} ${failed.url()}: ${failed.failure()?.errorText}`));
  phone.on('response', response => { if (response.status() >= 400) failedRequests.push(`HTTP ${response.status()} ${response.url()}`); });
  try {
    await phone.goto(remote);
    const frame = phone.frameLocator('iframe[title="Game"]');
    const canvas = frame.locator('#canvas');
    await expect(canvas).toBeVisible({ timeout: 60000 });
    await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
    const box = await canvas.boundingBox();
    expect(box).toBeTruthy();
    const menu = await canvas.screenshot({ scale: 'css' });
    await phone.mouse.click(box.x + 195, box.y + 380);
    await expect.poll(async () => pixelDelta(phone, menu, await canvas.screenshot({ scale: 'css' }),
      { x: 0, y: 0, width: 390, height: 844 })).toBeGreaterThan(1000);
    const setup = await canvas.screenshot({ scale: 'css' });
    await phone.mouse.click(box.x + 195, box.y + 375);
    await expect.poll(async () => pixelDelta(phone, setup, await canvas.screenshot({ scale: 'css' }),
      { x: 0, y: 0, width: 390, height: 844 })).toBeGreaterThan(1000);
    const intro = await canvas.screenshot({ scale: 'css' });
    await phone.mouse.click(box.x + 261, box.y + 506);
    await expect.poll(async () => pixelDelta(phone, intro, await canvas.screenshot({ scale: 'css' }),
      { x: 0, y: 0, width: 390, height: 844 }), { timeout: 30000 }).toBeGreaterThan(1000);
    const region = frame.getByRole('region', { name: 'Adventure map' });
    await expect(region.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
    const mapBefore = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach('phone-portrait-touch-map-before.png', { body: mapBefore, contentType: 'image/png' });
    const touch = await phone.context().newCDPSession(phone);
    const center = { x: Math.round(box.x + 195), y: Math.round(box.y + 420) };
    await touch.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [
      { id: 1, x: center.x - 40, y: center.y, radiusX: 2, radiusY: 2, force: 1 },
    ] });
    for (let step = 1; step <= 8; step++) {
      await touch.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [
        { id: 1, x: center.x - 40 + step * 7, y: center.y + step * 2, radiusX: 2, radiusY: 2, force: 1 },
      ] });
      await phone.waitForTimeout(20);
    }
    await touch.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    const panned = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach('phone-portrait-touch-pan.png', { body: panned, contentType: 'image/png' });
    const portraitCrop = { x: 0, y: 227, width: 390, height: 360 };
    expect(await pixelDelta(phone, mapBefore, panned, portraitCrop)).toBeGreaterThan(30);

    const middle = { x: center.x, y: center.y };
    await touch.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [
      { id: 1, x: middle.x - 30, y: middle.y, radiusX: 2, radiusY: 2, force: 1 },
      { id: 2, x: middle.x + 30, y: middle.y, radiusX: 2, radiusY: 2, force: 1 },
    ] });
    await touch.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [
      { id: 1, x: middle.x - 48, y: middle.y, radiusX: 2, radiusY: 2, force: 1 },
      { id: 2, x: middle.x + 48, y: middle.y, radiusX: 2, radiusY: 2, force: 1 },
    ] });
    await touch.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    const pinched = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach('phone-portrait-touch-pinch.png', { body: pinched, contentType: 'image/png' });
    expect(await pixelDelta(phone, panned, pinched, portraitCrop)).toBeGreaterThan(20);
    // Recenter is anchored at the map overlay's top-right: width - 104..-8,
    // y 8..64 from the board top (main.gd). At this 390px portrait profile the
    // status bar occupies the first 40px, so the button center is about (334,76).
    await phone.touchscreen.tap(box.x + 334, box.y + 76);
    const recentered = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach('phone-portrait-touch-recentered.png', { body: recentered, contentType: 'image/png' });
    const baselineRecoveryDelta = await pixelDelta(phone, mapBefore, recentered, portraitCrop);
    const changedFromPinchDelta = await pixelDelta(phone, pinched, recentered, portraitCrop);
    expect(changedFromPinchDelta).toBeGreaterThan(20);
    expect(baselineRecoveryDelta).toBeLessThan(80);
    expect(errors).toEqual([]);
    expect(failedRequests).toEqual([]);
  } finally {
    await context.close();
  }
});
