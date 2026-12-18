// Drop-in replacement for `require('@playwright/test')` in the web specs.
// On mobile device profiles (iPhone) the pointer helpers the specs were written
// with do not exist or do not reach the Godot canvas:
//   - mouse.click() produces mouse events, but a phone only delivers touches,
//   - mouse.wheel() is unsupported in mobile WebKit.
// This fixture maps both onto what a phone can do, so the same specs run on
// iPhone profiles. Desktop profiles are left untouched.
const base = require('@playwright/test');

function installMobileInput(page) {
  if (page.__mobileInputInstalled) return;
  page.__mobileInputInstalled = true;
  const mouse = page.mouse;
  const realMove = mouse.move.bind(mouse);
  let pointer = { x: 0, y: 0 };
  mouse.move = async (x, y, options) => { pointer = { x, y }; return realMove(x, y, options); };
  mouse.click = async (x, y) => { pointer = { x, y }; await page.touchscreen.tap(x, y); };
  mouse.wheel = async (deltaX, deltaY) => {
    const canvas = page.frameLocator('iframe[title="Game"]').locator('#canvas');
    const box = await canvas.boundingBox();
    if (!box) throw new Error('Game canvas not found for wheel input');
    await canvas.evaluate((element, event) => {
      element.dispatchEvent(new WheelEvent('wheel', {
        deltaX: event.deltaX, deltaY: event.deltaY, clientX: event.x, clientY: event.y,
        bubbles: true, cancelable: true,
      }));
    }, { deltaX, deltaY, x: pointer.x - box.x, y: pointer.y - box.y });
  };
}

const test = base.test.extend({
  page: async ({ page, isMobile }, use) => {
    if (isMobile) installMobileInput(page);
    await use(page);
  },
});

module.exports = { ...base, test };
