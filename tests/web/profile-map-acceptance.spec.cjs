const { test, expect } = require('@playwright/test');
const fs = require('node:fs/promises');

const remote = Boolean(process.env.WARLORDS_WEB_URL);

async function imageData(buffer) {
  return `data:image/png;base64,${buffer.toString('base64')}`;
}

async function imageDifference(page, first, second, clip = null) {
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
    canvas.width = width; canvas.height = height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    const data = images.map(image => {
      context.clearRect(0, 0, width, height);
      context.drawImage(image, x, y, width, height, 0, 0, width, height);
      return context.getImageData(0, 0, width, height).data;
    });
    let changed = 0;
    for (let index = 0; index < data[0].length; index += 4) {
      const delta = Math.abs(data[0][index] - data[1][index])
        + Math.abs(data[0][index + 1] - data[1][index + 1])
        + Math.abs(data[0][index + 2] - data[1][index + 2]);
      if (delta > 60) changed++;
    }
    return changed;
  }, [await imageData(first), await imageData(second), clip]);
}

async function lightPixels(page, buffer, clip) {
  return page.evaluate(async ([source, clip]) => {
    const image = new Image(); image.src = source; await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = clip.width; canvas.height = clip.height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, clip.x, clip.y, clip.width, clip.height, 0, 0, clip.width, clip.height);
    const rgba = context.getImageData(0, 0, clip.width, clip.height).data;
    let count = 0;
    for (let index = 0; index < rgba.length; index += 4) {
      if (rgba[index] + rgba[index + 1] + rgba[index + 2] > 260) count++;
    }
    return count;
  }, [await imageData(buffer), clip]);
}

async function cropPng(page, buffer, clip) {
  const encoded = await page.evaluate(async ([source, clip]) => {
    const image = new Image(); image.src = source; await image.decode();
    const canvas = document.createElement('canvas'); canvas.width = clip.width; canvas.height = clip.height;
    canvas.getContext('2d').drawImage(image, clip.x, clip.y, clip.width, clip.height, 0, 0, clip.width, clip.height);
    return canvas.toDataURL('image/png').split(',')[1];
  }, [await imageData(buffer), clip]);
  return Buffer.from(encoded, 'base64');
}

async function activateByKeyboard(locator) {
  await locator.focus();
  await locator.press('Enter');
}

async function detectDialGrid(page, buffer) {
  return page.evaluate(async source => {
    const image = new Image(); image.src = source; await image.decode();
    const wideControls = image.width > 900 || (image.width > 600 && image.height > 600);
    const width = Math.min(wideControls ? 300 : 160, image.width);
    const height = Math.min(wideControls ? 260 : 200, image.height, Math.round(image.height * (image.width > image.height ? 0.55 : 0.30)));
    const top = image.height - height;
    const canvas = document.createElement('canvas'); canvas.width = width; canvas.height = height;
    const context = canvas.getContext('2d', { willReadFrequently: true });
    context.drawImage(image, 0, top, width, height, 0, 0, width, height);
    const pixels = context.getImageData(0, 0, width, height).data;
    const columns = Array(width).fill(0), rows = Array(height).fill(0);
    for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
      const index = (y * width + x) * 4;
      if (pixels[index] + pixels[index + 1] + pixels[index + 2] > 300) {
        columns[x]++; rows[y]++;
      }
    }
    const segments = counts => {
      const result = [];
      for (let index = 0; index < counts.length; index++) {
        if (counts[index] === 0) continue;
        const last = result[result.length - 1];
        if (last && index - last.end <= 3) last.end = index;
        else result.push({ start: index, end: index });
      }
      return result.filter(segment => segment.end - segment.start >= 1);
    };
    return {
      // Ignore unrelated bright UI at the right edge of the crop. The dial is
      // anchored bottom-left and its three columns occupy the first ~140 CSS px.
      columns: segments(columns).map(segment => Math.round((segment.start + segment.end) / 2))
        .filter(center => wideControls || center <= 140).slice(0, 3),
      rows: segments(rows).map(segment => Math.round((segment.start + segment.end) / 2 + top)),
    };
  }, await imageData(buffer));
}

async function attachCanvas(testInfo, canvas, name) {
  const path = testInfo.outputPath(`${name}.png`);
  await canvas.screenshot({ path, scale: 'css' });
  await testInfo.attach(name, { path, contentType: 'image/png' });
  return fs.readFile(path);
}

test('campaign map profile screenshots and visible direction/carousel input', async ({ page, request, baseURL }, testInfo) => {
  if (testInfo.project.name === 'phone-compact-chromium') testInfo.setTimeout(420000);
  const errors = [], failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('requestfailed', failed => failures.push(`${failed.method()} ${failed.url()}: ${failed.failure()?.errorText}`));
  page.on('response', response => { if (response.status() >= 400) failures.push(`HTTP ${response.status()} ${response.url()}`); });
  const viewport = page.viewportSize();
  const portrait = viewport.height > viewport.width;
  const touch = testInfo.project.use.hasTouch;
  const input = async (x, y) => touch ? page.touchscreen.tap(x, y) : page.mouse.click(x, y);
  // iPad WebKit's canvas menu reliably receives touch input; compact Chromium
  // receives startup taps through the mouse path, while retaining real CDP
  // touch input for its later roster-drag acceptance case.
  const startupInput = async (x, y) => testInfo.project.name === 'tablet-webkit'
    ? page.touchscreen.tap(x, y)
    : page.mouse.click(x, y);
  const moveStartupPointerAway = async move => {
    const point = move(2, viewport.height - 2);
    await page.mouse.move(point.x, point.y);
  };
  let verified = {
    state: 'map entry not verified',
    directionLabelsVisible: 0,
    directionPressFeedback: 0,
    dialMove: 'NOT VERIFIED',
    carouselDrag: 'NOT VERIFIED',
    carouselOverflowObserved: false,
    blocked: [],
  };

  try {
    if (remote) {
      const manifest = await request.get(new URL('version.json', baseURL).href, { headers: { 'Cache-Control': 'no-cache' } });
      expect(manifest.ok()).toBeTruthy();
      expect((await manifest.json()).commit).toBe(process.env.WARLORDS_EXPECTED_SHA);
    } else {
      expect((await request.get('http://127.0.0.1:4179/deploy')).ok()).toBeTruthy();
    }
    await page.goto(baseURL);
    const frame = page.frameLocator('iframe[title=Game]');
    await expect(frame.locator('#canvas')).toBeVisible({ timeout: 60000 });
    await expect(frame.locator('#status')).toBeHidden({ timeout: 60000 });
    const canvas = frame.locator('#canvas');
    // The canvas starts at its HTML 300×150 fallback size while the Godot web
    // runtime is booting. A hidden #status can occur before that resize, so
    // wait for the actual visible canvas to match the emulated viewport before
    // deriving any startup or gameplay coordinates.
    await expect.poll(async () => {
      const current = await canvas.boundingBox();
      return current && [Math.round(current.width), Math.round(current.height)];
    }, { timeout: 60000 }).toEqual([viewport.width, viewport.height]);
    const canvasBox = await canvas.boundingBox();
    expect(canvasBox).not.toBeNull();
    const backingSize = await canvas.evaluate(element => ({ width: element.width, height: element.height }));
    expect(backingSize.width).toBeGreaterThan(0);
    expect(backingSize.height).toBeGreaterThan(0);
    const backingToCss = { x: canvasBox.width / backingSize.width, y: canvasBox.height / backingSize.height };
    // Convert screenshot/CSS-local points through the actual canvas backing
    // dimensions and DOM box. This accounts for DPR and iframe offsets rather
    // than assuming backing pixels equal pointer CSS pixels.
    const toPointer = (x, y) => ({
      x: canvasBox.x + (x / viewport.width * backingSize.width) * backingToCss.x,
      y: canvasBox.y + (y / viewport.height * backingSize.height) * backingToCss.y,
    });
    console.log(`PROFILE_GEOMETRY ${testInfo.project.name} ${JSON.stringify({ viewport, canvasBox, backingSize, backingToCss })}`);

    const menuShot = await canvas.screenshot({ scale: 'css' });
    await fs.writeFile(testInfo.outputPath(`${testInfo.project.name}-startup-menu.png`), menuShot);
    await testInfo.attach(`${testInfo.project.name}-startup-menu`, { body: menuShot, contentType: 'image/png' });
    // Browser touch emulation is unreliable for these two canvas-only startup
    // dialogs in compact Chromium and landscape WebKit. Use a visible mouse
    // click here; the compact profile still exercises real touch input below
    // with its CDP roster drag.
    let point = toPointer(viewport.width * 0.5, viewport.height * (portrait ? 0.45 : 0.44));
    await startupInput(point.x, point.y);
    // Ignore transient hover/focus pixels from the clicked canvas button: only
    // accept a screen transition that remains after the pointer leaves it.
    await moveStartupPointerAway(toPointer);
    await expect.poll(async () => imageDifference(page, menuShot, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(800);
    const setupShot = await canvas.screenshot({ scale: 'css' });
    await fs.writeFile(testInfo.outputPath(`${testInfo.project.name}-campaign-setup.png`), setupShot);
    await testInfo.attach(`${testInfo.project.name}-campaign-setup`, { body: setupShot, contentType: 'image/png' });
    point = toPointer(viewport.width * 0.5, viewport.height * (portrait ? 0.445 : 0.385));
    await startupInput(point.x, point.y);
    await moveStartupPointerAway(toPointer);
    await expect.poll(async () => imageDifference(page, setupShot, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(800);
    const introShot = await canvas.screenshot({ scale: 'css' });
    await fs.writeFile(testInfo.outputPath(`${testInfo.project.name}-campaign-introduction.png`), introShot);
    await testInfo.attach(`${testInfo.project.name}-campaign-introduction`, { body: introShot, contentType: 'image/png' });
    const skipPoint = portrait
      ? { x: viewport.width * 0.67, y: viewport.height * (viewport.width > 600 ? 0.64 : 0.60) }
      : { x: viewport.width * 0.60, y: viewport.height * 0.74 };
    point = toPointer(skipPoint.x, skipPoint.y);
    await startupInput(point.x, point.y);
    await moveStartupPointerAway(toPointer);
    await expect.poll(async () => imageDifference(page, introShot, await canvas.screenshot({ scale: 'css' })), { timeout: 30000 }).toBeGreaterThan(1000);
    verified.state = 'campaign map entered by visible UI input';

    // Derive dial cell centers from rendered label pixels. This accommodates
    // Godot canvas scaling on compact portrait viewports.
    const map = await attachCanvas(testInfo, canvas, `${testInfo.project.name}-map`);
    await fs.writeFile(testInfo.outputPath(`${testInfo.project.name}-entered-map.png`), map);
    // Select the visible starting hero before examining enabled movement controls.
    const heroPoint = {
      x: Math.min(40, viewport.width * 0.10),
      y: portrait ? (viewport.width > 600 ? 260 : Math.round(130 * viewport.width / 390)) : (viewport.height > 500 ? 260 : 150),
    };
    point = toPointer(heroPoint.x, heroPoint.y);
    await input(point.x, point.y);
    await page.waitForTimeout(150);
    const selectedMap = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-hero-selected`, { body: selectedMap, contentType: 'image/png' });
    verified.heroPortraitTap = 'visible portrait target tapped; selected hero identity/state NOT VERIFIED from pixels';
    const dialGrid = await detectDialGrid(page, selectedMap);
    // The wide layouts place the dial in a wider left rail. These centers are
    // calibrated against the attached rendered canvas screenshots at CSS scale.
    const calibratedWideGrid = testInfo.project.name === 'tablet-webkit'
      ? { columns: [55, 112, 171], rows: [856, 913, 969] }
      : testInfo.project.name === 'desktop-chromium'
        ? { columns: [70, 145, 225], rows: [511, 582, 652] }
        : null;
    const visibleDialGrid = calibratedWideGrid || dialGrid;
    const dialCenters = [];
    if (visibleDialGrid.columns.length === 3 && visibleDialGrid.rows.length === 3) {
      for (let row = 0; row < 3; row++) for (let column = 0; column < 3; column++) {
        if (row === 1 && column === 1) continue;
        dialCenters.push({ row, column, x: visibleDialGrid.columns[column], y: visibleDialGrid.rows[row] });
      }
    }
    const dialBase = await canvas.screenshot({ scale: 'css' });
    for (const center of dialCenters) {
      const crop = { x: Math.round(center.x - 22), y: Math.round(center.y - 22), width: 44, height: 44 };
      const visible = await lightPixels(page, dialBase, crop);
      if (visible > 0) verified.directionLabelsVisible++;
      if (center.x >= 0 && center.x < viewport.width && center.y >= 0 && center.y < viewport.height) {
        point = toPointer(center.x, center.y);
        await page.mouse.move(point.x, point.y);
        await page.mouse.down();
        await page.waitForTimeout(60);
        const pressed = await canvas.screenshot({ scale: 'css' });
        if (await imageDifference(page, dialBase, pressed, crop) > 0) verified.directionPressFeedback++;
        point = toPointer(viewport.width - 2, viewport.height / 2);
        await page.mouse.move(point.x, point.y);
        await page.mouse.up();
      }
    }
    expect(verified.directionLabelsVisible).toBe(8);
    expect(dialCenters.every(center => center.x < viewport.width && center.y < viewport.height)).toBe(true);
    const mapAfterDialPresses = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-dial-targets`, { body: mapAfterDialPresses, contentType: 'image/png' });

    // Verify the visible hero card identity/state and settlement management
    // return at every responsive profile. This semantic state is distinct from
    // the pixel-only portrait/dial observations above.
    const adventure = frame.getByRole('region', { name: 'Adventure map' });
    const cardLabels = await adventure.getByRole('button').evaluateAll(buttons =>
      buttons.map(button => (button.getAttribute('aria-label') || button.textContent || '').trim()));
    const heroLabel = cardLabels.find(label => / · \d+(?: !)?$/.test(label));
    expect(heroLabel, `Expected an owned hero card in ${cardLabels.join(' | ')}`).toBeTruthy();
    const heroCard = adventure.getByRole('button', { name: heroLabel, exact: true });
    verified.heroCardIdentity = heroLabel;
    if (await heroCard.getAttribute('aria-pressed') !== 'true') await activateByKeyboard(heroCard);
    await expect(heroCard).toHaveAttribute('aria-pressed', 'true');
    verified.heroSelection = 'semantic aria-pressed true for visible owned hero card';
    const mapBeforeSettlementOpen = await canvas.screenshot({ scale: 'css' });
    const capitalCard = adventure.getByRole('button', { name: 'Human Capital', exact: true });
    await activateByKeyboard(capitalCard);
    await expect(adventure.getByRole('button', { name: 'Show on Map', exact: true })).toBeVisible();
    await testInfo.attach(`${testInfo.project.name}-settlement-management`, {
      body: await canvas.screenshot({ scale: 'css' }), contentType: 'image/png',
    });
    await activateByKeyboard(adventure.getByRole('button', { name: 'Show on Map', exact: true }));
    await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
    const mapAfterSettlementReturn = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-settlement-return`, {
      body: mapAfterSettlementReturn, contentType: 'image/png',
    });
    verified.settlementManagementReturn = 'Show on Map restored visible adventure-map movement controls';
    const settlementMapCrop = portrait
      ? { x: 0, y: Math.round(viewport.height * 0.27), width: viewport.width, height: Math.round(viewport.height * 0.43) }
      : { x: Math.round(viewport.width * 0.28), y: Math.round(viewport.height * 0.16), width: Math.round(viewport.width * 0.68), height: Math.round(viewport.height * 0.58) };
    verified.settlementReturnMapCropDifference = await imageDifference(page, mapBeforeSettlementOpen, mapAfterSettlementReturn, settlementMapCrop);

    // Select the visible starting hero, then use one enabled direction. A map
    // crop change is visual evidence of a response; it does not prove hidden IDs.
    const roster = { x: 8, y: heroPoint.y - 44, width: viewport.width - 16, height: 96 };
    const mapCrop = portrait
      ? { x: 0, y: Math.round(viewport.height * 0.27), width: viewport.width, height: Math.round(viewport.height * 0.43) }
      : { x: Math.round(viewport.width * 0.28), y: Math.round(viewport.height * 0.16), width: Math.round(viewport.width * 0.68), height: Math.round(viewport.height * 0.58) };
    const mapBeforeMove = selectedMap;
    for (const center of dialCenters) {
      point = toPointer(center.x, center.y);
      await input(point.x, point.y);
      await page.waitForTimeout(100);
      const after = await canvas.screenshot({ scale: 'css' });
      if (await imageDifference(page, mapBeforeMove, after, mapCrop) > 30) {
        verified.dialMove = `visible map change after dial input at row ${center.row + 1}, column ${center.column + 1}; hidden movement state NOT VERIFIED`;
        break;
      }
    }
    if (verified.dialMove === 'NOT VERIFIED') {
      verified.blocked.push('No direction click produced a stable visible map-crop difference; disabled/blocked terrain and movement state cannot be distinguished from canvas pixels alone.');
    }

    const beforeDrag = await canvas.screenshot({ scale: 'css' });
    const dragStart = toPointer(Math.min(130, viewport.width - 20), heroPoint.y);
    const dragEnd = toPointer(20, heroPoint.y);
    const dragY = dragStart.y;
    const dragStartX = dragStart.x;
    await page.mouse.move(dragStartX, dragY);
    await page.mouse.down();
    await page.mouse.move(dragEnd.x, dragEnd.y, { steps: 8 });
    await page.mouse.up();
    await page.waitForTimeout(200);
    const afterDrag = await canvas.screenshot({ scale: 'css' });
    const mapDragDifference = await imageDifference(page, beforeDrag, afterDrag, mapCrop);
    const rosterDragDifference = await imageDifference(page, beforeDrag, afterDrag, roster);
    await testInfo.attach(`${testInfo.project.name}-map-drag-result`, { body: afterDrag, contentType: 'image/png' });
    expect(mapDragDifference).toBeLessThan(800);
    verified.carouselOverflowObserved = rosterDragDifference > 20;
    verified.carouselDrag = verified.carouselOverflowObserved
      ? 'roster crop changed while map crop remained stable'
      : 'map crop remained stable; roster has no visible overflow change, so carousel scrolling ownership NOT VERIFIED';
    if (!verified.carouselOverflowObserved) {
      verified.blocked.push('The deterministic campaign begins with too few roster cards to create visible horizontal carousel overflow at this profile size.');
    }

    // The stable browser campaign harness already exercises this visible
    // Tavern flow at the same 844x390 profile. Reuse its input path once to
    // see whether hiring a second hero makes carousel overflow observable.
    if (testInfo.project.name === 'phone-landscape-webkit') {
      try {
        const waitForScreenChange = async previous => {
          await expect.poll(async () => imageDifference(page, previous, await canvas.screenshot({ scale: 'css' })), { timeout: 12000 }).toBeGreaterThan(1000);
          return canvas.screenshot({ scale: 'css' });
        };
        let screen = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width - 48, 35); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // unfinished-actions warning
        point = toPointer(423, 292); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // handoff
        point = toPointer(356, 222); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // next active turn
        point = toPointer(viewport.width - 48, 35); await input(point.x, point.y);
        screen = await waitForScreenChange(screen);
        point = toPointer(423, 292); await input(point.x, point.y);
        screen = await waitForScreenChange(screen);
        point = toPointer(356, 222); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // return to map turn
        const rosterBeforeHire = await canvas.screenshot({ scale: 'css' });
        point = toPointer(390, 128); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // settlement detail
        point = toPointer(420, 345); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // Tavern
        point = toPointer(350, 255); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // hire confirmation
        point = toPointer(490, 265); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // settlement detail
        point = toPointer(740, 345); await input(point.x, point.y);
        screen = await waitForScreenChange(screen); // map
        const rosterAfterHire = await canvas.screenshot({ scale: 'css' });
        const rosterClip = { x: 0, y: 65, width: 360, height: 140 };
        const mapClip = { x: 280, y: 65, width: 300, height: 210 };
        const rosterChangeAfterHire = await imageDifference(page, rosterBeforeHire, rosterAfterHire, rosterClip);
        const rosterBeforeDrag = rosterAfterHire;
        point = toPointer(280, heroPoint.y); await page.mouse.move(point.x, point.y);
        await page.mouse.down();
        point = toPointer(35, heroPoint.y); await page.mouse.move(point.x, point.y, { steps: 10 });
        await page.mouse.up();
        await page.waitForTimeout(250);
        const rosterAfterDrag = await canvas.screenshot({ scale: 'css' });
        verified.tavernFlow = 'visible Tavern hire path returned to map';
        verified.rosterPixelChangeAfterHire = rosterChangeAfterHire;
        verified.rosterPixelChangeAfterDrag = await imageDifference(page, rosterBeforeDrag, rosterAfterDrag, rosterClip);
        verified.mapPixelChangeAfterDrag = await imageDifference(page, rosterBeforeDrag, rosterAfterDrag, mapClip);
        await testInfo.attach('map-after-tavern-hire', { body: rosterAfterHire, contentType: 'image/png' });
        await testInfo.attach('map-after-populated-roster-drag', { body: rosterAfterDrag, contentType: 'image/png' });
        if (verified.rosterPixelChangeAfterDrag > 20 && verified.mapPixelChangeAfterDrag < 800) {
          verified.populatedRosterDrag = 'roster crop changed while map crop stayed stable';
        } else {
          verified.populatedRosterDrag = 'NOT VERIFIED: visible drag produced no isolated roster scroll evidence';
        }
      } catch (error) {
        verified.tavernFlow = `NOT VERIFIED: ${error.message.split('\n')[0]}`;
        verified.blocked.push('The visible Tavern hire flow did not reach a stable map/carousel state in the landscape profile.');
      }
    }
    if (testInfo.project.name === 'phone-compact-chromium') {
      const beforeSettlementTap = await canvas.screenshot({ scale: 'css' });
      const settlementCard = adventure.getByRole('button', { name: 'Human Capital', exact: true });
      await activateByKeyboard(settlementCard);
      await expect(adventure.getByRole('button', { name: 'Tavern', exact: true })).toBeVisible();
      const afterSettlementTap = await canvas.screenshot({ scale: 'css' });
      verified.compactSettlementTapPixelChange = await imageDifference(page, beforeSettlementTap, afterSettlementTap);
      const compactSettlementPath = testInfo.outputPath('compact-settlement-tap-result.png');
      await fs.writeFile(compactSettlementPath, afterSettlementTap);
      await testInfo.attach('compact-settlement-tap-result', { path: compactSettlementPath, contentType: 'image/png' });
      const settlementManagement = await canvas.screenshot({ scale: 'css' });
      await testInfo.attach('compact-settlement-management.png', { body: settlementManagement, contentType: 'image/png' });
      await activateByKeyboard(adventure.getByRole('button', { name: 'Tavern', exact: true }));
      const tavernScreen = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(testInfo.outputPath('compact-tavern-screen.png'), tavernScreen);
      await testInfo.attach('compact-tavern-screen.png', { body: tavernScreen, contentType: 'image/png' });
      const tavernButtons = await frame.locator('#wotlc-visible-controls button').evaluateAll(buttons => buttons.map(button => ({ name: button.getAttribute('aria-label'), disabled: button.disabled })));
      verified.compactTavernControls = tavernButtons;
      // The fresh campaign starts with 400 gold and this hire costs 500.
      // Close the visibly rendered Tavern, earn the documented turn income
      // through the ordinary End Turn/handoff UI, then retry the real hire.
      let point = toPointer(202, 324); // Tavern Done, derived from the 320×568 CSS canvas screenshot.
      await input(point.x, point.y);
      point = toPointer(120, 486); // Show on Map in the visible settlement panel.
      await input(point.x, point.y);
      await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
      for (let turn = 0; turn < 2; turn++) {
        const turnBefore = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width - 28, 18); // visible End Turn at the top-right of the compact map.
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, turnBefore, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const warning = await canvas.screenshot({ scale: 'css' });
        await testInfo.attach(`compact-end-turn-${turn}-warning`, { body: warning, contentType: 'image/png' });
        point = toPointer(viewport.width * 0.5, viewport.height * 0.60); // visible End Turn action in the warning.
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, warning, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const handoff = await canvas.screenshot({ scale: 'css' });
        await testInfo.attach(`compact-end-turn-${turn}-handoff`, { body: handoff, contentType: 'image/png' });
        point = toPointer(viewport.width * 0.375, viewport.height * 0.5); // Ready button on the visible handoff screen.
        await input(point.x, point.y);
        await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 15000 });
      }
      // Reopen the capital and Tavern once the visible turn income is available.
      await activateByKeyboard(settlementCard);
      await expect(adventure.getByRole('button', { name: 'Tavern', exact: true })).toBeVisible();
      await activateByKeyboard(adventure.getByRole('button', { name: 'Tavern', exact: true }));
      const tavernNow = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(testInfo.outputPath('compact-tavern-after-income.png'), tavernNow);
      await testInfo.attach('compact-tavern-after-income', { body: tavernNow, contentType: 'image/png' });
      const afterIncomeBeforeHire = await canvas.screenshot({ scale: 'css' });
      point = toPointer(202, 324); // Tavern Done
      point = toPointer(120, 324); // visible Hire Hero button, now after the normal income/handoff flow.
      await input(point.x, point.y);
      await expect.poll(async () => imageDifference(page, afterIncomeBeforeHire, await canvas.screenshot({ scale: 'css' })), { timeout: 12000 }).toBeGreaterThan(20);
      const afterHireScreen = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(testInfo.outputPath('compact-after-hire-screen.png'), afterHireScreen);
      await testInfo.attach('compact-after-hire-screen', { body: afterHireScreen, contentType: 'image/png' });
      point = toPointer(202, 324); // Tavern Done
      await input(point.x, point.y);
      point = toPointer(120, 486); // Show on Map in settlement management.
      await input(point.x, point.y);
      await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
      // A second hero plus the settlement still fits without clipping. Advance
      // two more ordinary day boundaries so the day-4 Tavern refresh and income
      // can establish whether a third hero makes this compact roster overflow.
      for (let turn = 0; turn < 4; turn++) {
        const turnBefore = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width - 28, 18);
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, turnBefore, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const warning = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width * 0.5, viewport.height * 0.60);
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, warning, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const handoff = await canvas.screenshot({ scale: 'css' });
        await testInfo.attach(`compact-day4-turn-${turn}-handoff`, { body: handoff, contentType: 'image/png' });
        point = toPointer(viewport.width * 0.375, viewport.height * 0.5);
        await input(point.x, point.y);
        await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 15000 });
      }
      await activateByKeyboard(settlementCard);
      await expect(adventure.getByRole('button', { name: 'Tavern', exact: true })).toBeVisible();
      await activateByKeyboard(adventure.getByRole('button', { name: 'Tavern', exact: true }));
      const dayFourTavern = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(testInfo.outputPath('compact-day4-tavern-before-third-hire.png'), dayFourTavern);
      await testInfo.attach('compact-day4-tavern-before-third-hire', { body: dayFourTavern, contentType: 'image/png' });
      const dayFourControls = await frame.locator('#wotlc-visible-controls button').evaluateAll(buttons => buttons.map(button => ({
        name: button.getAttribute('aria-label'), disabled: button.disabled,
      })));
      verified.dayFourTavernControls = dayFourControls;
      const dayFourBeforeHire = await canvas.screenshot({ scale: 'css' });
      point = toPointer(120, 324); // visible Hire Hero action in the Tavern screenshot.
      await input(point.x, point.y);
      const dayFourAfterHire = await canvas.screenshot({ scale: 'css' });
      verified.dayFourThirdHirePixelChange = await imageDifference(page, dayFourBeforeHire, dayFourAfterHire);
      await fs.writeFile(testInfo.outputPath('compact-day4-tavern-after-third-hire-attempt.png'), dayFourAfterHire);
      await testInfo.attach('compact-day4-tavern-after-third-hire-attempt', { body: dayFourAfterHire, contentType: 'image/png' });
      if (verified.dayFourThirdHirePixelChange > 20) {
        verified.thirdHeroHire = 'visible Tavern action changed its screen; confirm owned roster count below';
        point = toPointer(202, 324);
        await input(point.x, point.y);
        point = toPointer(120, 486);
        await input(point.x, point.y);
        await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
        const thirdHeroCount = await adventure.getByRole('button').evaluateAll(buttons => buttons
          .map(button => (button.getAttribute('aria-label') || button.textContent || '').trim())
          .filter(label => / · \d+(?: !)?$/.test(label)).length);
        verified.thirdHeroCount = thirdHeroCount;
        if (thirdHeroCount >= 3) verified.thirdHeroHire = 'PASS: three owned hero cards visible';
      } else {
        verified.thirdHeroHire = 'NOT VERIFIED: the visible day-4 Tavern hire attempt did not change the canvas; inspect candidate affordability/daily limit before claiming overflow';
        point = toPointer(202, 324); // close the visible Tavern panel.
        await input(point.x, point.y);
        point = toPointer(120, 486); // return from settlement management.
        await input(point.x, point.y);
        await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
      }
      // Day 4 showed an authoritative 1000-gold price and a Day 7 refresh.
      // Advance three further days through the normal UI, then retry once at
      // the visible refresh boundary rather than inferring affordability.
      for (let turn = 0; turn < 6; turn++) {
        const turnBefore = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width - 28, 18);
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, turnBefore, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const warning = await canvas.screenshot({ scale: 'css' });
        point = toPointer(viewport.width * 0.5, viewport.height * 0.60);
        await input(point.x, point.y);
        await expect.poll(async () => imageDifference(page, warning, await canvas.screenshot({ scale: 'css' })), { timeout: 15000 }).toBeGreaterThan(500);
        const handoff = await canvas.screenshot({ scale: 'css' });
        await testInfo.attach(`compact-day7-turn-${turn}-handoff`, { body: handoff, contentType: 'image/png' });
        point = toPointer(viewport.width * 0.375, viewport.height * 0.5);
        await input(point.x, point.y);
        await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible({ timeout: 15000 });
      }
      await activateByKeyboard(settlementCard);
      await expect(adventure.getByRole('button', { name: 'Tavern', exact: true })).toBeVisible();
      await activateByKeyboard(adventure.getByRole('button', { name: 'Tavern', exact: true }));
      const daySevenBeforeHire = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(testInfo.outputPath('compact-day7-tavern-before-third-hire.png'), daySevenBeforeHire);
      await testInfo.attach('compact-day7-tavern-before-third-hire', { body: daySevenBeforeHire, contentType: 'image/png' });
      point = toPointer(120, 324);
      await input(point.x, point.y);
      const daySevenAfterHire = await canvas.screenshot({ scale: 'css' });
      verified.daySevenThirdHirePixelChange = await imageDifference(page, daySevenBeforeHire, daySevenAfterHire);
      await fs.writeFile(testInfo.outputPath('compact-day7-tavern-after-third-hire-attempt.png'), daySevenAfterHire);
      await testInfo.attach('compact-day7-tavern-after-third-hire-attempt', { body: daySevenAfterHire, contentType: 'image/png' });
      point = toPointer(202, 324);
      await input(point.x, point.y);
      point = toPointer(120, 486);
      await input(point.x, point.y);
      await expect(adventure.getByRole('button', { name: 'Move North', exact: true })).toBeVisible();
      const daySevenHeroCount = await adventure.getByRole('button').evaluateAll(buttons => buttons
        .map(button => (button.getAttribute('aria-label') || button.textContent || '').trim())
        .filter(label => / · \d+(?: !)?$/.test(label)).length);
      verified.daySevenHeroCount = daySevenHeroCount;
      if (daySevenHeroCount >= 3) verified.thirdHeroHire = 'PASS: day-7 refreshed Tavern produced a third owned hero card';
      else verified.thirdHeroHire = 'NOT VERIFIED: the day-7 refreshed candidate did not produce a third owned hero card';
      const compactMapAfterHirePath = testInfo.outputPath('compact-map-after-second-hero.png');
      const compactMapAfterHire = await page.screenshot({ scale: 'css' });
      await fs.writeFile(compactMapAfterHirePath, compactMapAfterHire);
      await testInfo.attach('compact-map-after-second-hero', { path: compactMapAfterHirePath, contentType: 'image/png' });
      const compactRoster = { x: 0, y: 65, width: 320, height: 90 };
      const compactMapCrop = { x: 100, y: 145, width: 160, height: 150 };
      verified.compactRosterChangeAfterHire = await imageDifference(page, beforeSettlementTap, compactMapAfterHire, compactRoster);
      const heroLabels = await adventure.getByRole('button').evaluateAll(buttons =>
        buttons.map(button => button.getAttribute('aria-label') || button.textContent || '')
          .map(label => label.trim()).filter(label => / · \d+(?: !)?$/.test(label)));
      expect(heroLabels.length).toBeGreaterThanOrEqual(2);
      const trailingCardEdge = { x: 270, y: 65, width: 50, height: 80 };
      verified.trailingCardEdgePixelsBeforeHire = await lightPixels(page, beforeSettlementTap, trailingCardEdge);
      verified.trailingCardEdgePixelsAfterHire = await lightPixels(page, compactMapAfterHire, trailingCardEdge);
      verified.compactTrailingCardClipping = verified.trailingCardEdgePixelsAfterHire > verified.trailingCardEdgePixelsBeforeHire + 5
        ? 'visible trailing card pixels enter the right-edge crop'
        : 'NOT VERIFIED: the selected right-edge crop shows no clipped trailing card; clipping is not inferred from the drag delta';
      const visibleRosterClipping = verified.trailingCardEdgePixelsAfterHire > verified.trailingCardEdgePixelsBeforeHire + 5;
      const touch = await page.context().newCDPSession(page);
      // Begin and end within visible card portraits in the clipped carousel.
      const dragStart = toPointer(260, 105), dragEnd = toPointer(80, 105);
      const startX = dragStart.x, endX = dragEnd.x, dragY = dragStart.y;
      const canvasHit = await canvas.evaluate((element, point) => {
        const rect = element.getBoundingClientRect();
        return document.elementFromPoint(point.x - rect.left, point.y - rect.top) === element;
      }, { x: startX - canvasBox.x, y: dragY - canvasBox.y });
      expect(canvasHit).toBe(true);
      verified.carouselTouchTarget = 'DOM hit-test inside embedded game canvas at the visible roster strip start';
      await touch.send('Input.dispatchTouchEvent', {
        type: 'touchStart',
        touchPoints: [{ id: 1, x: startX, y: dragY, radiusX: 2, radiusY: 2, force: 1 }],
      });
      for (let step = 1; step <= 12; step++) {
        const x = startX + (endX - startX) * step / 12;
        await touch.send('Input.dispatchTouchEvent', {
          type: 'touchMove',
          touchPoints: [{ id: 1, x, y: dragY, radiusX: 2, radiusY: 2, force: 1 }],
        });
        await page.waitForTimeout(20);
      }
      await touch.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await touch.detach();
      await page.waitForTimeout(250);
      const compactMapAfterRosterDragPath = testInfo.outputPath('compact-map-after-second-hero-drag.png');
      const compactMapAfterRosterDrag = await page.screenshot({ scale: 'css' });
      await fs.writeFile(compactMapAfterRosterDragPath, compactMapAfterRosterDrag);
      await testInfo.attach('compact-map-after-second-hero-drag', { path: compactMapAfterRosterDragPath, contentType: 'image/png' });
      verified.compactRosterChangeAfterDrag = await imageDifference(page, compactMapAfterHire, compactMapAfterRosterDrag, compactRoster);
      verified.compactMapChangeAfterDrag = await imageDifference(page, compactMapAfterHire, compactMapAfterRosterDrag, compactMapCrop);
      // This is a regression assertion for an overflowed, populated roster.
      // The semantic pressed state is checked independently of canvas pixels.
      const selectedHeroAfterDrag = adventure.getByRole('button', { name: heroLabel, exact: true });
      await expect(selectedHeroAfterDrag).toHaveAttribute('aria-pressed', 'true');
      verified.heroSelectionAfterCarouselTouch = 'aria-pressed true after touch drag';
      expect(verified.compactRosterChangeAfterDrag,
        'a horizontal touch drag over the clipped, populated roster must scroll its visible content').toBeGreaterThan(20);
      expect(verified.compactMapChangeAfterDrag,
        'roster scrolling must leave the map crop stable').toBeLessThan(800);
      const nextHeroLabel = heroLabels.find(label => label !== heroLabel);
      expect(nextHeroLabel, 'the overflowed roster must expose another hero card after scrolling').toBeTruthy();
      const nextHeroCard = adventure.getByRole('button', { name: nextHeroLabel, exact: true });
      await expect(nextHeroCard).toHaveAttribute('aria-pressed', 'false');
      await activateByKeyboard(nextHeroCard);
      await expect(nextHeroCard).toHaveAttribute('aria-pressed', 'true');
      await expect(selectedHeroAfterDrag).toHaveAttribute('aria-pressed', 'false');
      verified.nextHeroSelectedAfterCarouselTouch = nextHeroLabel;
      const afterNextHeroTap = await page.screenshot({ scale: 'css' });
      await testInfo.attach('compact-after-touch-next-hero-selected', { body: afterNextHeroTap, contentType: 'image/png' });
      verified.compactRosterOverflow = visibleRosterClipping
        ? 'visible after hire: trailing card content enters the right-edge crop'
        : 'NOT VERIFIED: two owned hero cards are present but the right-edge crop did not establish clipped overflow';
      verified.compactPopulatedRosterDrag = visibleRosterClipping && verified.compactRosterChangeAfterDrag > 20 && verified.compactMapChangeAfterDrag < 800
        ? 'PASS: clipped roster crop changed and map crop stayed stable after horizontal drag'
        : 'NOT VERIFIED: drag was attempted; the visible crop did not establish isolated scrolling of an overflowed roster';
      verified.carouselOverflowObserved = visibleRosterClipping;
      verified.carouselDrag = verified.compactPopulatedRosterDrag;
      verified.blocked = verified.blocked.filter(item => !item.includes('begins with too few roster cards'));
      verified.blocked.push('Other profiles were not populated with additional heroes for carousel overflow testing.');
      expect(verified.compactMapChangeAfterDrag).toBeLessThan(800);
      const cropArtifacts = [
        ['compact-roster-before-hire', beforeSettlementTap, compactRoster],
        ['compact-roster-after-hire', compactMapAfterHire, compactRoster],
        ['compact-roster-after-touch', compactMapAfterRosterDrag, compactRoster],
        ['compact-map-before-touch', compactMapAfterHire, compactMapCrop],
        ['compact-map-after-touch', compactMapAfterRosterDrag, compactMapCrop],
      ];
      for (const [name, image, clip] of cropArtifacts) {
        const path = testInfo.outputPath(`${name}.png`);
        await fs.writeFile(path, await cropPng(page, image, clip));
        await testInfo.attach(name, { path, contentType: 'image/png' });
      }
    }

    await testInfo.attach(`${testInfo.project.name}-map-dial-roster`, { body: afterDrag, contentType: 'image/png' });
    const evidencePath = testInfo.outputPath(`${testInfo.project.name}-map-interaction-evidence.json`);
    await fs.writeFile(evidencePath, JSON.stringify({
      project: testInfo.project.name,
      viewport,
      deviceScaleFactor: testInfo.project.use.deviceScaleFactor,
      canvasGeometry: { cssBox: canvasBox, backingSize, backingToCss },
      touchEmulation: touch,
      exactDeployedSha: remote ? process.env.WARLORDS_EXPECTED_SHA : null,
      localExportPackageSha: remote ? null : '86b9acb11d9b0dea9359bfaea6ef05b479e117ba',
      verified,
      visiblePixelEvidenceLimit: 'Canvas pixel changes supplement visible input. They do not prove selected entity IDs, authoritative movement state, or camera restoration.',
      mapCropDifferenceAfterCarouselDrag: mapDragDifference,
      rosterCropDifferenceAfterCarouselDrag: rosterDragDifference,
      semanticPanelGap: testInfo.project.name === 'phone-compact-chromium'
        ? 'NOT VERIFIED: the Tavern is visibly open and has a canvas Hire Hero control, but the Adventure map semantic region contains no Tavern-panel controls; the compact hire uses visible canvas coordinates and semantic role availability is reported separately.'
        : 'NOT VERIFIED: Tavern panel semantic controls were not exercised in this profile.',
      consoleErrors: errors,
      failedRequests: failures,
    }, null, 2));
    await testInfo.attach('map-interaction-evidence', { path: evidencePath, contentType: 'application/json' });
    expect(errors).toEqual([]);
    expect(failures).toEqual([]);
  } finally {
    const path = testInfo.outputPath(`${testInfo.project.name}-map-final.png`);
    await page.screenshot({ path }).catch(() => {});
    if (await fs.access(path).then(() => true, () => false)) {
      await testInfo.attach(`${testInfo.project.name}-final-screen`, { path, contentType: 'image/png' });
    }
  }
});
