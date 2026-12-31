# TAD v0.11 — iPhone playability, visual quality and management redesign

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Status: **scope approved by the owner (2026-12-19).** Mockups for #471, #472, #473 and the #467 art sheet still need separate owner approval before those redesigns are implemented. Where this document conflicts with TAD v0.10 or earlier it wins once approved; v0.8 to v0.10 engine rules carry forward unchanged unless a reproducible defect says otherwise. Epic: #462.

**Why this release exists.** The owner played v0.10 on a physical iPhone and judges it insufficiently playable, even though every v0.10 engineering ticket was closed and CI passed. v0.11 therefore works from observed play, not from ticket completion, and it is accepted only by the owner's physical-iPhone session (#463).

**Evidence on hand.** The owner's four physical-iPhone screenshots (tutorial steps, a battle report and the Army and Settlement screen) are stored in `docs/evidence/v011-owner-playtest` and linked from the issues below; the observed defects come from those images and the owner's written report. The separate castle reference artwork has not been supplied as a file yet and is needed for #466 and #467. Defects are labeled *observed* (reported by the owner) and *suspected root cause* (a hypothesis to verify; none are confirmed yet). Every issue must first classify its defect as **engine**, **presentation**, **asset** or **deployment** and record the evidence.

## 1. Platform and rules
- iPhone portrait only: 375x667 (small) and 430x932 (large) including safe areas. No landscape, desktop, tablet or Android development, tests or acceptance.
- Engine rules are preserved. A rule change needs a reproducible defect, written up in the issue, and owner agreement.
- Automated tests assert behavior (game state before and after an action), not merely that a control exists. Screenshots must show coherent rendering and usable layouts, and are attached to the PR.
- Emulated WebKit is never reported as physical-device validation. The release is not product-ready until the owner completes #463.

## 2. Work breakdown

| # | Issue | Area |
| --- | --- | --- |
| 1 | #464 Immediate map touch activation | Input |
| 2 | #465 Tap-based movement, previews, recruitment and attacks without the dial | Input, engine contracts |
| 3 | #466 Corrupted settlement sprites, texture regions, gate orientation | Asset, presentation |
| 4 | #467 Village, town and castle art by development stage | Art |
| 5 | #468 Tutorial and campaign map layout, roads, settlement placement | Engine, scenario |
| 6 | #469 Visible guards, predictable encounters, battle results, post-battle position | Engine, presentation |
| 7 | #470 Tutorial progression, modal instructions, arrows, interactive objects (fountain) | Tutorial |
| 8 | #471 Graphical Hero and Army Details (**mockup gate**) | UI |
| 9 | #472 Graphical City Details (**mockup gate**) | UI |
| 10 | #473 Reusable graphical troop transfer (**mockup gate**) | UI |
| 11 | #474 Map viewport optimization and compact HUD | UI |
| 12 | #463 Physical iPhone product acceptance | Owner |
| 13 | #503 Crossed-swords combat preview on map taps (owner correction from #463) | Engine query, presentation |

## 3. Observed defects and suspected causes
| Area | Observed (owner) | Suspected cause, unverified | Class to confirm |
| --- | --- | --- | --- |
| Touch | The map needs several taps before it reacts | Canvas or focus activation on Safari; `_register_tap` double-tap window; an overlay still catching input | deployment, presentation |
| Movement | Only the dial works dependably; tap preview, recruit and attack are inconsistent | Separate code paths for dial and tap; lost preview state | presentation, engine contracts |
| Settlements | Corrupted sprites, wrong texture regions, gates facing the wrong way | Atlas rectangles, import settings (four `.import` files are locally modified), orientation versus gate anchors, web texture bleed | asset, presentation, deployment |
| Settlements | Village, town and castle look alike and ignore development | One shared sprite family, stage not mapped to art | art |
| Maps | Roads do not connect settlements; awkward placement | Generation lacks a connectivity requirement | engine |
| Encounters | Guards invisible, outcomes unclear, wrong hero position after battle | Fog or marker layering, missing prediction surface, post-battle step in the action queue | engine, presentation |
| Tutorial | Hard to follow; fountain unusable | Non-modal coach, arrow lag, fountain exists only in scenario text | presentation, engine |
| Management | Hero, City and troop transfer screens are text-driven and clumsy | v0.10 delivered functional, not game-like, screens | presentation |
| HUD | Too much screen is chrome | Stacked ribbons and controls | presentation |

## 4. Owner approval gates
1. **Scope approval:** granted by the owner on 2026-12-19 for this document and the 12 issues.
2. **Mockup approval (required before implementation):** graphical mockups for **Hero and Army Details (#471)**, **City Details (#472)** and **troop transfer (#473)**, each at 375x667 and 430x932. They are posted as images in the issue and approved in writing. #471, #472 and #473 carry the `blocked` label until then.
3. **Art sheet approval:** the village, town and castle stage sheet (#467) before bulk integration.
4. **Physical iPhone acceptance (#463):** the only path to "product-ready".

## 5. Proposed order
1. Playability foundation: #464, #465, #474 (input and viewport), then #469 (encounters).
2. Rendering and maps: #466, #467, #468.
3. Tutorial: #470 (needs the fountain and tutorial map from #468).
4. Management redesign after mockup approval: #473 first (shared component), then #471 and #472.
5. #463 owner acceptance on the final deployed build.

Targeted tests run during development; the comprehensive iPhone portrait suite runs at release boundaries (existing CI rules).

## 6. Reconciliation of earlier issues
- **#235 (animate and polish):** stays open as the home for animation and polish only. The illustrated settlement and Tavern card art it received from #436 is now owned by #472; the stage-based settlement art by #467. No animation work is duplicated in v0.11 slices.
- **#227 (optional human and device follow-ups):** stays optional and separate. Physical-device checks that overlap this release are done once, in #463. #127 (tutorial observation) is exercised by #463 and stays open.
- #200 and #436 are closed (see their reconciliation comments); #441 (v0.10) stays closed and is not reopened. Defects found here are new issues, not reopenings.
- Related earlier work: #443, #444, #445, #446, #447, #448, #449, #461, #231, #256, #297, #219, #220, #294, #437, #442.

## 6a. Combat preview on map taps (#503, owner correction)
Tapping a square with a hero or army selected previews the result before anything is spent:
- A square that would trigger combat shows a crossed-swords marker (graphical asset `assets/map-markers/crossed-swords.png`) in place of the footsteps or wings. This applies to targeting an enemy directly and to entering a square beside a guarding enemy.
- The planned path to the battle-triggering square is drawn. If combat interrupts a longer route, the swords mark where combat occurs and the route ends there.
- First tap previews, second tap confirms. For a battle target the first tap shows the forecast and the second tap attacks; a likely or crushing defeat, an unknown enemy or an approach of several days opens the attack confirmation instead, and so does walking into a guardian's zone with such an outcome (v0.14, #562; see `docs/combat-predictions.md`). Ordinary routes follow the route on the second tap as before. A hostile settlement can only be attacked from beside it, so there the second tap first walks the previewed road and opens the confirmation on arrival. If too little movement is left to attack that day, a hint says so instead.
- Combat is decided by the engine (`GameState.preview_combat_route`, built on the movement plan, scouted guardian zones and the targeted-attack approach). The UI never re-implements combat rules.
- Fog of war: only scouted guardians and visible enemies produce a marker; hidden enemies never change the preview.
- The tutorial scenario and the Guided Lesson keep their scripted tap handling. No change to combat rules.
- Evidence: `tests/combat_preview_acceptance.gd` and `tests/web/acceptance/combat-preview.spec.cjs` (both phone sizes, authoritative save before and after).

## 7. Release criteria
- Every child issue's acceptance list is met with behavior tests and coherent screenshot evidence on both phone sizes.
- CI engine, export and iPhone portrait WebKit validation are green on the deployed commit, and the deployed `version.json` commit matches `main`.
- The owner completes #463 on a physical iPhone and records device, iOS version, build SHA and outcomes. Until then the release is described as "candidate", never "product-ready".

## 8. Consistency with TAD v0.10
v0.10 stays authoritative except where v0.11 and these amendments say otherwise:
- Recenter was removed in #461 and is not restored; the hero ribbon card recenters the view.
- One tap on an owned city opens City Details (v0.10 said single-tap select, double-tap details). The hero keeps single-tap select, double-tap details.
- A sole human seat against AI seats skips the pass-device handoff.
- The movement dial becomes optional (#465); v0.10 section 3 described it as the primary control.
- The Guided Lesson has one exit control, no separate Skip (#436 closed).
- The disabled Tavern hire test noted in v0.10 section 2 is restored by #472.
- Landscape, desktop, tablet and Android remain out of scope.
