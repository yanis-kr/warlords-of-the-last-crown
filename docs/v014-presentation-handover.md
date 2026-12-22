# v0.14 presentation handover

Working notes for whoever continues the player-facing work. Mechanics, army management and final release integration are in `v014-engineering-handover.md`. GitHub issues hold the evidence; this file holds what is easy to lose.

## State

| Work | Issue | State |
| --- | --- | --- |
| City management | #558 | Merged (#601) and live |
| Hero rewards, one-row slots | #604 | Merged (#606) and live |
| Kingdom names, level-up wording | #607 | Merged (#608), b9c9567 |
| Start screens | #609 | In review |
| Hero sheet, portraits, building art | #556, #560, #598 | Next |
| Kingdom Report, battle, chronicle, motion | #561, #562, #563, #564, #235 | After that |

## Things to know

- Start screens: `start_menu.gd` draws the pages and only emits signals; `main.gd` starts, saves and restores. Rules are in TAD v0.13 §3.1.
- `game_guide.gd` states real rules. A change to movement, combat, building, recruitment, Merge and Split, heroes or victory must update it.
- Browser tests open menus by control name through `tests/web/helpers/menu.cjs`. Do not add coordinates.
- `building_*` and `city_backdrop_*` artwork is still marked `temporary` in the manifest: cut from existing pictures, not final art (#598).
- The practice map ("Start Tutorial") has no player-facing entry any more; its code and tests remain.

## Needs a physical iPhone

Everything above was checked on emulated WebKit only. Still open on a device: Safari's bars and safe areas on the start screens, text size, touch comfort, animation smoothness (#463).
