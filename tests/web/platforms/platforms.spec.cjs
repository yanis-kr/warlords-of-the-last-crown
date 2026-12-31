// The same campaign on every kind of screen (TAD v0.15): iPad in both orientations, desktop and Android Chrome.
// Emulated browsers, not physical devices. Taps and clicks are real input at the place the game draws; none is repeated.
const { test, expect } = require('@playwright/test');
const { openGame } = require('../helpers/portrait.cjs');
const { closeFirstTip, controlNames, tapControl } = require('../helpers/menu.cjs');
const { gesture } = require('../acceptance/helpers.cjs');

test('@platform a campaign opens, moves and manages on this screen', async ({ page, request, hasTouch }, testInfo) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  // The emulated WebKit driver prints these two for the game's meshes; the iPhone acceptance suite allows them too.
  const DRIVER_NOISE = /^WebGL: INVALID_OPERATION: (bindBuffer: element array buffers can not be bound to a different target|bufferSubData: no buffer)$/;
  page.on('console', message => { if (message.type() === 'error' && !DRIVER_NOISE.test(message.text())) errors.push(message.text()); });
  const mouse = !hasTouch;
  const frame = await openGame(page, request);
  const mirror = frame.locator('#wotlc-visible-controls');
  // A test machine draws large screens without a GPU at a few frames per second: wait for frames as well as for time.
  const drawn = async (wait, frames = 5) => {
    await page.waitForTimeout(wait);
    await frame.locator('body').evaluate((_body, count) => new Promise(resolve => {
      const next = () => (count-- > 0 ? requestAnimationFrame(next) : resolve());
      next();
    }), frames);
  };
  const press = async (name, wait = 1200) => { await tapControl(page, frame, name, { mouse, wait: 0 }); await drawn(wait); };
  const named = async pattern => {
    const all = await controlNames(frame);
    const found = all.find(name => pattern.test(name));
    expect(found, `a control matching ${pattern} in ${JSON.stringify(all)}`).toBeTruthy();
    return found;
  };
  const shot = async name => testInfo.attach(`${name}.png`, {
    body: await page.screenshot({ path: testInfo.outputPath(`${name}.png`), scale: 'css' }), contentType: 'image/png' });
  const refresh = () => frame.locator('body').evaluate(() => window.wotlcRefreshTouchRects());
  // Where the game draws the map: the corner of square 0,0, the size of a square (points) and the selected army's square.
  const camera = async () => {
    await refresh();
    const value = (await mirror.getAttribute('data-map-camera')).split(',').map(Number);
    const { width, height } = page.viewportSize();
    return { x: value[0] * width, y: value[1] * height, cell: value[2] * width, army: { x: value[6], y: value[7] } };
  };
  const point = async tile => {
    const view = await camera();
    const x = view.x + (tile.x + 0.5) * view.cell, y = view.y + (tile.y + 0.5) * view.cell;
    await (mouse ? page.mouse.click(x, y) : page.touchscreen.tap(x, y));
    await drawn(1200);
  };
  // Everything on the open screen is inside the window and large enough for a finger.
  const fits = async screen => {
    await refresh();
    await page.waitForTimeout(300);
    const { width, height } = page.viewportSize();
    const wrong = await mirror.locator('button[data-rect]').evaluateAll((buttons, [W, H]) => buttons.map(b => {
      const [x, y, w, h, clipped] = b.getAttribute('data-rect').split(',').map(Number);
      return { name: b.getAttribute('aria-label'), x: x * W, y: y * H, w: w * W, h: h * H, clipped };
    }).filter(c => !c.clipped && c.w > 0
      && (c.x < -1 || c.y < -1 || c.x + c.w > W + 1 || c.y + c.h > H + 1 || Math.min(c.w, c.h) < 43.5)), [width, height]);
    expect(wrong, `${screen}: controls outside the window or under 44 points`).toEqual([]);
  };

  await press('New Campaign');
  await fits('new campaign');
  await press('Start Campaign', 1500);
  await press('Skip Introduction', 400);
  await fits('skip the story');
  await press('OK', 2500);
  await closeFirstTip(page, frame, { mouse });
  await fits('map');
  await shot('map');

  await test.step('the place buttons of the hero in the capital', async () => {
    await press('Aldric · 1');
    expect(await controlNames(frame)).toEqual(expect.arrayContaining(['Enter City', 'Recruit']));
    await fits('place buttons');
    await shot('place-buttons');
    await press('Recruit');
    expect(await controlNames(frame), 'Recruit opens the Recruit tab').toContain('More Spearmen');
    await press('Back to map');
  });

  await test.step('select a hero and move', async () => {
    await press('Aldric · 1');
    const view = await camera();
    expect(view.cell, 'a map square has about the size it has on a phone').toBeGreaterThan(40);
    expect(view.cell).toBeLessThan(125);
    const from = view.army;
    const goal = { x: from.x + 2, y: from.y }; // along the road from the gate of the capital
    await point(goal);
    expect((await camera()).army, 'the first tap only shows the way').toEqual(from);
    await point(goal);
    await expect.poll(async () => (await camera()).army, { timeout: 8000 }).toEqual(goal);
  });

  await test.step('zoom and drag the map', async () => {
    const { width, height } = page.viewportSize();
    const [mx, my] = [width / 2, height / 2];
    const near = await camera();
    if (mouse) {
      await page.mouse.move(mx, my);
      await page.mouse.wheel(0, -240);
      await drawn(700);
    } else {
      const spread = Array.from({ length: 8 }, (_, i) => 70 + 10 * (i + 1));
      await gesture(page, [['touchstart', [[1, mx - 70, my], [2, mx + 70, my]]],
        ...spread.map(d => ['touchmove', [[1, mx - d, my], [2, mx + d, my]]]),
        ['touchend', [[1, mx - 150, my], [2, mx + 150, my]], 400]]);
    }
    const close = await camera();
    expect(close.cell, 'the wheel or two fingers zoom in').toBeGreaterThan(near.cell);
    if (mouse) {
      await page.mouse.down();
      await page.mouse.move(mx - 120, my - 80, { steps: 8 });
      await page.mouse.up();
    } else {
      await gesture(page, [['touchstart', [[1, mx, my]]],
        ...Array.from({ length: 8 }, (_, i) => ['touchmove', [[1, mx - 15 * (i + 1), my - 10 * (i + 1)]]]),
        ['touchend', [[1, mx - 120, my - 80]], 400]]);
    }
    await drawn(500);
    const after = await camera();
    expect(Math.abs(after.x - close.x) + Math.abs(after.y - close.y), 'dragging moves the map').toBeGreaterThan(30);
    expect(after.cell).toBeCloseTo(close.cell, 1);
    expect(after.army, 'and nothing else').toEqual(near.army);
  });

  await test.step('hero, city, recruit and build screens', async () => {
    await press('Hero and army details');
    await fits('hero');
    await shot('hero');
    await press('Close');
    await press(await named(/^(?!Manage ).*Capital/));
    await press(await named(/^Manage .*Capital$/));
    await fits('city');
    await shot('city');
    await press('Recruit tab');
    await fits('recruit');
    await shot('recruit');
    await press('Build tab');
    await fits('build');
    await shot('build');
    await press('Back to map');
  });

  if (testInfo.project.metadata.rotates) await test.step('turning the device keeps the campaign, the selection and the open screen', async () => {
    const before = await camera();
    const { width, height } = page.viewportSize();
    for (const [name, w, h] of [['turned', height, width], ['turned back', width, height]]) {
      await page.setViewportSize({ width: w, height: h });
      await drawn(1500);
      await expect(page.locator('#rotate-notice')).toBeHidden();
      await fits(name);
      await shot(name.replace(' ', '-'));
      expect((await camera()).army).toEqual(before.army);
    }
    await press('Aldric · 1'); // the city screen cleared the selection
    await press('Hero and army details');
    for (const [w, h] of [[height, width], [width, height]]) {
      await page.setViewportSize({ width: w, height: h });
      await drawn(1500);
      await fits('hero, turned');
    }
    await press('Close'); // the hero screen is still open
  });

  expect(errors).toEqual([]);
});
