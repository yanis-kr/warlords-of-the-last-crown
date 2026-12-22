// v0.13 primary profile (iPhone 14, 390x844, emulated WebKit): the default single-player campaign.
// New Campaign starts Extra Small, Human against the computer rival, with no setup screens and no pass-the-device screen.
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { openGame } = require('../helpers/portrait.cjs');

const only390 = testInfo => testInfo.project.name === 'iphone14-390x844';

test('New Campaign starts at once and the rival plays its own turn without a handoff', async ({ page, request }, testInfo) => {
  test.skip(!only390(testInfo), 'primary profile only');
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const frame = await openGame(page, request);
  // Main menu: Continue Campaign, New Campaign, How to Play, Settings (centred column).
  await H.centeredTap(page, [195, 323], 2500);
  await H.centeredTap(page, [260, 403], 3000);
  const endTurn = frame.getByRole('button', { name: 'End Turn', exact: true });
  await expect(endTurn).toBeVisible({ timeout: 90000 });
  const s = { page, frame, testInfo, shots: [], errors };
  await H.press(s, 'End Turn', { wait: 600 });
  await H.press(s, 'End Turn', { wait: 200 });
  // The rival's turn is automatic: the human's next-day Kingdom Report follows, and there is no "Ready" screen.
  await expect.poll(async () => (await H.visibleControls(s)).map(c => c.name), { timeout: 30000 }).toContain('Continue');
  const names = (await H.visibleControls(s)).map(c => c.name);
  expect(names).not.toContain('Ready');
  await H.press(s, 'Continue', { wait: 1200 });
  await expect(endTurn).toBeVisible();
  expect(errors).toEqual([]);
});
