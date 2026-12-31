// v0.14 start screens (#609) on the primary profile (iPhone 14, 390x844, emulated WebKit): title, New Campaign,
// Settings and How to Play. Real taps on named controls; the campaign's choices are confirmed from the browser's save.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { openGame } = require('../helpers/portrait.cjs');
const { closeFirstTip, controlNames, skipStory, tapControl } = require('../helpers/menu.cjs');

const MENU = ['New Campaign', 'Hall of Fame', 'How to Play', 'Settings'];

async function open(page, request, testInfo) {
  test.skip(testInfo.project.name !== 'iphone14-390x844', 'primary profile only');
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  const s = { page, frame, region: frame, size: H.sizeOf(page), testInfo, shots: [], errors };
  await expect.poll(() => controlNames(frame), { timeout: 40000 }).toEqual(MENU);
  return s;
}

// Every control is at least 44 points high (rounded) and inside the screen's width.
async function comfortable(s, page) {
  for (const c of await H.touchRegions(s)) {
    if (c.clipped || !c.w || !c.h) continue;
    expect(c.h, `${page}: ${c.name} height`).toBeGreaterThanOrEqual(43.5);
    expect(c.w, `${page}: ${c.name} width`).toBeGreaterThanOrEqual(43.5);
    expect(c.x, `${page}: ${c.name} left edge`).toBeGreaterThanOrEqual(0);
    expect(c.x + c.w, `${page}: ${c.name} right edge`).toBeLessThanOrEqual(s.size.width + 0.5);
  }
}

test('@acceptance v0.14 start screens: every page opens, fits and leads back', async ({ page, request }, testInfo) => {
  const s = await open(page, request, testInfo);
  const visit = async (name, shot, holds) => {
    await tapControl(page, s.frame, name);
    const names = await controlNames(s.frame);
    for (const wanted of holds) expect(names, `${name} shows ${wanted}`).toContain(wanted);
    await comfortable(s, name);
    await H.shot(s, shot);
  };
  await comfortable(s, 'main menu');
  await H.shot(s, 'v014-menu-1-title');
  await visit('New Campaign', 'v014-menu-2-setup', ['Start Campaign', 'Back']);
  expect((await controlNames(s.frame)).join(' '), 'suspended choices stay out of sight').not.toMatch(/Civilization|Small Campaign|Generated/i);
  await tapControl(page, s.frame, 'Back');
  await visit('Settings', 'v014-menu-3-settings', ['Back']);
  await tapControl(page, s.frame, 'Back');
  await visit('How to Play', 'v014-menu-4-how-to-play', ['Guided Tutorial', 'Game Guide', 'The Legend', 'Back']);
  await visit('Game Guide', 'v014-menu-5-guide', ['Back']);
  await tapControl(page, s.frame, 'Back');
  await tapControl(page, s.frame, 'Back');
  await expect.poll(() => controlNames(s.frame)).toEqual(MENU);
  expect(s.errors).toEqual([]);
});

test('@acceptance v0.14 New Campaign: the choices reach the game, and replacing a save asks first', async ({ page, request }, testInfo) => {
  const s = await open(page, request, testInfo);
  await tapControl(page, s.frame, 'New Campaign');
  // Blue moves first, so a computer opens before Orange plays.
  for (const choice of ['Orange Kingdom: AI Normal', 'Orange Kingdom: AI Hard', 'Blue Kingdom: Human', 'All AI: Hard']) await tapControl(page, s.frame, choice, { wait: 400 });
  await H.shot(s, 'v014-menu-6-orange-hard');
  await tapControl(page, s.frame, 'Start Campaign', { wait: 300 });
  await expect(s.frame.getByText('Long ago, the First King united', { exact: false })).toBeAttached();
  // The pictures also turn by themselves (#927): a slow machine must not press Next on the second one.
  await tapControl(page, s.frame, 'Next', { wait: 300 });
  await expect(s.frame.getByText('When he died, every lord reached', { exact: false })).toBeAttached();
  await H.shot(s, 'v014-menu-7-introduction-2');
  // The next picture comes by itself after about six seconds, and stands still behind the question of Skip (#927).
  await expect(s.frame.getByText('At the Ancient Forge, its guardians', { exact: false })).toBeAttached({ timeout: 30000 });
  await tapControl(page, s.frame, 'Skip Introduction', { wait: 600 });
  await expect(s.frame.getByRole('button', { name: 'Show the story when a campaign starts' })).toHaveAttribute('aria-pressed', 'true');
  await H.shot(s, 'v014-menu-7-skip');
  await tapControl(page, s.frame, 'OK', { wait: 1500 });
  await closeFirstTip(page, s.frame);
  await expect(s.frame.getByRole('button', { name: 'End Turn', exact: true })).toBeVisible({ timeout: 60000 });
  await H.shot(s, 'v014-menu-8-first-turn');
  const saved = await H.authoritative(s);
  expect(saved.day).toBe(1);
  expect(saved.c.player, 'the person plays Orange').toBe(2);
  expect(Object.values(saved.c.ai_difficulties).map(Number), 'the computer plays Hard').toEqual([2]);
  const seats = JSON.stringify(saved.raw);
  await testInfo.attach('saved-campaign.json', { body: seats, contentType: 'application/json' });

  await page.reload();
  await expect(s.frame.locator('#status')).toBeHidden({ timeout: 90000 });
  await expect.poll(async () => (await controlNames(s.frame))[0], { timeout: 60000 }).toMatch(/^Continue Game/);
  await H.shot(s, 'v014-menu-9-continue');
  const before = await H.readSave(s.frame);

  // The choices are remembered; leaving the setup keeps the saved campaign.
  await tapControl(page, s.frame, 'New Campaign');
  await H.shot(s, 'v014-menu-10-remembered');
  await tapControl(page, s.frame, 'Back');
  expect((await H.readSave(s.frame)).stamp).toBe(before.stamp);

  // Another campaign goes to its own slot. Replacing a filled one needs confirmation.
  await tapControl(page, s.frame, 'New Campaign');
  for (const choice of ['Blue Kingdom: AI Hard', 'Orange Kingdom: Human']) await tapControl(page, s.frame, choice, { wait: 400 });
  await tapControl(page, s.frame, 'Start Campaign', { wait: 1500 });
  await skipStory(page, s.frame, { wait: 1500 });  // every new campaign opens with the story (#923)
  expect((await H.readSave(s.frame)).stamp, 'starting a campaign leaves the slot alone').toBe(before.stamp);
  await H.press(s, 'Menu');
  await H.shot(s, 'v014-menu-11-campaign-menu');
  const slots = async () => (await controlNames(s.frame)).filter(n => /^Slot \d · /.test(n));
  await tapControl(page, s.frame, 'Save Campaign', { wait: 600 });
  await expect.poll(slots).toEqual(['Slot 1 · Day 1 · Orange Kingdom', 'Slot 2 · Empty', 'Slot 3 · Empty']);
  await H.shot(s, 'v016-save-slots');
  await tapControl(page, s.frame, 'Slot 2 · Empty', { wait: 1500 });
  await expect(s.frame.locator('html')).toHaveAttribute('data-campaign-save', 'confirmed');
  const second = await H.readSave(s.frame, '.2');
  expect(second.state.campaign.player).toBe(1);
  await H.press(s, 'Menu');  // a save leads back to the map
  await tapControl(page, s.frame, 'Save Campaign', { wait: 600 });
  await tapControl(page, s.frame, 'Slot 2 · Day 1 · Blue Kingdom', { wait: 600 });
  await expect.poll(() => controlNames(s.frame)).toContain('Keep It');
  await H.shot(s, 'v014-menu-12-replace-question');
  await tapControl(page, s.frame, 'Keep It');
  expect((await H.readSave(s.frame, '.2')).stamp, 'Keep It keeps the save').toBe(second.stamp);
  await H.press(s, 'Menu');
  await tapControl(page, s.frame, 'Save Campaign', { wait: 600 });
  await tapControl(page, s.frame, 'Slot 2 · Day 1 · Blue Kingdom', { wait: 600 });
  await tapControl(page, s.frame, 'Replace Save', { wait: 1500 });
  await expect.poll(async () => (await H.readSave(s.frame, '.2')).stamp, { timeout: 15000 }).not.toBe(second.stamp);
  expect((await H.readSave(s.frame)).state, 'the Orange save in Slot 1 stays intact').toEqual(before.state);
  expect(s.errors).toEqual([]);
});
