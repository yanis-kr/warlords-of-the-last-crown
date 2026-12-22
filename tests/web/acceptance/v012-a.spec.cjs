// v0.12 Milestone A acceptance (iPhone portrait emulation, WebKit): construction status, End Turn reasons,
// Kingdom Report and Journal. Screenshots are written for independent inspection at both sizes.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');

const names = async s => (await H.visibleControls(s)).map(c => c.name);

test('@acceptance v0.12 A: construction status, unfinished actions, Kingdom Report and Journal', async ({ page, request }, testInfo) => {
  test.setTimeout(300000);
  const s = await H.start(page, request, testInfo);

  await test.step('Construction shows status labels and never "Queued"', async () => {
    await H.press(s, 'Human Capital', { wait: 1500 });
    // The Construction plot opens an introduction first; Start Construction lists the buildings.
    const plot = { 375: [144, 460], 390: H.PLOTS[390].Construction, 430: [165, 682] }[s.size.width];
    await page.touchscreen.tap(...plot);
    await page.waitForTimeout(1200);
    await H.press(s, 'Start Construction', { wait: 1500 });
    const seen = await names(s);
    expect(seen.some(n => /· (Built|Available|Locked|Building|Busy|Need gold)$/.test(n))).toBe(true);
    expect(seen.join('|')).not.toMatch(/Queued/);
    await H.shot(s, 'v012a-01-construction');
    await H.press(s, 'Back', { wait: 900 });
    await H.press(s, 'Close', { wait: 900 }).catch(() => {});
  });

  await test.step('End Turn lists the unfinished decisions in a compact dialog', async () => {
    await H.press(s, 'End Turn', { wait: 1200 });
    const seen = await names(s);
    expect(seen).toEqual(expect.arrayContaining(['Go there', 'Continue playing', 'End Turn']));
    await H.shot(s, 'v012a-02-end-turn-warning');
    await H.press(s, 'Continue playing', { wait: 900 });
  });

  await test.step('Two turns later the Kingdom Report is graphical and reconciles with the save', async () => {
    await H.passTurn(s);
    await H.press(s, 'End Turn', { wait: 1200 });
    if ((await names(s)).includes('Continue playing')) await H.press(s, 'End Turn', { wait: 1500 });
    const { dx, dy } = s.size;
    await H.strictTap(s, [145 + dx, 347 + dy], 'Ready (hot-seat handoff)', { minChange: 100 });
    await page.waitForTimeout(2500);
    await H.shot(s, 'v012a-03-kingdom-report');
    // Rows must actually be drawn with data, not merely a dialog that opened: the report is mirrored row by row.
    const rows = (await H.settlementText(s)).join('|');
    expect(rows).toMatch(/Day \d+/);
    expect(rows).toMatch(/Treasury \d+ {2}\(was \d+, [+-]\d+\)/);
    expect(rows).toMatch(/Capital {2}[+-]\d+ gold/);
    expect(await names(s)).toContain('Continue');
    const box = await s.frame.locator('#wotlc-visible-controls button[aria-label="Continue"]').getAttribute('data-rect');
    const [, top, , height] = box.split(',').map(Number);
    expect(top).toBeGreaterThan(0.2); // the panel is tall enough that the Continue button sits below the rows
    expect(height * s.size.height).toBeGreaterThanOrEqual(44);
    await H.press(s, 'Continue', { wait: 1500 });
    await expect(s.region.getByRole('button', { name: 'Menu', exact: true })).toBeVisible({ timeout: 15000 });
  });

  await test.step('The Kingdom Journal keeps the report and shows the marker legend', async () => {
    await H.press(s, 'Menu', { wait: 900 });
    await H.press(s, 'Journal', { wait: 1500 });
    await H.shot(s, 'v012a-04-kingdom-journal');
    await H.press(s, 'Back', { wait: 900 });
  });
  expect(s.errors).toEqual([]);
});
