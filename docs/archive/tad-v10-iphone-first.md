# TAD v0.10 — iPhone portrait gameplay and interface redesign

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Status: owner-approved (briefs of 2026-12-19 plus final corrections), consolidated by Agent 3. Where this document conflicts with TAD v0.9 or earlier, v0.10 wins. v0.8/v0.9 gameplay rules and engine contracts carry forward unless a section below changes them. Epic: #441.

**Objective:** a genuinely playable, visually appealing iPhone game inspired by Heroes of Might and Magic, not a collection of completed engineering tasks.

| § | Section | Issue |
| --- | --- | --- |
| 1 | Platform: iPhone portrait only | #441, #442, #443 |
| 2 | CI/CD | #442 |
| 3 | Adventure HUD and touch | #443 |
| 4 | Movement preview and camera | #444 |
| 5 | Castles and maps | #445 |
| 6 | Graphical City Details | #446 |
| 7 | Hero and Army Details | #447 |
| 8 | Guided tutorial | #448 |
| 9 | Artifacts and dialogues | #443, #447 |
| 10 | Release acceptance | #449 |

Superseded: #439 (3x2 castles) by #445. #438 (landscape HUD) by #443. Issue #437 (artifact pickup prompt) is a separate, completed fix (PR #440) and stays independent; its pickup behavior is re-validated in portrait under #443.

## 1. Platform: iPhone portrait only
- iPhone portrait is the only supported gameplay orientation. Landscape, desktop, mouse, keyboard, Android, iPad and tablet are out of scope and are not maintained or tested.
- Lock portrait where supported (Godot handheld orientation, web manifest). Where locking is unavailable (iPhone Safari) show a simple "Rotate your phone to portrait" message and pause input.
- Optimize every screen for portrait on representative small (375x667) and large (430x932) iPhones including safe areas.
- Retain Godot and the web deployment for Safari playtesting. Remove platform-specific layouts, breakpoints, input implementations and tests that serve unsupported platforms.
- Owner physical-iPhone playtesting is the final usability acceptance. Emulated WebKit is never reported as device validation.

## 2. CI/CD
Retain engine and gameplay tests, export, deployment and save-compatibility validation, and iPhone portrait WebKit touch acceptance. Remove Chromium, desktop, landscape, tablet and Android jobs and matrices. Targeted tests during development; comprehensive iPhone validation at release boundaries. Do not weaken gameplay assertions. Temporarily disabled iPhone tests are tracked in #442 and must be restored before release: **settlement Tavern hire (`campaign-save.spec.cjs`, fixme)**.

## 3. Adventure HUD and touch (#443)
Top: hamburger menu (upper-left) with secondary actions; compact gold, day and End Turn; horizontal ribbon with the selected hero then its troops, each with movement indicators from authoritative engine values; ribbon space is always reserved so selection never moves the map.
Bottom-left: large eight-direction dial, a vertical hero carousel beside it, a vertical owned-city carousel beside that; carousels auto-scroll to keep the selected entity visible; hero portraits show movement (green/yellow/red); city cards show opportunity/actionable cues. Bottom-right: Recenter, or removed if redundant. Maximize the map; touch targets comfortable, portraits readable.
Interaction: single-tap hero (map or either ribbon) selects and centers; double-tap opens Hero/Army Details. Single-tap owned city (map or carousel) selects and centers; double-tap opens City Details under existing rules. The map is interactive immediately on entering gameplay (no initial double-tap). Reliable single/double-tap, pan and pinch distinction; UI taps and gestures never cause movement; selection persists after movement, combat and interaction; no automatic hero switching.

## 4. Movement preview and camera (#444)
Tap a destination to preview: boots or wings on the tile by movement type, route dots, current-turn versus future-turn distinct (shape/marker, not color alone), turn boundaries on long routes, clear unreachable indicator. Tap the same destination to confirm; another destination replaces the preview. Persistent multi-turn routes recalculate when obstacles or conditions change. Costs and terrain come from the engine. Attack, protected-reward and other consequential confirmations remain. Camera and selection persist across movement, combat and returning from details.

## 5. Castles and maps (#445)
3x3 castle: four corner towers, central keep, walls, exactly one gate centered on the N, E, S or W side; consistent perspective and lighting across orientations (owner supplied a four-orientation concept sheet). The gate tile stays inside the footprint; visiting heroes render over it; other castle tiles are impassable; legal direct and diagonal approaches preserved; tapping any castle tile targets the gate. Rework tutorial and campaign maps: evaluate size, density, roads, terrain, distances, resources and balance; enlarge only where beneficial; tutorial stays compact. Validate generation, handcrafted maps, gate reachability, navigation, fixtures and save compatibility (`gate_facing` in old saves). Validate all four orientations.

## 6. Graphical City Details (#446)
A graphical HoMM-style city scene, not a form with pictures: built buildings drawn in the scene, recognizable future construction sites, directly tappable; states completed/available/unavailable/under construction; costs, requirements and benefits on selection; direct recruitment and tavern access; Recruit All with preview and confirmation preserved; garrison and visiting army portraits at the bottom; transfers through the unified management interface; visiting hero portraits with per-hero tabs (up to three) while the troop roster is shared; remote recruitment into garrisons only, never remote transport to travelling heroes. Acceptance requires visually inspected portrait screenshots.

## 7. Hero and Army Details (#447)
Preserve all v0.8/v0.9 contracts (`tad-v08-management.md`, `v08-*` contract docs, `tad-v09-adventure-interface.md`). Hero portrait, attributes, class, level, XP, skills; equipped artifacts and backpack; pending level-ups (persist across turns and saves, never block play); leadership capacity and utilization; remaining movement; military strength; shared roster with per-hero tabs; up to three heroes per army; faction-local army numbering with stable internal ids; legal merge (charges final step), split (combined armies only, clear remaining/departing selection, auto-balance with manual adjustment), exchange (adjacent, no movement cost); artifact transfers rejected when leadership would be exceeded, stating the exact capacity to free. One reusable two-sided management UI for troops, merge, split, exchanges, garrison transfers and artifacts. Tap-based controls are mandatory; drag-and-drop may only supplement. Presentation calls engine calculations; it does not duplicate rules. No approved mechanic is simplified without an explicit owner decision.

## 8. Guided tutorial (#448)
Built on the production interface: concise modal instructions; after acknowledgment highlight the exact target with a prominent animated arrow; dim or disable unrelated controls; reject unauthorized gameplay taps; auto-advance on success; guide multi-step actions (preview then confirm); highlights track camera movement and zoom; save/resume progress; explicit exit; no deadlocks. Validated start to finish on the redesigned map in portrait.

## 9. Artifacts and dialogues (#443, #447)
Stepping onto an artifact opens the pickup dialogue immediately; afterwards Continue and View Hero. Retain battle results needing acknowledgment (initial, casualties, survivors, XP, level-up, remaining movement), new-day income/production/construction, recruitment availability and End Turn optional-action warnings. Concise, graphical, portrait-optimized.

## 10. Release acceptance (#449)
Complete iPhone-portrait validation of: guided tutorial; representative campaign; hero selection, movement and camera; all four gate orientations; combat and reports; artifact pickup and management; construction and recruitment; city and garrison management; hero and army management; merge, split, exchange; End Turn and new-day; save and resume. No temporarily disabled iPhone acceptance test remains. Representative portrait screenshots are captured and visually inspected. The deployed SHA is verified through `version.json`. All issues reconciled. Owner physical-device testing remains the final step.
