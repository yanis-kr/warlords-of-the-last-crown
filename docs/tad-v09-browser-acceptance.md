# TAD v0.9 browser acceptance status

This is the implementation status for browser-profile evidence under [Epic A #358](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/358). It complements the design requirements in [TAD v0.9](tad-v09-adventure-interface.md). Profile emulation is not physical-device acceptance.

## Supported profiles and current coverage

| Profile | Browser profile | Existing automated coverage | Screenshot/evidence | Epic A interaction status |
|---|---|---|---|---|
| Phone portrait | iPhone 13, WebKit | Startup, menu-to-Legend touch, canvas/frame bounds, injected safe insets, console and failed requests | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: map directional hit targets, carousel gestures, selection/camera restoration |
| Phone landscape | iPhone 13 landscape, WebKit | Startup, menu-to-Legend touch, canvas/frame bounds, injected safe insets, console and failed requests | Startup and Legend screenshots plus JSON profile/error metadata | NOT VERIFIED: map directional hit targets, carousel gestures, selection/camera restoration |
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

The local profile run used the copied Epic A export packaged as `86b9acb11d9b0dea9359bfaea6ef05b479e117ba` (not a deployed Pages build). Seven profile checks passed and three were skipped because the safe-inset test applies only to the two iPhone emulations. The startup/menu-to-Legend cases reported empty browser-console and failed-network arrays, with screenshots and profile metadata attached under Playwright `test-results/profiles`. No remote build SHA was checked.

The focused Chromium campaign-save flow passed against that local export. It opened the persistent top status End Turn control, displayed the “Unfinished actions” prompt, confirmed End Turn, then verified immediate reloads preserve the private player handoff and a failed save is reported as unconfirmed. The test attaches the warning screenshot. This verifies one desktop-sized landscape campaign flow only; it does not verify map navigation or entity selection.

The full Chromium `campaign-save.spec.cjs` run had 1 pass and 9 failures against the same export. The failures are in older fixed-coordinate tutorial, setup, End Turn cancel, capital-selection, action-queue, recruitment and army-management paths whose screen positions and/or expected HUD text no longer match the current shell. These results are not evidence that those gameplay contracts work. Their acceptance remains NOT VERIFIED until the coordinates are reconciled with the current UI and each interaction is visually observed.

The profile suite stops at Legend and does not capture map screenshots. Directional hit targets, carousel swipe ownership, tap-to-open identity, selected-army movement, responsive gameplay bounds and restoration after contextual management remain NOT VERIFIED. Do not treat startup/profile screenshots as map evidence.
