# Start screens, before and after (#609)

Emulated iPhone 14 WebKit, 390x844, local web export. Not a physical device.

- `before.jpg`: title, Settings, Advanced Setup, How to Play.
- `after.jpg`: title without a save, title with a save, New Campaign, Settings, How to Play.

`npx playwright test -c playwright.acceptance.config.cjs --project=iphone14-390x844 v014-start-screens` renders the current screens.
