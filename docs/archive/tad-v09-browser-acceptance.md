# TAD v0.9 browser acceptance status

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

This is the implementation status for browser-profile evidence under [Epic A #358](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/358). It complements the design requirements in [TAD v0.9](tad-v09-adventure-interface.md). Profile emulation is not physical-device acceptance.

## Supported profiles and current coverage

| Profile | Browser profile | Existing automated coverage | Screenshot/evidence | Epic A interaction status |
|---|---|---|---|---|
| Compact phone portrait | Pixel 7 emulation, Chromium touch, 320×568 | Campaign map entry, dial input, visible settlement/Tavern hire, emulated CDP touch drag over an overflowed two-hero roster, console and failed requests | [After hire](../evidence/tad-v09-map-profiles/compact-320x568-after-second-hero.png), [after touch drag](../evidence/tad-v09-map-profiles/compact-320x568-after-touch-drag.png), [JSON](../evidence/tad-v09-map-profiles/compact-320x568-touch-evidence.json) | PASS: 8 labels visible; a direction input changed map pixels; after a visible second-hero hire, trailing settlement card clipped and horizontal touch changed roster crop while map crop stayed stable. NOT VERIFIED: all eight hit targets, selected army identity, authoritative movement, camera restore |
| Phone portrait | iPhone 13 emulation, WebKit, 390×844 | Same visible map/input checks | Map/dial/roster screenshots and per-profile JSON | PASS: 8 direction labels visible; one input produced a map pixel change. Carousel scrolling NOT VERIFIED: starting roster has no visible overflow. Selected army identity, authoritative movement and camera restore also NOT VERIFIED |
| Phone landscape | iPhone 13 landscape emulation, WebKit, 844×390 | Same visible map/input checks plus visible Tavern hire attempt | Map/dial/roster screenshots and per-profile JSON | PASS: 8 labels visible; one input produced a map pixel change; Tavern hire returned to map. The resulting roster still did not show overflow, so scrolling is NOT VERIFIED. Selected army identity, authoritative movement and camera restore also NOT VERIFIED |
| Tablet | iPad Pro 11 emulation, WebKit, 768×1024 | Same visible map/input checks | Map/dial/roster screenshots and per-profile JSON | PASS: 8 direction labels visible; one input produced a map pixel change. NOT VERIFIED: all eight hit targets, selected army identity, movement state, roster scrolling, camera restore |
| Desktop | Desktop Chrome emulation, Chromium, 1280×720 | Same visible map/input checks | Map/dial/roster screenshots and per-profile JSON | PASS: 8 direction labels visible; one input produced a map pixel change. NOT VERIFIED: all eight hit targets, selected army identity, movement state, roster scrolling, camera restore |

Run startup coverage with `npm run test:profiles` and map coverage with `npm run test:map-profiles`. CI runs both commands after exporting the web build and uploads `test-results` as the browser evidence artifact. For Pages, set `WARLORDS_WEB_URL` and the full `WARLORDS_EXPECTED_SHA`; each suite checks the manifest and build asset path. The standard local and deployed browser suites remain the source of campaign save, combat and migration evidence.

## Evidence boundary

The game surface is a Godot canvas. The map profile suite uses visible canvas screenshots, browser input and pixel comparisons; it does not use game-state bridges. It confirms the eight rendered label areas and their centers are within each captured viewport, and attempts press feedback without activating every direction. One direction input caused a map crop change in each profile, which is visual evidence of response only. It does not identify selected entity IDs, prove authoritative movement, or distinguish all blocking conditions. The 320×568 profile populates overflow through visible Tavern input and sends a CDP touchStart/move/end sequence to the canvas. Other profiles start with one hero and do not establish overflow. Console errors and failed requests are recorded per profile.

When the Epic A shell provides stable access to campaign data or visual tests can reliably populate the roster, extend these profiles to assert at each viewport:

- all eight direction controls visible and independently reachable without overlap;
- a horizontal carousel swipe changes carousel scroll only, with no map pan, movement preview or entity activation;
- an explicit carousel tap selects/opens the indicated entity;
- selection and camera focus survive orientation/reflow and modal return.

The headless Epic A test separately checks direction target geometry and carousel swipe isolation using enough hero cards to overflow. That headless result does not establish browser scrolling or physical-device behavior. Do not promote a browser interaction to PASS based only on a screenshot that cannot distinguish the relevant control or state.

### Compact portrait overflow evidence

The roster crop shows one hero before hiring, two after the visible Tavern hire, and a shifted card row after the emulated touch drag. The map crop stays unchanged during that drag.

| Roster before hire | Roster after hire | Roster after touch |
|---|---|---|
| ![One-hero roster before hire](../evidence/tad-v09-map-profiles/compact-320x568-roster-before-hire.png) | ![Two-hero roster after hire](../evidence/tad-v09-map-profiles/compact-320x568-roster-after-hire.png) | ![Roster after touch drag](../evidence/tad-v09-map-profiles/compact-320x568-roster-after-touch.png) |

| Map before touch | Map after touch |
|---|---|
| ![Map before touch drag](../evidence/tad-v09-map-profiles/compact-320x568-map-before-touch.png) | ![Map after touch drag](../evidence/tad-v09-map-profiles/compact-320x568-map-after-touch.png) |

## Latest local run

The map profile evidence uses copied Epic A export package `86b9acb11d9b0dea9359bfaea6ef05b479e117ba` (not a deployed Pages build). This package has the same runtime presentation files as the later Epic head `5d8196c`; subsequent changes to that branch were limited to headless tests. All five exact-size profiles passed individually. Each reported empty browser-console and failed-request arrays; all eight dial label crops were visible and one direction input caused a map crop pixel change. The compact profile verified overflow after a visible second-hero hire: the roster crop changed by 2,410 pixels on a CDP touch drag while the map crop changed by 0. The landscape profile reached the Tavern and returned to the map, but did not produce overflow. The other three profiles test the unpopulated roster only. The directional press feedback detector observed feedback in only a subset of centers; exact per-profile counts and map/roster crop deltas are in the JSON evidence. No deployed SHA was checked.

The full `campaign-save.spec.cjs` suite passed 10/10 in Chromium and 10/10 in WebKit against that same packaged export. It covers save and handoff, the tutorial’s first battle, setup and turn warning, settlement Tavern hiring, action queue controls, recruitment through capital management, and troop transfer between army and garrison. Those runs were local against the copied export, not deployed Pages builds.

The browser suite does not verify every Epic A interaction. It verifies carousel scrolling only at 320×568 after creating overflow with a second hero; scrolling at 390×844, 844×390, tablet and desktop remains NOT VERIFIED because those scenarios did not establish overflow. No profile proves all eight directional hit targets, selected-army movement or selection/camera restoration after contextual management. Phone/tablet/desktop evidence here is browser emulation, not physical-device acceptance. Do not treat a map screenshot as proof of hidden interaction state.

## Deployed Pages run

The current deployed manifest was checked before the run and matched `ef1e98671ed2077a5e340a43489ad4d52e04ff82`. The dedicated `npm run test:map-profiles` run passed 5/5 after changing the two startup-dialog actions to visible mouse clicks and requiring a screenshot difference at each transition. This avoids touch-emulation startup misses in compact Chromium and landscape WebKit; compact carousel interaction remains an explicit CDP touch sequence. Profiles were 320×568 Pixel emulation, 390×844 iPhone portrait, 844×390 iPhone landscape, 768×1024 tablet, and 1280×720 desktop. Each reached the map, showed all eight dial labels in the visual detector, and recorded no console errors or failed requests. One directional input changed map pixels, which does not prove authoritative movement. Only 320×568 established roster overflow and verified isolated carousel scrolling after visible second-hero hire; the other profiles did not establish overflow. These artifacts came from browser emulation against deployed Pages, not physical devices.
