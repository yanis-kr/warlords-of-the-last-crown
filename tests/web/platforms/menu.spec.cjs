// Emulated browsers, not physical devices.
const { test } = require('@playwright/test');
const { checkMenu } = require('../helpers/blocking-menu.cjs');

test('@platform the menu blocks the game behind it', async ({ page, request, hasTouch }, testInfo) => {
  await checkMenu(page, request, { mouse: !hasTouch, testInfo });
});
