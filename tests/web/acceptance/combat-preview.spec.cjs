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

for (const [w, h] of [[375, 667], [430, 932]]) {
  test(`@acceptance combat preview at ${w}x${h}: direct attack, guarded squares, interrupted route, ordinary move`, async ({ page, request }, testInfo) => {
    const fixture = path.resolve(__dirname, '../../../build/test-fixtures/combat-preview.save');
    test.skip(!fs.existsSync(fixture), 'combat-preview fixture not generated');
    const project = page.viewportSize();
    test.skip(project.width !== w, 'runs once per iPhone size, in the matching project');
    await page.setViewportSize({ width: 390, height: 664 }); // the fixture seeding flow is laid out for 390x664, then resized
    await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width: w, height: h } });
    const size = H.sizeOf(page);
    const s = { page, frame: page.frames().find(f => f !== page.mainFrame()) || page.mainFrame(), size, testInfo, shots: [], errors: [] };
    s.frame = await (async () => { for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) return f; return page.mainFrame(); })();
    s.region = s.frame.getByRole('region', { name: 'Adventure map' });
    const step = async (title, body) => { try { const out = await test.step(title, body); record(s, title, 'pass'); return out; } catch (e) { record(s, title, 'fail', String(e.message).split('\n')[0]); throw e; } };
    const at = (dx, dy) => [size.layout.cx + dx * size.layout.tile, size.layout.cy + dy * size.layout.tile];
    const heroTile = H.tileXY(page, { x: 5, y: 5 });
    const names = async () => (await H.visibleControls(s)).map(c => c.name);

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
      expect(await names(), 'the first tap must not open the attack confirmation').not.toContain('Approach and attack');
      await H.strictTap(s, target, 'East Guard (second tap)');
      await H.shot(s, '52-direct-attack-confirm');
      expect(await names(), 'the second tap opens the attack confirmation').toEqual(expect.arrayContaining(['Cancel', 'Approach and attack']));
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
      const beyond = await swordPixels(page, at(3, -2), size.layout.tile);
      await H.strictTap(s, at(3, -2), 'destination beyond the East Guard zone edge');
      await H.shot(s, '53-interrupted-route-preview');
      expect(await swordPixels(page, at(2, -1), size.layout.tile) - interrupted, 'swords where the route is interrupted').toBeGreaterThan(80);
      expect(await swordPixels(page, at(3, -2), size.layout.tile) - beyond, 'no swords beyond the interruption').toBeLessThan(80);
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
}
