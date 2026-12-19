# TAD v0.10 — iPhone-first gameplay and interface redesign

Status: owner brief of 2026-12-19, consolidated by Agent 3. Where this document conflicts with TAD v0.9 or earlier, v0.10 wins. Engine and gameplay contracts from v0.8/v0.9 carry forward unless named here. Tracking epic: #441.

## Owner clarifications recorded (final)
- **iPhone portrait is the only supported gameplay orientation.** Landscape is explicitly out of scope: no landscape layouts, breakpoints, UI adjustments or acceptance tests are built or maintained, and landscape-specific test failures are not fixed.
- **Orientation handling:** lock portrait where Godot and the deployment platform support it (Godot `display/window/handheld/orientation` = portrait; PWA manifest `"orientation": "portrait"`). iPhone Safari cannot lock orientation, so in landscape the game shows a simple "Rotate your phone to portrait" message and pauses input.
- **Validation targets:** emulated iPhone WebKit portrait at representative small (iPhone SE, 375x667) and large (iPhone 15 Pro Max, 430x932) sizes, with safe-area insets. Desktop, Chromium, Android, iPad and tablet validation is removed. Engine, save-compatibility, export and deployment validation are retained.
- All screens (HUD, dialogues, carousels, dial, City Details, Hero/Army Details, tutorial) are designed exclusively for portrait.
- Physical iPhone playtesting by the owner is the final usability acceptance. Emulated WebKit results are never reported as device validation.

## Scope map

| # | Requirement | Issue | Reuse / state |
| --- | --- | --- | --- |
| 1 | iPhone WebKit only CI; remove Chromium, desktop, Android, iPad, tablet gates | #442 (CI part done in PR #440 branch) | `playwright.iphone.config.cjs`, `@fast` tier, nightly/dispatch `npm run test:iphone` |
| 2 | Portrait HUD: hamburger, compact gold/day/End Turn, reserved top army ribbon, bottom-left dial + hero ribbon + city ribbon, Recenter bottom-right, single/double-tap rules | #443 | Ribbons, dial, army ribbon, pickup prompt exist (PR #440, laid out for the old landscape view); need portrait layout, orientation lock + rotate message, reserved ribbon height, auto-scroll, menu |
| 3 | Route preview dots, current/future turn markers, tap-to-confirm, pinch/pan safety | #444 | Existing movement plans (`docs/movement-plans.md`) and route preview |
| 4 | 3x3 castles, any gate side, map rework | #445 | `scripts/core/footprints.gd`, `centered(side)`; supersedes #439 |
| 5 | Graphical City Details | #446 | Settlement management panel, Recruit All, Tavern |
| 6 | Unified Hero/Army Details | #447 | v0.8 management contracts |
| 7 | Guided tutorial on production UI | #448 | `docs/guided-tutorial.md`, 43-step walk |
| 8 | Full iPhone validation and release | #449 | |

Superseded: #439 (3x2 castles) by 3x3 castles (#445); #438 (landscape ribbon HUD) by #443 once portrait layout lands. #437 (artifact prompt) is complete in PR #440.

## Castle contract (3x3)
Four corner towers, central keep, walls, exactly one entrance centered on a side (N/E/S/W). The gate tile is inside the footprint; occupants render over it. Direct and diagonal approaches to the gate remain legal; every other castle tile is impassable. Saves store `gate_facing`; old saves must still load. Map sizes change only where playtesting shows crowding. The owner supplied a reference sheet of the four gate directions.

## Risks the architecture review must settle first
- Hard-coded CSS-pixel taps in Playwright specs break on every layout change; portrait work should add semantic or measured anchors rather than another recalibration.
- Reserved ribbon height (no map jump) shifts map geometry; calibrate once, after the portrait layout settles.
- 3x3 footprints change hamlet placement and the 2-MP-hamlet balance constraint; generator and fixtures change together.
- Pinch/pan coverage was Chromium-only; on WebKit it needs a touch-emulation harness or physical-device checks.
