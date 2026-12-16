# TAD v0.9 browser acceptance status

This is the implementation status for browser-profile evidence under [Epic A #358](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/358). It complements the design requirements in [TAD v0.9](tad-v09-adventure-interface.md). Profile emulation is not physical-device acceptance.

## Supported profiles and current coverage

| Profile | Browser profile | Existing automated coverage | Screenshot/evidence | Epic A interaction status |
|---|---|---|---|---|
| Phone portrait | iPhone 13, WebKit | Startup, menu-to-Legend touch, canvas/frame bounds, injected safe insets, console and failed requests | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: directional hit targets, carousel gesture ownership, selection/camera restoration |
| Phone landscape | iPhone 13 landscape, WebKit | Same startup flow and frame bounds; safe insets | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: directional hit targets, carousel gesture ownership, selection/camera restoration |
| Tablet | iPad Pro 11, WebKit | Startup and menu-to-Legend, frame bounds | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: map controls and carousel interaction |
| Android-sized phone | Pixel 7, Chromium | Startup and menu-to-Legend touch, frame bounds | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: map controls and carousel interaction |
| Desktop | Desktop Chrome, Chromium | Startup/menu input, frame bounds | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: map controls and carousel interaction |

Run the existing harness with `npm run test:profiles`. For Pages, set `WARLORDS_WEB_URL` and the full `WARLORDS_EXPECTED_SHA`; the profile suite checks the manifest and build asset path. The standard local and deployed browser suites remain the source of campaign save, combat and migration evidence.

## Evidence boundary

The game surface is a Godot canvas, so the current browser tests can establish that the canvas is visible, fits the responsive iframe, accepts the menu/Legend input path and renders captured frames. They cannot reliably identify individual in-game buttons, their hit boxes, selected entity IDs, map preview state or camera state from DOM. The profile smoke attaches screenshots, browser errors/request failures and per-profile metadata, and explicitly records the interaction assertions above as NOT VERIFIED.

When the Epic A shell provides a semantic test bridge or stable accessible DOM controls, extend these profiles to assert at each viewport:

- all eight direction controls visible and independently reachable without overlap;
- a horizontal carousel swipe changes carousel scroll only, with no map pan, movement preview or entity activation;
- an explicit carousel tap selects/opens the indicated entity;
- selection and camera focus survive orientation/reflow and modal return.

Do not promote an interaction row to PASS based only on a screenshot that cannot distinguish the relevant control or state.

## Latest local run

The local profile run used the copied build packaged as `4c542a1eb4b9fbdff59434205bd216b071835a98` (not a deployed Pages build). All five startup/menu-to-Legend profile cases passed, with empty browser-console and failed-network arrays and per-profile screenshots/metadata attached under Playwright `test-results/profiles`. The combined run had one intermittent iPhone-landscape safe-inset failure because the local `/deploy` endpoint returned `ECONNREFUSED`; that same test passed when rerun alone. No remote build SHA was checked.

Campaign-map acceptance remains NOT VERIFIED. The focused End Turn test reached the campaign but did not observe the warning after taps at the legacy lower-right coordinate or the current top-bar estimate. A screenshot locates the status bar at y≈55–99 in this build, so the test must be retried with the refreshed export and hidden title before making an interaction claim. Do not treat the profile menu screenshots as map evidence.
