const { test, expect } = require('@playwright/test');
const fs = require('node:fs/promises');

const remote = Boolean(process.env.WARLORDS_WEB_URL);

async function imageData(buffer) {
  return `data:image/png;base64,${buffer.toString('base64')}`;
}

async function brightTextPixels(page, clip, threshold = 135) {
  const png = await page.screenshot({ clip, scale: 'css' });
  return page.evaluate(async ({ encoded, threshold }) => {
    const image = new Image(); image.src = `data:image/png;base64,${encoded}`; await image.decode();
    const canvas = document.createElement('canvas'); canvas.width = image.width; canvas.height = image.height;
    const context = canvas.getContext('2d', { willReadFrequently: true }); context.drawImage(image, 0, 0);
    const pixels = context.getImageData(0, 0, image.width, image.height).data;
    let count = 0;
    for (let index = 0; index < pixels.length; index += 4) if (pixels[index] > threshold) count++;
    return count;
  }, { encoded: png.toString('base64'), threshold });
}

function centeredTextClip(viewport, point, width = 220, height = 40) {
  return {
    x: Math.max(0, Math.round(point.x - width / 2)),
    y: Math.max(0, Math.round(point.y - height / 2)),
    width: Math.min(width, viewport.width),
    height: Math.min(height, viewport.height),
  };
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
  // The compact phone run also exercises several visible end-turn/handoff and
  // Tavern screens to create real carousel overflow; allow time for its extra
  // canvas captures while keeping the other viewport budgets unchanged.
  if (testInfo.project.name === 'phone-compact-chromium') test.setTimeout(180000);
  const errors = [], failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
  page.on('requestfailed', failed => failures.push(`${failed.method()} ${failed.url()}: ${failed.failure()?.errorText}`));
  page.on('response', response => { if (response.status() >= 400) failures.push(`HTTP ${response.status()} ${response.url()}`); });
  const viewport = page.viewportSize();
  const portrait = viewport.height > viewport.width;
  const touch = testInfo.project.use.hasTouch;
  const input = async (x, y) => touch ? page.touchscreen.tap(x, y) : page.mouse.click(x, y);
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
    const canvasBox = await canvas.boundingBox();
    expect(canvasBox).not.toBeNull();

    const menuShot = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-startup-menu`, { body: menuShot, contentType: 'image/png' });
    const newGamePoint = {
      x: viewport.width * 0.5,
      y: viewport.height * (portrait ? 0.45 : 0.44),
    };
    await expect.poll(() => brightTextPixels(page, centeredTextClip(viewport, newGamePoint)))
      .toBeGreaterThan(35);
    // Browser touch emulation is unreliable for these two canvas-only startup
    // dialogs in compact Chromium and landscape WebKit. Use a visible mouse
    // click here; the compact profile still exercises real touch input below
    // with its CDP roster drag.
    await page.mouse.click(canvasBox.x + newGamePoint.x, canvasBox.y + newGamePoint.y);
    const extraSmallPoint = {
      x: viewport.width * 0.5,
      y: viewport.height * (portrait ? 0.445 : 0.385),
    };
    await expect.poll(() => brightTextPixels(page, centeredTextClip(viewport, extraSmallPoint, 270, 46)), { timeout: 15000 })
      .toBeGreaterThan(80);
    const setupShot = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-campaign-setup`, { body: setupShot, contentType: 'image/png' });
    await page.mouse.click(canvasBox.x + extraSmallPoint.x, canvasBox.y + extraSmallPoint.y);
    const skipPoint = portrait
      ? { x: viewport.width * 0.67, y: viewport.height * (viewport.width > 600 ? 0.64 : 0.60) }
      : { x: viewport.width * 0.60, y: viewport.height * 0.74 };
    await expect.poll(() => brightTextPixels(page, centeredTextClip(viewport, skipPoint, 220, 48)), { timeout: 15000 })
      .toBeGreaterThan(60);
    const introShot = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-campaign-introduction`, { body: introShot, contentType: 'image/png' });
    await input(canvasBox.x + skipPoint.x, canvasBox.y + skipPoint.y);
    await expect.poll(async () => imageDifference(page, introShot, await canvas.screenshot({ scale: 'css' })), { timeout: 30000 })
      .toBeGreaterThan(1000);
    verified.state = 'campaign map entered by visible UI input';

    // Derive dial cell centers from rendered label pixels. This accommodates
    // Godot canvas scaling on compact portrait viewports.
    const map = await attachCanvas(testInfo, canvas, `${testInfo.project.name}-map`);
    // Select the visible starting hero before examining enabled movement controls.
    const heroPoint = {
      x: Math.min(40, viewport.width * 0.10),
      y: portrait ? (viewport.width > 600 ? 260 : Math.round(130 * viewport.width / 390)) : (viewport.height > 500 ? 260 : 150),
    };
    await input(canvasBox.x + heroPoint.x, canvasBox.y + heroPoint.y);
    const selectedMap = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-hero-selected`, { body: selectedMap, contentType: 'image/png' });
    const heroFeedbackCrop = {
      x: Math.max(0, Math.round(heroPoint.x - 32)),
      y: Math.max(0, Math.round(heroPoint.y - 32)),
      width: Math.min(64, viewport.width),
      height: Math.min(64, viewport.height),
    };
    expect(await imageDifference(page, map, selectedMap, heroFeedbackCrop)).toBeGreaterThan(0);
    verified.heroPortraitTap = 'visible portrait tapped and local pixels changed; selected hero identity/state NOT VERIFIED';
    verified.heroSemanticSelection = 'NOT VERIFIED: fresh-campaign map semantic region has no proxy children; aria-pressed identity is covered by the deterministic Continue fixture semantic suite.';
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
        await page.mouse.move(canvasBox.x + center.x, canvasBox.y + center.y);
        await page.mouse.down();
        await page.waitForTimeout(60);
        const pressed = await canvas.screenshot({ scale: 'css' });
        if (await imageDifference(page, dialBase, pressed, crop) > 0) verified.directionPressFeedback++;
        await page.mouse.move(canvasBox.x + viewport.width - 2, canvasBox.y + viewport.height / 2);
        await page.mouse.up();
      }
    }
    expect(verified.directionLabelsVisible).toBe(8);
    expect(dialCenters.every(center => center.x < viewport.width && center.y < viewport.height)).toBe(true);
    const mapAfterDialPresses = await canvas.screenshot({ scale: 'css' });
    await testInfo.attach(`${testInfo.project.name}-dial-targets`, { body: mapAfterDialPresses, contentType: 'image/png' });

    // Select the visible starting hero, then use one enabled direction. A map
    // crop change is visual evidence of a response; it does not prove hidden IDs.
    const roster = { x: 8, y: heroPoint.y - 44, width: viewport.width - 16, height: 96 };
    const mapCrop = portrait
      ? { x: 0, y: Math.round(viewport.height * 0.27), width: viewport.width, height: Math.round(viewport.height * 0.43) }
      : { x: Math.round(viewport.width * 0.28), y: Math.round(viewport.height * 0.16), width: Math.round(viewport.width * 0.68), height: Math.round(viewport.height * 0.58) };
    const mapBeforeMove = selectedMap;
    for (const center of dialCenters) {
      await input(canvasBox.x + center.x, canvasBox.y + center.y);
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
    const dragY = canvasBox.y + heroPoint.y;
    const dragStartX = canvasBox.x + Math.min(130, viewport.width - 20);
    await page.mouse.move(dragStartX, dragY);
    await page.mouse.down();
    await page.mouse.move(canvasBox.x + 20, dragY, { steps: 8 });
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
        await input(canvasBox.x + viewport.width - 48, canvasBox.y + 35);
        screen = await waitForScreenChange(screen); // unfinished-actions warning
        await input(canvasBox.x + 423, canvasBox.y + 292);
        screen = await waitForScreenChange(screen); // handoff
        await input(canvasBox.x + 356, canvasBox.y + 222);
        screen = await waitForScreenChange(screen); // next active turn
        await input(canvasBox.x + viewport.width - 48, canvasBox.y + 35);
        screen = await waitForScreenChange(screen);
        await input(canvasBox.x + 423, canvasBox.y + 292);
        screen = await waitForScreenChange(screen);
        await input(canvasBox.x + 356, canvasBox.y + 222);
        screen = await waitForScreenChange(screen); // return to map turn
        const rosterBeforeHire = await canvas.screenshot({ scale: 'css' });
        await input(canvasBox.x + 390, canvasBox.y + 128);
        screen = await waitForScreenChange(screen); // settlement detail
        await input(canvasBox.x + 420, canvasBox.y + 345);
        screen = await waitForScreenChange(screen); // Tavern
        await input(canvasBox.x + 350, canvasBox.y + 255);
        screen = await waitForScreenChange(screen); // hire confirmation
        await input(canvasBox.x + 490, canvasBox.y + 265);
        screen = await waitForScreenChange(screen); // settlement detail
        await input(canvasBox.x + 740, canvasBox.y + 345);
        screen = await waitForScreenChange(screen); // map
        const rosterAfterHire = await canvas.screenshot({ scale: 'css' });
        const rosterClip = { x: 0, y: 65, width: 360, height: 140 };
        const mapClip = { x: 280, y: 65, width: 300, height: 210 };
        const rosterChangeAfterHire = await imageDifference(page, rosterBeforeHire, rosterAfterHire, rosterClip);
        const rosterBeforeDrag = rosterAfterHire;
        await page.mouse.move(canvasBox.x + 280, canvasBox.y + heroPoint.y);
        await page.mouse.down();
        await page.mouse.move(canvasBox.x + 35, canvasBox.y + heroPoint.y, { steps: 10 });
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
      await input(canvasBox.x + 205, canvasBox.y + 95);
      await page.waitForTimeout(250);
      const afterSettlementTap = await canvas.screenshot({ scale: 'css' });
      verified.compactSettlementTapPixelChange = await imageDifference(page, beforeSettlementTap, afterSettlementTap);
      const compactSettlementPath = testInfo.outputPath('compact-settlement-tap-result.png');
      await fs.writeFile(compactSettlementPath, afterSettlementTap);
      await testInfo.attach('compact-settlement-tap-result', { path: compactSettlementPath, contentType: 'image/png' });
      await input(canvasBox.x + 178, canvasBox.y + 488);
      await page.waitForTimeout(250);
      const compactTavernPath = testInfo.outputPath('compact-tavern-result.png');
      const compactTavernShot = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactTavernPath, compactTavernShot);
      await testInfo.attach('compact-tavern-result', { path: compactTavernPath, contentType: 'image/png' });
      verified.compactTavernPixelChange = await imageDifference(page, afterSettlementTap, compactTavernShot);
      await input(canvasBox.x + 205, canvasBox.y + 324); // Tavern Done
      await page.waitForTimeout(200);
      await input(canvasBox.x + 180, canvasBox.y + 532); // settlement Done
      await page.waitForTimeout(200);
      await input(canvasBox.x + 288, canvasBox.y + 18); // End Turn
      await page.waitForTimeout(300);
      const compactEndTurnPath = testInfo.outputPath('compact-end-turn-result.png');
      const compactEndTurnShot = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactEndTurnPath, compactEndTurnShot);
      await testInfo.attach('compact-end-turn-result', { path: compactEndTurnPath, contentType: 'image/png' });
      await input(canvasBox.x + 160, canvasBox.y + 340); // Confirm End Turn
      await page.waitForTimeout(400);
      const compactHandoffPath = testInfo.outputPath('compact-handoff-result.png');
      const compactHandoffShot = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactHandoffPath, compactHandoffShot);
      await testInfo.attach('compact-handoff-result', { path: compactHandoffPath, contentType: 'image/png' });
      await input(canvasBox.x + 120, canvasBox.y + 296); // Ready
      await page.waitForTimeout(500);
      const compactNextTurnPath = testInfo.outputPath('compact-next-turn-result.png');
      const compactNextTurnShot = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactNextTurnPath, compactNextTurnShot);
      await testInfo.attach('compact-next-turn-result', { path: compactNextTurnPath, contentType: 'image/png' });
      await input(canvasBox.x + 288, canvasBox.y + 18);
      await page.waitForTimeout(250);
      await input(canvasBox.x + 160, canvasBox.y + 340);
      await page.waitForTimeout(400);
      await input(canvasBox.x + 120, canvasBox.y + 296);
      await page.waitForTimeout(500);
      const compactFollowingTurnPath = testInfo.outputPath('compact-following-turn-result.png');
      const compactFollowingTurnShot = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactFollowingTurnPath, compactFollowingTurnShot);
      await testInfo.attach('compact-following-turn-result', { path: compactFollowingTurnPath, contentType: 'image/png' });
      await input(canvasBox.x + 205, canvasBox.y + 95); // Human Capital
      await page.waitForTimeout(200);
      await input(canvasBox.x + 178, canvasBox.y + 488); // Tavern
      await page.waitForTimeout(250);
      const compactTavernDay2Path = testInfo.outputPath('compact-tavern-day2.png');
      const compactTavernDay2 = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactTavernDay2Path, compactTavernDay2);
      await testInfo.attach('compact-tavern-day2', { path: compactTavernDay2Path, contentType: 'image/png' });
      await input(canvasBox.x + 120, canvasBox.y + 324); // Hire Hero
      await page.waitForTimeout(250);
      const compactHireConfirmPath = testInfo.outputPath('compact-hire-confirm.png');
      const compactHireConfirm = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactHireConfirmPath, compactHireConfirm);
      await testInfo.attach('compact-hire-confirm', { path: compactHireConfirmPath, contentType: 'image/png' });
      await input(canvasBox.x + 201, canvasBox.y + 324); // Tavern Done
      await page.waitForTimeout(200);
      await input(canvasBox.x + 160, canvasBox.y + 532); // Settlement Done
      await page.waitForTimeout(250);
      const compactMapAfterHirePath = testInfo.outputPath('compact-map-after-second-hero.png');
      const compactMapAfterHire = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactMapAfterHirePath, compactMapAfterHire);
      await testInfo.attach('compact-map-after-second-hero', { path: compactMapAfterHirePath, contentType: 'image/png' });
      const compactRoster = { x: 0, y: 65, width: 320, height: 90 };
      const compactMapCrop = { x: 100, y: 145, width: 160, height: 150 };
      verified.compactRosterChangeAfterHire = await imageDifference(page, beforeSettlementTap, compactMapAfterHire, compactRoster);
      const trailingCardEdge = { x: 270, y: 65, width: 50, height: 80 };
      verified.trailingCardEdgePixelsBeforeHire = await lightPixels(page, beforeSettlementTap, trailingCardEdge);
      verified.trailingCardEdgePixelsAfterHire = await lightPixels(page, compactMapAfterHire, trailingCardEdge);
      expect(verified.trailingCardEdgePixelsAfterHire).toBeGreaterThan(verified.trailingCardEdgePixelsBeforeHire + 5);
      const touch = await page.context().newCDPSession(page);
      const startX = canvasBox.x + 300, endX = canvasBox.x + 20, dragY = canvasBox.y + 105;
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
      const compactMapAfterRosterDrag = await canvas.screenshot({ scale: 'css' });
      await fs.writeFile(compactMapAfterRosterDragPath, compactMapAfterRosterDrag);
      await testInfo.attach('compact-map-after-second-hero-drag', { path: compactMapAfterRosterDragPath, contentType: 'image/png' });
      verified.compactRosterChangeAfterDrag = await imageDifference(page, compactMapAfterHire, compactMapAfterRosterDrag, compactRoster);
      verified.compactMapChangeAfterDrag = await imageDifference(page, compactMapAfterHire, compactMapAfterRosterDrag, compactMapCrop);
      verified.compactRosterOverflow = 'visible after the second hero hire: trailing settlement card is clipped at the right edge';
      verified.compactPopulatedRosterDrag = verified.compactRosterChangeAfterDrag > 20 && verified.compactMapChangeAfterDrag < 800
        ? 'PASS: roster crop changed and map crop stayed stable after horizontal drag'
        : 'NOT VERIFIED: drag produced no isolated roster scroll evidence';
      verified.carouselOverflowObserved = verified.compactRosterChangeAfterDrag > 20 && verified.compactMapChangeAfterDrag < 800;
      verified.carouselDrag = verified.compactPopulatedRosterDrag;
      verified.blocked = verified.blocked.filter(item => !item.includes('begins with too few roster cards'));
      verified.blocked.push('The deterministic campaign begins without overflow; this compact-profile evidence populates a second hero through the visible Tavern before testing horizontal scroll. Other profiles were not populated for overflow testing.');
      expect(verified.compactRosterChangeAfterDrag).toBeGreaterThan(20);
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
      touchEmulation: touch,
      exactDeployedSha: remote ? process.env.WARLORDS_EXPECTED_SHA : null,
      localExportPackageSha: remote ? null : '86b9acb11d9b0dea9359bfaea6ef05b479e117ba',
      verified,
      visiblePixelEvidenceLimit: 'Canvas pixel changes supplement visible input. They do not prove selected entity IDs, authoritative movement state, or camera restoration. Fresh-campaign profile entry did not expose semantic proxy children; hero identity is covered separately by the deterministic Continue fixture suite.',
      mapCropDifferenceAfterCarouselDrag: mapDragDifference,
      rosterCropDifferenceAfterCarouselDrag: rosterDragDifference,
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
