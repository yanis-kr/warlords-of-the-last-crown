// v0.11 correction #503: tapping a map square that would trigger combat previews the route with a crossed-swords
// marker (first tap) and only the second tap confirms. Covers a direct attack, an adjacent guarded square, a route
// interrupted by combat and ordinary movement. Combat is decided by the engine (GameState.preview_combat_route);
// the browser only checks what the player sees plus the authoritative save.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');

test.setTimeout(300000);

// Count pixels of the crossed-swords asset's steel and gold in a square window; the asset is the only place the
// map uses this steel tone, so a marker shows up as hundreds of matching pixels and an empty tile as almost none.
async function swordPixels(page, [cx, cy], tile) {
  const png = await page.screenshot();
  return page.evaluate(async ([src, x, y, half]) => {
    const i = new Image(); i.src = src; await i.decode();
    const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
    const ctx = c.getContext('2d', { willReadFrequently: true }); ctx.drawImage(i, 0, 0);
    const scale = i.width / window.innerWidth;
    const d = ctx.getImageData(Math.max(0, Math.round((x - half) * scale)), Math.max(0, Math.round((y - half) * scale)), Math.round(half * 2 * scale), Math.round(half * 2 * scale)).data;
    let steel = 0;
    for (let k = 0; k < d.length; k += 4) if (Math.abs(d[k] - 196) < 22 && Math.abs(d[k + 1] - 206) < 22 && Math.abs(d[k + 2] - 218) < 22) steel += 1;
    return steel;
  }, [`data:image/png;base64,${png.toString('base64')}`, cx, cy, tile * 0.5]);
}

// Pixels of one colour (within a tolerance) in a rectangle of the screenshot, in CSS pixels.
async function colorPixels(page, rect, [r, g, b], tolerance = 18) {
  const png = await page.screenshot();
  return page.evaluate(async ([src, box, want, tol]) => {
    const i = new Image(); i.src = src; await i.decode();
    const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
    const ctx = c.getContext('2d', { willReadFrequently: true }); ctx.drawImage(i, 0, 0);
    const k = i.width / window.innerWidth;
    const d = ctx.getImageData(Math.round(box.x * k), Math.round(box.y * k), Math.round(box.width * k), Math.round(box.height * k)).data;
    let n = 0;
    for (let q = 0; q < d.length; q += 4) if (Math.abs(d[q] - want[0]) < tol && Math.abs(d[q + 1] - want[1]) < tol && Math.abs(d[q + 2] - want[2]) < tol) n += 1;
    return n;
  }, [`data:image/png;base64,${png.toString('base64')}`, rect, [r, g, b], tolerance]);
}

{
  // One test per project: the iPhone size comes from the project's viewport, so nothing is skipped.
  test('@acceptance combat preview: direct attack, guarded squares, interrupted route, ordinary move', async ({ page, request }, testInfo) => {
    const fixture = path.resolve(__dirname, '../../../build/test-fixtures/combat-preview.save');
    expect(fs.existsSync(fixture), 'combat-preview fixture must be generated (generate_browser_campaign_save.gd)').toBe(true);
    const { width: w, height: h } = page.viewportSize();
    await page.setViewportSize({ width: 390, height: 664 }); // the fixture seeding flow is laid out for 390x664, then resized
    await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
    const size = H.sizeOf(page);
    const s = { page, frame: page.frames().find(f => f !== page.mainFrame()) || page.mainFrame(), size, testInfo, shots: [], errors: [] };
    s.frame = await (async () => { for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) return f; return page.mainFrame(); })();
    s.region = s.frame.getByRole('region', { name: 'Adventure map' });
    const step = async (title, body) => { try { const out = await test.step(title, body); record(s, title, 'pass'); return out; } catch (e) { record(s, title, 'fail', String(e.message).split('\n')[0]); throw e; } };
    // The camera stays inside this fixture's map, so the hero is not at the screen centre; measured per size.
    const heroY = { 375: 315, 390: 349, 430: 349 }[w];
    const at = (dx, dy) => [size.layout.cx + dx * size.layout.tile, heroY + dy * size.layout.tile];
    const heroTile = at(0, 0);
    const names = async () => (await H.visibleControls(s)).map(c => c.name);
    const status = async () => (await s.region.getByRole('status').allTextContents()).join(' ');

    const baseline = await step('baseline: no battle fought, hero on its start tile', async () => {
      const a = await H.authoritative(s);
      expect(a.c.battle_count).toBe(0);
      await H.shot(s, '50-combat-fixture-start');
      return a;
    });

    await step('direct attack: first tap shows crossed swords where combat starts, second tap confirms', async () => {
      const target = at(3, 0);
      const marker = at(2, 0); // entering the guardian zone starts the battle on the adjacent square
      const markerBefore = await swordPixels(page, marker, size.layout.tile);
      const heroBefore = await swordPixels(page, at(0, 0), size.layout.tile);
      await H.strictTap(s, target, 'East Guard (first tap)');
      await H.shot(s, '51-direct-attack-preview');
      const markerDelta = await swordPixels(page, marker, size.layout.tile) - markerBefore;
      expect(markerDelta, 'crossed swords at the battle square').toBeGreaterThan(80);
      expect(Math.abs(await swordPixels(page, at(0, 0), size.layout.tile) - heroBefore), 'no swords on the hero square').toBeLessThan(markerDelta / 2);
      expect(await names(), 'the first tap must not open the attack confirmation').not.toContain('Attack Anyway');
      expect(await status(), 'the first tap names the forecast (#562)').toContain('Crushing Defeat');
      await H.strictTap(s, target, 'East Guard (second tap)');
      await H.shot(s, '52-direct-attack-confirm');
      expect(await names(), 'attacking into a sure defeat asks first').toEqual(expect.arrayContaining(['Cancel', 'Attack Anyway']));
      expect(await swordPixels(page, marker, size.layout.tile) - markerBefore, 'the marker is replaced by the confirmation').toBeLessThan(80);
    });

    await step('declining the attack leaves the campaign unchanged', async () => {
      await H.press(s, 'Cancel', { wait: 900 });
      const a = await H.authoritative(s);
      expect(a.c.battle_count).toBe(baseline.c.battle_count);
      expect(a.tile).toEqual(baseline.tile);
      expect(a.gold).toBe(baseline.gold);
    });

    await step('adjacent guarded square: entering a square next to the guard marks combat on that square', async () => {
      const square = at(2, 0);
      const before = await swordPixels(page, square, size.layout.tile);
      await H.strictTap(s, square, 'square adjacent to East Guard');
      await H.shot(s, '55-adjacent-guarded-preview');
      expect(await swordPixels(page, square, size.layout.tile) - before, 'swords on the guarded square itself').toBeGreaterThan(80);
      await H.strictTap(s, at(-2, 2), 'another square clears the combat preview');
      expect(await swordPixels(page, square, size.layout.tile) - before, 'the marker disappears').toBeLessThan(40);
    });

    await step('adjacent guarded square and interrupted route: swords on the square where combat occurs', async () => {
      const interrupted = await swordPixels(page, at(2, -1), size.layout.tile);
      await H.strictTap(s, at(3, -2), 'destination beyond the East Guard zone edge');
      await H.shot(s, '53-interrupted-route-preview');
      expect(await swordPixels(page, at(2, -1), size.layout.tile) - interrupted, 'swords where the route is interrupted').toBeGreaterThan(80);
      // The forecast label of the enemy above may lie on this square, so look for the marker's own red ring instead of
      // steel-colored pixels. The route line has the same red and arrives from below left, so only the upper right
      // quarter is read; the interrupted square proves that a ring is found there.
      const ring = ([x, y]) => colorPixels(page, { x, y: y - size.layout.tile / 2,
        width: size.layout.tile / 2, height: size.layout.tile / 2 }, [255, 138, 128]);
      expect(await ring(at(2, -1)), 'the battle marker has a red ring').toBeGreaterThan(60);
      expect(await ring(at(3, -2)), 'no battle marker beyond the interruption').toBeLessThan(10);
      // V-5: a route that ends in combat is drawn in the same red as a direct attack, never the yellow of an ordinary move.
      const mapBox = { x: 20, y: size.height * 0.18, width: size.width - 40, height: size.height * 0.5 };
      expect(await colorPixels(page, mapBox, [255, 138, 128]), 'combat route is red').toBeGreaterThan(40);
      const yellow = await colorPixels(page, mapBox, [255, 224, 138], 10);
      expect(yellow, `no yellow ordinary-move route on a combat route (found ${yellow})`).toBeLessThan(25);
    });

    await step('a weak guard: the first tap promises a victory and still does not attack', async () => {
      await H.strictTap(s, at(3, -3), 'North Guard (first tap)');
      await H.shot(s, '56-favourable-forecast');
      expect(await status()).toContain('Decisive Victory');
      expect(await names(), 'no dialog').not.toContain('Cancel');
    });

    await step('ordinary movement keeps the normal marker and moves on the second tap', async () => {
      const dest = at(-2, 2);
      const destBefore = await swordPixels(page, dest, size.layout.tile);
      await H.strictTap(s, dest, 'plain square (first tap)');
      await H.shot(s, '54-ordinary-preview');
      expect(await swordPixels(page, dest, size.layout.tile) - destBefore, 'no crossed swords for ordinary movement').toBeLessThan(40);
      await H.strictTap(s, dest, 'plain square (second tap)');
      const a = await H.authoritative(s);
      expect(a.tile).toEqual({ x: baseline.tile.x - 2, y: baseline.tile.y + 2 });
      expect(a.c.battle_count).toBe(0);
    });
  });

  // Only a browser answers the reduced-motion question, and a wrong answer type once ended that function silently: the
  // preference was ignored and both sides of a battle read "Defender" (#564). Engine tests cannot see this.
  for (const reducedMotion of ['no-preference', 'reduce']) {
    test(`@acceptance combat preview: the battle names attacker and defender with reduced motion ${reducedMotion}`, async ({ page, request }, testInfo) => {
      const fixture = path.resolve(__dirname, '../../../build/test-fixtures/combat-preview.save');
      const { width: w, height: h } = page.viewportSize();
      await page.emulateMedia({ reducedMotion });
      await page.setViewportSize({ width: 390, height: 664 });
      await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
      const size = H.sizeOf(page);
      const s = { page, frame: page.frameLocator('iframe[title="Game"]'), size, testInfo, shots: [], errors: [] };
      s.region = s.frame.getByRole('region', { name: 'Adventure map' });
      const guard = [size.layout.cx + 3 * size.layout.tile, { 375: 315, 390: 349, 430: 349 }[w] - 3 * size.layout.tile];
      await H.strictTap(s, guard, 'North Guard (first tap)');
      await H.strictTap(s, guard, 'North Guard (second tap)');
      const shown = s.region.getByRole('region', { name: 'Settlement details' });
      await expect(shown).toContainText('Victory', { timeout: 20000 });
      await H.shot(s, `57-battle-${reducedMotion}`);
      const text = await shown.innerText();
      expect(text).toMatch(/Attacker · 1 hero/);
      await expect(s.region, 'the preference reaches the battle').toHaveAttribute('data-battle-motion', reducedMotion === 'reduce' ? 'reduced' : 'full');
      expect(text.match(/Defender/g), 'one defender').toHaveLength(1);
    });
  }
}
