# TAD v0.9 presentation and browser acceptance readiness

**Planning handoff for the TAD v0.9 design lead.** The original audit below was prepared against `main` at `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45` on 2026-12-16. This supplements [design PR #355](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/355) and [engine readiness issue #356](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/356). The dated update immediately below supersedes status statements in the historical audit where the two differ. It does not alter game rules or authorize unapproved presentation work.

## Current implementation and backlog status (2026-12-16)

This status was refreshed after PR #368 merged to `main` as `c224dcbbfb911d4e771d1d9e94125ef2e95a3ceb`. Its post-merge validation is still running in [run 49899528939](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49899528939); the last completed Pages deployment is runtime SHA `5435279a6fea90cc42bcb4ee08d95140d4cc09df` from successful run [49889681163](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49889681163). PR #368 changed documentation only, so the deployed game code is unchanged. Exact-build evidence for earlier releases is recorded below and in the settlement packet.

| Work item | Current disposition and evidence |
|---|---|
| Settlement rendering / #297 | **Closed complete.** PR #362 merged the rotated 2×3 castle aspect correction; PR #365 merged controlled screenshots and regression evidence. The evidence covers 375 settlement placements, full/partial/fog views, visible-cell gate mapping and camera scale. The tutorial neutral hamlet is the only naturally generated vertical footprint; no rotated capital is generated. There is no engine footprint, collision, pathfinding or gate-rule defect. See the issue's completion comment and [captured evidence](evidence/settlement-rendering-final/README.md). |
| Browser baseline / #237 | Keep the existing Playwright runner and profile matrix. PR #363 is merged to `main` as part of #366; its campaign suite and responsive map profiles are now in the main build. It has no stable semantic game-state hook API, so gesture isolation, selection/camera persistence, gate targeting, exact transfer conservation and duplicate-command safety remain unverified in browser. #237 is under Epic D #361. Agent 1 owns shared adventure components and Agent 1.1 owns browser acceptance/report integration. Hook placement/ownership is still awaiting confirmation; do not edit shared components before it is resolved. |
| Epic A / #185, #187, #199; tutorial / #189 | PR #363 and Epic A PR #366 are merged and deployed at `5435279a6fea90cc42bcb4ee08d95140d4cc09df`; branch CI passed in run [49887308207](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49887308207), post-merge CI/deployment passed in [49889681163](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49889681163), and Pages `version.json` matches. #185, #187 and #199 are narrowed to deployed route/privacy, attack-confirmation and map-first selection/focus/gate/queue acceptance, and reparented to #361. The merged suite covers campaign, profile layout and touch-scroll cases, but not the full issue matrix. #189 remains blocked on active #293/#296/#336 prerequisites pending tutorial integration and acceptance. |
| Art baseline / #200 and #229–#236 | Keep #200 and unfinished art slices open. #231 is already closed; #297's settlement distortion investigation is complete. The broader original terrain, scenery, reward, HUD and readability baseline remains unfinished. Preserve the recorded asset provenance and independent slice boundaries. |
| Settlement management / #293, #294, #336 | Retain under Epic B #359. PR #340 remains an open draft at `9d2f011834d902393fde67f8eb513ad4e7e2e954`; its validate job passed in run [49707973718](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49707973718). Its base `78b25ed` predates #366/main `5435279a` and the PR is not part of `main`; do not call its management/recruitment flows integrated until Agent 1 rebases/migrates it to the v0.9 shell, review/CI pass, and deployed acceptance is complete. |
| Shared shell / #291 | Open under Agent 1; detached from closed Epic A #358 because remaining feature-surface acceptance is not complete. Verify safe-area, overflow and primary-action visibility for hero, settlement, kingdom and battle/report surfaces as their owned integrations land. |
| Battle / #296 | PR #367 head `607bbbb5ecacc74326e1ab731f9964c54396ef2b` adds receipt-backed hero XP and artifact recovery/drop details. Fresh CI passed in [run 49891355237](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49891355237); independent review is still pending. It is now behind main after #368 merged, has not been rebased, merged or deployed, and #296 stays open. The existing receipt does not snapshot level-up availability or remaining movement, and durable message-history requirements need a retention/privacy contract. |
| Practice campaign / #298 | Keep open under #361. #363's campaign/profile work is now on main through #366, but the multi-day/week journey is not covered end to end. The issue was narrowed to exact-deployment scenario coverage and semantic selection, camera restore, gate targeting, transfer conservation and duplicate-command assertions after hook ownership is resolved. |
| Optional acceptance / #127 and deferral / #149 | #127 remains an open optional child of #227. Its body now separates first-time-player observation and physical Safari evidence from engineering/release gates; neither is claimed complete. #149 remains blocked/deferred as directed. |
| Dependency automation / #239 | Still open, unassigned, standalone P2. The current repository has only the CI workflow; no post-merge issue-readiness evaluator was found in `.github/workflows`, `scripts`, `tools` or `tests`. Do not treat manual parent/label reconciliation as automated completion. |
| Native dependency graph | Removed stale blocker links to closed Epic A #358 from #189/#296/#298/#336/#359/#361. #189 now points to active #293/#296/#336 prerequisites; #298 retains active Epic B #359. No open repository issue remains blocked by a closed issue in the audited graph. |

### Reporting contracts and next slices

The immutable battle receipt already provides initial forces, round losses, survivors, per-hero XP, capture XP and artifact recovery/drop. PR #367 consumes those fields without re-running gameplay logic. Keep the remaining report work separated by contract: (1) battle post-award level-up availability and remaining-movement snapshots; (2) a new-day receipt for actual income, settlement production quantities/completions and restored movement, delivered after the incoming-seat privacy handoff with stale/double-turn protection; (3) artifact pickup identity/eligible recipient and resulting equipment/backpack presentation; and (4) the TAD-required retained report history with bounded payload/retention, audience scoping, ordering and old-save fallback. Retention itself is an approved requirement; the exact persisted event payload and lifecycle remain to be delivered. Issue #356 records the engine/data audit; Agent 2 owns only reproduced, approved contract changes. Presentation must not duplicate authoritative calculations, and #296/#298 remain open until their full acceptance is met.

No new issue was created in this update. Preserve historical issue comments and only close requirements after merged/deployed evidence proves their full acceptance criteria.

## Readiness summary

- **Integrated and deployed:** v0.8 roster/navigation presentation from #334 (PR #338) and meeting/exchange/merge/split presentation from #335 (PR #339), along with the engine contracts in PRs #337, #341, #342 and #344. Main and the deployed Pages manifest both identify SHA `e8e08f9…`.
- **Reusable, not deployed:** settlement management and Recruit All in draft PR #340. Its current head is `9d2f011`; its `validate` check passes and deployment is skipped because it remains a draft. The UI now uses merged #333 previews/commands and contains map/Kingdom entry, garrison transfers, construction/Tavern tabs and Recruit All, but this work is not part of main or the deployed build. Keep its worktree and authorship intact.
- **Footprints:** the engine assigns six cells to every capital and hamlet on all supported map sizes. Headless evidence in #297/#356 covers layouts, gates, wall collision and compatible legacy saves. The reported one-tile appearance can be explained by fog-safe partial drawing or the intentional one-cell village icon used for hamlets. A separate reproducible visual defect exists for rotated castles: six square target regions squeeze the 3:2 castle sprite into the 2:3 footprint.
- **Browser baseline:** exact deployed build was verified. The latest main workflow at this SHA completed Godot import/tests, web export, browser upgrade/profile tests and Pages deployment. Existing five-project profile smoke is useful for start-up and layout; it does not establish full gameplay acceptance on all five profiles.
- **Design dependency:** keep #237 as the one Playwright infrastructure and acceptance matrix. Expand its gameplay coverage by reusing the current specs and PR #340 tests; do not add another runner or represent emulation as physical-device testing.

## 1. Existing presentation integration

| Status | Functionality and evidence |
|---|---|
| Merged and deployed | #334 roster, stable hero/army navigation and movement rings via PR #338. #335 meeting, troop/artifact exchange, merge and split via PR #339. Their acceptance included engine-backed commands and responsive layout. |
| Engine merged; presentation in draft | #333 settlement previews/atomic Recruit All and opportunity contracts via PR #344. These replace the old fixture-only/local calculation boundary described in early #340 updates. |
| Open and reusable | PR #340 / #336: `settlement_management.gd`, `settlement_management_preview.gd`, `recruit_all_preview.gd`, existing recruitment and troop-slot widgets, plus their Godot/browser acceptance. Remote garrisons are visible; remote transfers remain unavailable; recruitment uses explicit destination identity. The current PR head `9d2f011` has a passing `validate` check; detailed device-flow screenshots/results are from earlier PR heads. |
| Still a completion dependency | Verify applicable browser flows against the current #340 head and exact deployed acceptance after integration. The current main runtime does not include its settlement integration. Do not use older “blocked on #333” notes as current status. |

**Behaviors to carry forward:** settlement opportunity indicators and selected-city Skip are driven by #333 dismissal state; Recruit All previews are authoritative and commits use explicit garrison/visitor destination; settlement tabs retain city context; remote garrisons permit only legal remote garrison actions; visitor armies and transfers must remain distinct. PR #340 reports browser coverage for recruitment, Skip opportunity changes, visiting/remote cities and gate targeting, including portrait WebKit and landscape Chromium/WebKit emulation. Its recorded gate case covers one friendly castle orientation; that is not all-gates/all-map-size acceptance.

**Obsolete boundaries after approval:** fixture-local recruitment capacity/cost math in early PR #340 commits; screen-as-navigation concepts superseded by the v0.9 map-first carousel; separate per-stack movement; any engine footprint change inferred only from appearance. Keep the existing authoritative #331–#333 APIs and replace only a specifically reproduced missing contract, as #356 recommends.

## 2. Settlement footprint investigation

### Authoritative engine behavior

- `Footprints.build` assigns each settlement six cells around its gate. The set includes capitals and hamlets. Normal plots are 3×2; tutorial placement includes a 2×3 neutral hamlet. Supported dimensions are Extra Small/Tutorial 24×24, Small/Seeded Small 40×40, Standard 64×64 and Large 96×96.
- `tests/footprint_acceptance.gd` iterates every supported scenario, fixed-seed variants for generated maps, checks `settlements().size() * 6`, valid positions, reachable gates/locations, and nearby hamlet/rival constraints. It also covers wall movement, flight restrictions and legacy saves. Agent 2 reported the focused headless checks passing on this exact main SHA in the #297 handoff comment and expanded engine contract notes in #356.
- `GameState.is_wall` treats mapped non-gate cells as walls; settlement resolution is keyed by the gate. Ground pathing/commands reject wall endpoints. Clicking a wall is only adapted to the gate in the applicable selected-map path and only when both hit cell and gate have been explored (current `main.gd` tap adapter). This is knowledge-gated presentation behavior, not evidence of a missing engine footprint.

Source references pinned to the inspected SHA: [`Footprints.build`](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/core/footprints.gd#L46), [footprint fixtures](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/tests/footprint_acceptance.gd#L13), [`GameState.is_wall`](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/core/game_state.gd#L609), [tile hit test](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/ui/terrain_board.gd#L187), [tap adapter](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/ui/main.gd#L1935), [settlement drawing](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/ui/terrain_board.gd#L450), [fog filtering](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/ui/terrain_board.gd#L482), and [castle source-to-tile mapping](https://github.com/yanis-kr/warlords-of-the-last-crown/blob/e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45/scripts/ui/terrain_board.gd#L498).

### Rendering, fog, scale and hit-testing

- Castle pieces are drawn one square target per known footprint cell. Unexplored cells are omitted; explored cells are tinted. When fewer than six cells are known, the same neutral fragment is repeated, so the renderer does not reveal hidden shape/ownership. A one-fragment view is therefore consistent with fog and must not be called an engine defect.
- Neutral hamlets take a different drawing path: only the village sprite and outline are drawn in a 0.76-cell square at the gate. This intentionally compact marker does not visualize the other five engine footprint cells. It is the clearest source-level explanation for a neutral settlement that appears to occupy one tile; whether v0.9 should visualize those cells is a presentation decision.
- **Reproducible graphical defect:** `castle-v2.png` is 384×256 (3:2). The fully-known horizontal 3×2 plan divides it into 128×128 source cells, which preserve square tile aspect. The rotated 2×3 plan divides it into 192×85.33 source cells but draws every piece into a square target. That compresses each source region horizontally and distorts the castle. Fix/rotate the artwork mapping in the presentation layer after review; do not alter the six-cell engine footprint or gate rules.
- Camera overview uses the smaller of viewport width/map width and viewport height/map height; focus and pinch/wheel zoom scale the same square cell. All pieces use those cell bounds, so camera scaling changes visibility/size but not engine coordinates. At overview, large maps naturally make six-cell plots small in screen pixels.
- Pointer hit testing floors the local map coordinate by the current cell size and resolves a tile. Gate targeting then follows the knowledge and selection rules above. Existing deterministic gate tests cover the route response, including a remembered wall with an unknown gate. Browser evidence in #340 verifies a friendly gate from a wall tap for one orientation only.

### Captured visual evidence and limits

The following is a screenshot of the deployed `e8e08f9…` build at 1280×720 CSS pixels after starting a Large Campaign and skipping its introduction. It shows a capital on the opening map. The campaign seed is not exposed in the setup screen and was not recorded, so use it as a visual observation, not as a deterministic fixture. It does not show a neutral hamlet or all six cells independently; source and headless evidence above cover those cases.

![Large Campaign opening map, deployed e8e08f9, desktop viewport](evidence/tad-v09-readiness/large-campaign-capital-desktop-e8e08f9.png)

**Reproducible follow-up for #297:** on a pinned main SHA and deterministic map seed, capture a fully explored capital and neutral hamlet at overview and focused zoom; repeat for horizontal and rotated plots, portrait and landscape viewports, and both visible and partially explored fog. Record tile-cell bounds and gate. Tap every visible footprint cell; verify wall hits resolve only to a known gate, an unexplored gate stays private, ground movement cannot end on walls, and a gate route/attack uses the authoritative gate. This distinguishes the current compact hamlet art and fog partials from a genuine fully-known castle rendering/anchor regression.

## 3. Browser acceptance readiness

**Exact build verification:** Playwright MCP opened the deployed Pages URL. `version.json` returned `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45`; its SHA-scoped `index.wasm` and `index.pck` returned HTTP 200. The live opening screenshot carries the same SHA prefix. The page console recorded one missing root `favicon.ico` (404); no Godot runtime error was observed. Treat this as a site shell cleanup item, not a game failure.

The successful [main Actions run](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49722953154) validated that SHA, exported web, ran browser upgrade tests and profile smoke, then deployed the same Pages artifact. Existing `playwright.profiles.config.cjs` runs one worker across iPhone 13 portrait/landscape WebKit, iPad Pro 11 WebKit, Pixel 7 Chromium and desktop Chromium. The two smoke tests yield 7 passes and 3 expected safe-inset skips (safe inset test is phone-only). They verify exact SHA, successful pack load, startup drawing, viewport bounds and phone safe insets; they are not full game-flow coverage on each profile.

This investigation did not rerun Godot locally: no Godot executable or local web export is present in the readiness checkout. The footprint result is supported by the exact-SHA Agent 2 headless run recorded in #297/#356 and the successful exact-SHA Actions workflow, while the live browser check and screenshot used the deployed build.

| Flow | Result at this checkpoint | Evidence boundary |
|---|---|---|
| Deployed startup and opening map | **PASS** | Playwright MCP verified the exact manifest and loaded build assets; Large Campaign opened and was screenshotted at `e8e08f9…`. This is a visual runtime check, not a full campaign acceptance. |
| Five-profile smoke | **PASS, 7/3 expected skips** | Exact-SHA local export in main CI; startup/layout only. |
| Save/reload, turn warning and private handoff | **PASS in local-export browser CI** | Existing Chromium/WebKit campaign-save scenarios at the exact main commit; not rerun against Pages in this investigation. |
| Multi-hero meeting/exchange/merge/split | **NOT VERIFIED in browser** | Engine-backed and presentation acceptance exists in merged PR #339; current suite provides no equivalent cross-profile browser flow. |
| Settlement, Recruit All, visitor and transfer | **Recorded PASS in PR #340 local emulations at cited historical heads; latest head CI passes; NOT VERIFIED on deployed SHA** | PR #340 records phone portrait/landscape, iPad and desktop scenarios. Main does not include PR #340, so this is not production acceptance. |
| Battle resolution/report and artifact discovery | **NOT VERIFIED in browser** | Headless/scene tests exist; browser suite reaches the first battle prompt but does not complete and acknowledge a battle or discovery flow. |

The existing `playwright.config.cjs` suite runs desktop Chromium and WebKit projects and includes touch-sized landscape flows for tutorial battle prompt, save/reload and private handoff, Standard/Large setup, end-turn warning, capital selection/Tavern, action queue, recruitment, and army troop-slot transfer. Headless Godot coverage is broader for multi-hero, merge/split, battle, artifacts, and engine state. PR #340 adds settlement-specific local browser scenarios and screenshot records, but those are still PR evidence, not deployed acceptance.

| Flow | Current evidence | TAD v0.9 gap |
|---|---|---|
| Multi-hero, exchange, merge/split | Merged PR #339 Godot and existing integration checks; #340 browser is mainly settlement-oriented. | Add repeatable Playwright selection/detail and legal/illegal multi-hero operations, return focus and inventory conservation. |
| Settlement, Recruit All, visitors, Skip, transfers | PR #340 local browser runs and headless tests; latest PR CI passes. | Run on exact deployed merge SHA. Extend transfer to explicit quantity/cancel/invalid/max and both visitors, both orientations, portrait/landscape. Add semantic state assertions alongside visual checks. |
| Battle and battle report | Existing browser reaches first battle prompt; headless tests cover immutable outcomes/report interface. | Resolve battle through acknowledgment on WebKit/Chromium; verify report data, return focus, and no duplicate command on double tap. Mandatory acknowledgment is new coverage. |
| Turn transition and new day | Browser save/handoff and end-turn warning; existing profile startup. | Assert production/restock receipts, current day/gold, report persistence/privacy, input lock until acknowledgment, and that production reserves are not added to garrison. |
| Artifact discovery | Existing artifact panel and headless engine tests. | Browser discovery pause, Take/Leave, eligible recipient, View Hero, order stop/revalidation and repeat-tile trap behavior. |
| Map/footprint/fog | Engine footprint fixtures; one gate browser flow in #340. | Deterministic screenshot/hit test of capital and neutral plots, all map sizes/orientations, partial fog and wall taps. |

Keep #237 as the cross-profile harness and coverage matrix. Run interaction suites on profiles where the UI supports the flow, and retain the five-profile exact-SHA smoke. Do not treat a smoke pass, image-only transition check, local export, or emulated profile as deployed semantic acceptance or physical-device testing.

## 4. Reusable presentation components and mergeable slices

| Need | Reuse now | Bounded next slice |
|---|---|---|
| Garrison and visiting army rows | `settlement_troop_slots.gd`, `troop_panel.gd`, and #340 settlement management. Render garrison, visitor and reserves as distinct inventories; do not duplicate shared army troops per hero. | Finish/merge #340 after latest-head review and deployed acceptance. Keep the row implementation in settlement management files. |
| Visiting hero tabs | `troop_panel.hero_tabs` and existing hero detail/artifact controls. | Reuse tabs in the visitor row context; switching personal detail must not create a second troop inventory. |
| Troop quantity selection | Existing source/destination tap and drag affordance plus #331/#332 previews. #356 notes the engine lacks a legal maximum-stack query. | Presentation dialog can be authored independently in the settlement transfer slice, but must wait for a reviewed max contract or derive it only from a complete authoritative preview; show max, quantity, before/after and cancel. |
| Settlement recruitment | Existing `recruitment_panel.gd`, `settlement_management.gd`, `recruit_all_preview.gd`, and merged #333 contract. | Complete #340 integration and regression. No new local affordability/capacity rules. |
| Mandatory battle acknowledgment | Existing `battle_report.gd`, playback modes and immutable battle results. | Extend the same report's final state with one explicit acknowledgment and verified focus return; do not build a second battle system. |
| New-day report | No equivalent dedicated, immutable receipt panel identified in current presentation. Existing handoff and settlement event surfaces are reusable framing. | Bounded report component once engine supplies required day-transition data (see #356); block gameplay input until acknowledgment. |
| Artifact discovery | Existing `artifact_panel.gd`, artifact recipient picker, preview/commit and movement stop. | Extend this component to discovery Take/Leave and View Hero using existing commands; add order-stop and eligibility fixtures. |

Suggested implementation order that stays out of Agent 1's adventure-interface files: (1) finish settlement row/recruitment integration in #340/#336; (2) add the settlement quantity dialog in the #293 file boundary after the max-contract decision; (3) correct and regression-test rotated castle artwork under #297 without engine changes; (4) extend `battle_report.gd` for acknowledgment under #296; (5) add the new-day report as a separate component after #356 receipt data is approved; (6) extend `artifact_panel.gd` for discovery. Treat hero tabs as reuse, not a parallel widget. Keep map carousel, overlay and shared navigation decisions with the approved design owner.

## 5. Backlog reconciliation recommendation

| Issue | Recommendation for v0.9 migration |
|---|---|
| #293 troop slots/transfers | **Retain and extend.** Keep origin/fatigue conservation and the existing slot row. Specify quantity default/max, before/after, cancel, invalid reasons and accessible tap path. Resolve the missing legal maximum with #356 before presenting a numeric max. |
| #294 construction/Tavern | **Retain and integrate.** Reuse current building, Tavern and recruitment panels inside settlement management. Add responsive/regression coverage; do not create a second recruitment implementation. |
| #296 battle playback/results | **Retain and extend.** Preserve four playback speeds and immutable results; add mandatory acknowledgment, private durable report content, per-hero XP/progression and focus return as approved. Coordinate the minimal engine receipt gaps in #356. |
| #297 settlement art/footprints | **Retain and narrow to evidence.** Keep art provenance. Separate the six-cell authoritative engine contract from compact hamlet marker, fog-hidden fragments, and the rotated castle stretch defect. Add deterministic visual/hit evidence before changing art or hit adaptation. |
| #298 campaign/profile acceptance | **Retain and extend.** Reuse the deterministic practice scenario and profile matrix; add v0.9 day report, battle acknowledgment, settlement visitor/quantity and artifact-discovery sequences. Do not duplicate #237 infrastructure. |
| #336 unified settlement management | **Retain and transition into the v0.9 settlement slice.** Preserve PR #340 components and tests; refresh stale dependency/status text because #333 is merged. Keep it open until reviewed, merged and exact deployed acceptance passes. |
| #237 browser acceptance | **Retain as harness owner.** Keep one local-export and deployed Pages Playwright system. Add a coverage matrix that separates five-profile smoke, desktop engine/interaction suites, and exact-SHA release checks. |

This reconciliation is consistent with the broader proposed disposition in #355 and engine contract findings in #356. Do not close old issues solely because the interface changes; migrate unique acceptance criteria and ownership only after v0.9 approval and a recorded handoff.

## Evidence links

- [TAD v0.9 design PR #355](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/355)
- [Engine readiness issue #356](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/356)
- [Settlement footprint issue #297 and Agent 2 handoff](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/297)
- [PR #340 integration, latest head and validation](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/340)
- [Deployed main workflow at e8e08f9](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49722953154)
- [Deployed application](https://yanis-kr.github.io/warlords-of-the-last-crown/)

## Mobile regression and deployment follow-up (2026-12-16)

The readiness handoff was merged as [PR #357](https://github.com/yanis-kr/warlords-of-the-last-crown/pull/357) at `4c542a1`. At this historical checkpoint, PR #355 was on main and awaiting owner approval; it has since been approved and merged. The deployed game at that earlier checkpoint was `eeef0acfce082c222b79863a6f34237e86bd0588`; validation and deployment completed in [main workflow run 49825784912](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49825784912).

The existing five-profile suite was rerun against that exact deployed SHA using the single-worker `playwright.profiles.config.cjs` setup. Result: **7 passed, 3 expected non-phone safe-area skips** across iPhone 13 portrait/landscape WebKit, iPad Pro 11 WebKit, Pixel 7 Chromium and desktop Chromium. Manifest and SHA-scoped `.pck` requests matched; each profile recorded empty console-error and failed-request arrays. Captures are attached below. This is browser emulation, not physical-device acceptance.

| Capture | Emulated profile | Evidence |
|---|---|---|
| ![iPhone portrait menu on deployed build eeef0acf](evidence/mobile-interaction/iphone-portrait-eeef0acf.png) | iPhone 13 portrait, WebKit | `eeef0acfce082c222b79863a6f34237e86bd0588`, profile smoke passed. |
| ![iPhone landscape menu on deployed build eeef0acf](evidence/mobile-interaction/iphone-landscape-eeef0acf.png) | iPhone 13 landscape, WebKit | Same deployed SHA, profile smoke passed. |

The existing full interaction suite can now target Pages through the same Playwright configuration by setting `WARLORDS_WEB_URL` and the required full `WARLORDS_EXPECTED_SHA`. Each campaign flow checks the deployed manifest before opening the app. The local service-worker migration specs remain local-only and are skipped in remote mode. Against deployed `eeef0acf`, the existing phone-landscape roster transfer flow passed in Chromium and WebKit (2/2), and the recruitment flow passed in Chromium and WebKit (2/2). These are current-interface compatibility runs; their coordinate and image assertions should be replaced with the stable accessibility/test hooks defined by #237 as the v0.9 map interface lands.

### Regression boundary and renderer correction

Existing Godot interaction acceptance asserts that touch drag/pinch do not issue tile actions, recenter preserves selection and restores the camera, known settlement walls route only to a known gate, troop transfer conserves quantities and origin cohorts, and duplicate engine commands leave state unchanged. The Playwright transfer path currently checks visible roster changes after tap and drag, not authoritative quantities; it does not replace those engine assertions. New browser checks for selection/camera restoration, gate targeting and transfer conservation should use #237's stable public UI contracts rather than current button coordinates or direct state access.

The rotated castle rendering correction is isolated to `TerrainBoard`: fully explored 2×3 footprints use a clockwise-rotated copy of the existing 3×2 atlas so each source region stays square, while horizontal footprints continue to use the source atlas. Partially explored art continues using the same orientation-neutral fragment per known cell, so hidden footprint shape and gate position remain undisclosed. Neutral hamlets retain their compact village marker; all settlements still occupy six authoritative cells. The focused Godot regression now requires square source cells for all six rotated pieces. No footprint, collision, pathfinding, targeting or engine rule changed.

Local Godot 4.7.2 is not installed at the repository's configured `C:\Tools\Godot\4.7.2` path or on `PATH`. The existing PR workflow installs pinned Godot 4.7.2, imports the project, runs the full headless test runner, exports Web and runs Playwright. PR #362 passed that workflow and merged as `4876d1e57737fde15e430b8e323d696ee9612aeb`; the main workflow deployed this exact build successfully (run 49834019804).

Historical snapshot from the settlement-rendering follow-up: #199, #237, #293, #297, #298 and #336 were then open; #297 was waiting on explicit screenshot and fog/gate review after PR #362. Current status above supersedes that snapshot: #297 is closed complete with controlled evidence, and #237 remains the sole local/deployed browser harness, now under Epic D #361.

### Exact merge-build evidence (2026-12-16)

Pages served `4876d1e57737fde15e430b8e323d696ee9612aeb` after main run [49834019804](https://github.com/yanis-kr/warlords-of-the-last-crown/actions/runs/49834019804), whose Godot import/test, Web export, browser-upgrade checks, artifact upload and deployment all passed. The exact-build `test:profiles` run passed 7 and skipped 3 expected non-phone safe-area cases across iPhone 13 portrait/landscape WebKit, iPad Pro 11 WebKit, Pixel 7 Chromium and Desktop Chromium. The manifest matched the expected full SHA and profile browser-error/request-failure records were empty.

| Capture | Profile and evidence |
|---|---|
| ![iPhone portrait startup on build 4876d1e](evidence/mobile-interaction/iphone-portrait-4876d1e.png) | iPhone 13 portrait, WebKit; exact Pages build SHA shown in-game. |
| ![iPhone landscape startup on build 4876d1e](evidence/mobile-interaction/iphone-landscape-4876d1e.png) | iPhone 13 landscape, WebKit; same deployed SHA. |
| ![Capital map after starting a campaign on build 4876d1e](evidence/mobile-interaction/settlement-map-chromium-4876d1e.png) | 844×390 phone-landscape viewport in Chromium; exact SHA shown in-game. The capture shows the default capital/map state, not the rotated-footprint variant. |

Against this deployed SHA, the existing recruitment-from-Kingdom and army-management tap/drag flows passed in Chromium and WebKit (4/4, one worker). An initial parallel browser attempt had a transient Chromium canvas startup failure; its sequential rerun passed, and a later sequential run passed all four flows. These current-screen tests remain coordinate based; no new selectors or competing browser infrastructure were introduced. No physical-device test was performed.

### Next assignments after this patch

1. In #297, verify fully explored horizontal and rotated settlement screenshots with a controlled seed, plus partial-fog fragments and gate hit behavior across supported map sizes. The current map capture is representative exact-build evidence only; do not infer engine occupancy defects from sprite size.
2. In #237, publish the stable map and roster accessibility/test-hook contract first. Then add browser tests for gesture isolation, selection and camera restoration, capital/hamlet gate targeting, exact troop/origin conservation and duplicate tap handling. Keep the same five-profile startup smoke and run semantic flows only where supported.
3. Use #340/#336 for settlement management integration and transfer interaction once its current-head review and deployment evidence are ready. Do not copy its components into a second screen.

## Controlled settlement rendering follow-up (2026-12-16)

Rechecked main and the Pages manifest at exact SHA `3fd94d6ca25cb06b7a76565ccc958278ff06069b`. Godot 4.7.2 is available locally at the project's configured path. Its full existing `tests/test_runner.gd` suite passed after asset import. The focused capture script and screenshots are preserved in [settlement-rendering evidence](evidence/settlement-rendering-final/README.md).

At deterministic seed 297, the capture matrix covers Extra Small/Tutorial (24×24), Small/Seeded Small (40×40), Standard (64×64) and Large (96×96). It also checks the footprint acceptance seeds 1, 17, 23, 42, 8901 and 9201 for Seeded Small, Standard and Large. All 375 recorded settlement placements occupy exactly six cells within a 3×2 or 2×3 rectangle. The only generated 2×3 orientation in those maps is the tutorial neutral hamlet; capitals and other settlement plots are horizontal. The tutorial hamlet intentionally uses the compact village marker. There is no actual rotated-capital placement to screenshot without changing map generation, so the rotated castle artwork captures explicitly use a synthetic renderer fixture on the tutorial's vertical six-cell gate.

Controlled full, partial and fog-only captures preserve each observed-cell rule. Fully observed plots show the six atlas pieces and gate marker; partial views reuse the same neutral fragment for known cells; unexplored plots disclose no settlement art. Focused portrait/landscape captures record a ~35 px tile at 390×844 and 844×390. The focused script hit-tested every visible footprint cell in each screenshot fixture and confirmed all six resolve through the authoritative footprint map to their settlement gate. Existing main-scene acceptance also covers a scouted wall whose gate is unknown (no route information), and the known-gate case (gate focus without campaign mutation). No engine, fog, collision or pathfinding rule changed.

The exact-deployed five-profile Playwright smoke on SHA `3fd94d6` passed 7 and skipped 3 expected non-phone safe-inset checks. This run covers startup/layout, not semantic gameplay. #237 remains blocked on Agent 1's agreement about ownership and placement of stable map/roster hooks; the request is recorded in [issue #237](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/237#issuecomment-7777721639). No shared UI or campaign-save spec was modified while awaiting that coordination.
