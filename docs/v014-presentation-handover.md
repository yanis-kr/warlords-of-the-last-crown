# v0.14 presentation handover

Working notes for whoever continues the player-facing work. Mechanics, army management and final release integration are in `v014-engineering-handover.md`. GitHub issues hold the evidence; this file holds what is easy to lose.

## State

| Work | Issue | State |
| --- | --- | --- |
| City management | #558 | Merged (#601) and live |
| Hero rewards, one-row slots | #604 | Merged (#606) and live |
| Kingdom names, level-up wording | #607 | Merged (#608), b9c9567 |
| Start screens | #609 | Merged (#611) and live, 2550284 |
| Kingdom Report, Journal, ending | #561, #563 | Merged (#614) and live, 9f053a9 |
| Battle question, battle result, forecast badges, neutral figures | #562, #613 | Merged (#622) and live, f9fba5c. Forecast before an offer to join: branch `v014-forecast-motion` |
| Hero sheet | #556 | #624. Moving artifacts: `item_drag.gd` (hold, carry, drop), `hero_sheet.gd` (places and marks), `troop_panel.gd` (the engine calls) |
| Portraits | #560 | Live; the owner chose Set A |
| Building art | #598 | Final pictures needed from the art agent or the owner |
| Motion and polish | #564, #235 | Branch `v014-forecast-motion`: `motion.gd`, three short movements |

## Things to know

- Start screens: `start_menu.gd` draws the pages and only emits signals; `main.gd` starts, saves and restores. Rules are in TAD v0.13 §3.1.
- `game_guide.gd` states real rules. A change to movement, combat, building, recruitment, Merge and Split, heroes or victory must update it.
- Browser tests open menus by control name through `tests/web/helpers/menu.cjs`. Do not add coordinates.
- The map draws `board.forecasts` (`[{tile, category}]`) and a landmark's `leader` troop. Without them it shows no badge and the generic marker. `board.hint_area` keeps badges off the hint; `tools/hud_snapshot.gd … new neutrals` renders every figure.
- `RavenTheme.page_style()` is the parchment with margins clear of its corner ornaments; use it for text.
- `tools/report_snapshot.gd` and `tools/battle_snapshot.gd` render these screens without a browser. Their text is smaller than on a phone; judge sizes in browser pictures.
- `building_*` and `city_backdrop_*` artwork is still marked `temporary` in the manifest: cut from existing pictures, not final art (#598).
- The practice map ("Start Tutorial") has no player-facing entry any more; its code and tests remain.

## Needs a physical iPhone

Everything above was checked on emulated WebKit only. Still open on a device: Safari's bars and safe areas on the start screens, text size, touch comfort, animation smoothness (#463).
