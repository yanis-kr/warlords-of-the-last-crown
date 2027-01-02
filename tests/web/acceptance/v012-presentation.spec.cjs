// v0.12 cleanup acceptance: the animated battle presenter (frames captured while it runs), skip and replay, the
// result/reward consistency against the saved campaign, the campaign victory summary and the Journal, at both
// iPhone portrait sizes. Fixtures come from tests/fixtures/generate_browser_presentation_saves.gd.
const fs = require('node:fs');
const path = require('node:path');
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { seedAndResumeRouteConsent } = require('../helpers/campaign-fixture.cjs');

test.setTimeout(420000);

async function resume(page, request, testInfo, fixtureName, expectMap = true) {
  const fixture = path.resolve(__dirname, `../../../build/test-fixtures/${fixtureName}.save`);
  expect(fs.existsSync(fixture), `${fixtureName} fixture must be generated`).toBe(true);
  const { width, height } = page.viewportSize();
  await page.setViewportSize({ width: 390, height: 664 });
  await seedAndResumeRouteConsent(page, { request, fixtureBytes: [...fs.readFileSync(fixture)], testInfo, finalViewport: { width, height }, expectMap });
  const size = H.sizeOf(page);
  let frame = page.mainFrame();
  for (const f of page.frames()) if (await f.locator('#wotlc-visible-controls').count()) frame = f;
  return { page, frame, size, testInfo, shots: [], errors: [], region: frame.getByRole('region', { name: 'Adventure map' }) };
}

const names = async s => (await H.visibleControls(s)).map(c => c.name);
const heroY = s => ({ 375: 367, 390: 376, 430: 400 }[s.size.width]);
const at = (s, dx, dy) => [s.size.layout.cx + dx * s.size.layout.tile, heroY(s) + dy * s.size.layout.tile];

// Heading, then each side's text block, as mirrored from the drawn battle presenter.
const battleText = async s => (await H.settlementText(s)).join('\n');
const roundOf = text => { const m = /Round (\d+) \/ (\d+)/.exec(text); return m ? Number(m[1]) : (/^(.+ (wins|holds|captured)|Both forces defeated)$/.test(text.split('\n')[0]) ? 99 : 0); };
const left = (text, troop, side) => { // "Archers · 6 left of 8" for side 0 (first match) or 1 (second)
  const all = [...text.matchAll(new RegExp(troop + " · ([0-9]+) left of ([0-9]+)", "g"))];
  return all[side] ? Number(all[side][1]) : null;
};
const reward = text => { const m = /Battle reward · (\d+) gold/.exec(text); return m ? Number(m[1]) : 0; };
const finalOf = text => {
  const f = { spearmen: left(text, 'Spearmen', 0), archers: left(text, 'Archers', 0), enemy: left(text, 'Spearmen', 1), reward: reward(text) };
  expect(f.spearmen !== null && f.archers !== null && f.enemy !== null, `battle text must list both rosters: ${text}`).toBe(true);
  return f;
};

async function startBattle(s) {
  await H.strictTap(s, at(s, 3, 0), 'East Guard (first tap)');
  // The forecast is a likely victory, so the second tap attacks without a dialog (#562).
  await H.strictTap(s, at(s, 3, 0), 'East Guard (second tap)');
}
async function untilFinished(s, timeout = 20000) {
  await expect.poll(async () => roundOf(await battleText(s)), { timeout, intervals: [100] }).toBe(99);
}

test('@acceptance battle presenter: animated frames, changing quantities, result and reward consistency', async ({ page, request }, testInfo) => {
  const s = await resume(page, request, testInfo, 'battle-presentation');
  const before = await H.authoritative(s);
  await startBattle(s);
  const { width, height } = s.size;
  const clip = { x: 0, y: Math.round(height * 0.28), width, height: Math.round(height * 0.28) }; // the troop stage
  const frames = [];
  const rounds = new Map();
  const started = Date.now();
  while (Date.now() - started < 12000) {
    const png = await page.screenshot({ clip });
    const text = await battleText(s);
    frames.push(png.toString('base64'));
    const round = roundOf(text);
    if (!rounds.has(round)) rounds.set(round, { text, frame: png });
    if (round === 99) break;
  }
  const order = [...rounds.keys()];
  expect(order.filter(r => r < 99).length, 'rounds shown one after another').toBeGreaterThanOrEqual(3);
  // Frames inside one round differ from each other: the tiles are moving, not only swapping at round boundaries.
  const distinct = new Set(frames).size;
  expect(distinct, `animation frames captured (${frames.length}), distinct ${distinct}`).toBeGreaterThan(order.length);
  // Quantities change as rounds advance and never increase.
  const series = order.filter(r => r > 0 && r < 99).map(r => finalOf(rounds.get(r).text));
  const totals = series.map(f => f.spearmen + f.archers);
  expect(new Set(totals).size, `the player troop quantities change during playback: ${JSON.stringify(series)} rounds ${JSON.stringify(order)}`).toBeGreaterThan(1);
  for (let i = 1; i < totals.length; i += 1) expect(totals[i]).toBeLessThanOrEqual(totals[i - 1]);
  const mid = rounds.get(order.filter(r => r > 0 && r < 99)[1]);
  fs.mkdirSync(path.join(H.OUT, `${width}x${height}`), { recursive: true });
  for (const [n, entry] of [['mid', mid], ['final', rounds.get(99)]]) {
    if (entry && entry.frame) fs.writeFileSync(path.join(H.OUT, `${width}x${height}`, `v012p-battle-frame-${n}.png`), entry.frame);
  }
  await untilFinished(s);
  await H.shot(s, 'v012p-01-battle-result');
  for (const c of await H.touchRegions(s)) {
    if (c.disabled || c.clipped || !c.w || !c.h) continue;
    expect(c.h, `${c.name} touch height`).toBeGreaterThanOrEqual(43.5);
  }
  const result = finalOf(await battleText(s));
  expect(result.reward, 'the result lists a battle reward').toBeGreaterThan(0);
  expect(await names(s)).toEqual(expect.arrayContaining(['Skip to result', 'Replay', '2x', 'Done']));
  await H.press(s, 'Done', { wait: 1500 });
  const after = await H.authoritative(s);
  expect(after.gold, 'gold equals the reward shown once').toBe(before.gold + result.reward);
  expect(after.hero.army.troops.archers, 'survivors shown equal the saved army').toBe(result.archers);
  expect(after.hero.army.troops.spearmen || 0).toBe(result.spearmen);
  expect(after.c.battle_count).toBe(before.c.battle_count + 1);
  await H.shot(s, 'v012p-02-after-battle');
  expect(s.errors).toEqual([]);
});

test('@acceptance battle presenter: skip, 2x and replay end identically; the Journal keeps the battle', async ({ page, request }, testInfo) => {
  const s = await resume(page, request, testInfo, 'battle-presentation');
  const before = await H.authoritative(s);
  await startBattle(s);
  await H.press(s, 'Skip to result', { wait: 700 });
  const skipped = await battleText(s);
  expect(roundOf(skipped)).toBe(99);
  await H.shot(s, 'v012p-03-skipped');
  await H.press(s, 'Replay', { wait: 400 });
  expect(roundOf(await battleText(s)), 'Replay restarts from the first round').toBeLessThan(99);
  await H.shot(s, 'v012p-04-replaying');
  await H.press(s, 'Skip to result', { wait: 700 });
  expect(finalOf(await battleText(s))).toEqual(finalOf(skipped));
  await H.press(s, 'Replay', { wait: 300 });
  await H.press(s, '2x', { wait: 100 });
  await untilFinished(s);
  expect(finalOf(await battleText(s)), 'double speed ends in the same state').toEqual(finalOf(skipped));
  await H.press(s, 'Done', { wait: 1500 });
  const after = await H.authoritative(s);
  expect(after.gold, 'replay and skip never grant the reward again').toBe(before.gold + finalOf(skipped).reward);
  expect(after.c.battle_count).toBe(before.c.battle_count + 1);
  await H.press(s, 'Menu', { wait: 900 });
  await H.press(s, 'Journal', { wait: 1500 });
  await H.shot(s, 'v012p-05-journal-after-battle');
  expect(await names(s)).toContain('Back');
  await H.press(s, 'Back', { wait: 900 });
  expect(s.errors).toEqual([]);
});

test('@acceptance campaign victory summary at the end of a won campaign', async ({ page, request }, testInfo) => {
  const s = await resume(page, request, testInfo, 'campaign-victory', false);
  // The winning scene (#962) plays first and ends by itself.
  await expect.poll(() => names(s), { timeout: 30000 }).toContain('New Campaign');
  await page.waitForTimeout(500);
  await H.shot(s, 'v012p-06-victory-summary');
  const seen = await names(s);
  expect(seen).toEqual(expect.arrayContaining(['New Campaign', 'Hero Histories']));
  expect(seen.some(n => /Save/.test(n)), 'the summary offers saving the finished campaign').toBe(true);
  for (const c of await H.touchRegions(s)) {
    if (c.disabled || c.clipped || !c.w || !c.h) continue; // a control scrolled partly out of its box reports only its visible part
    expect(c.h, `${c.name} touch height`).toBeGreaterThanOrEqual(43.5);
  }
  expect(s.errors).toEqual([]);
});
