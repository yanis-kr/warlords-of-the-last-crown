# Archive: earlier design versions

History only. The rules of the game are in the [TAD](../TAD.md), which replaced all files below on 2026-12-30 (#934). They are kept as they were, with their status lines, "supersedes" notes, retired Orc rules and work plans; only their links were adjusted. Nothing here governs the game.

Notes in art manifests, provenance records, evidence and closed issues that name a version, such as "TAD v0.13 7.1", mean these files.

| File | What it was |
| --- | --- |
| [tad-v07-consolidated.md](tad-v07-consolidated.md) | The former `docs/TAD.md`: base text of v0.7 with later amendments |
| [tad-v08-management.md](tad-v08-management.md) | Hero, army and settlement management |
| [tad-v09-adventure-interface.md](tad-v09-adventure-interface.md) | Adventure interface, contract gaps, backlog of that time |
| [tad-v09-browser-acceptance.md](tad-v09-browser-acceptance.md), [tad-v09-presentation-readiness.md](tad-v09-presentation-readiness.md) | Status reports |
| [tad-v10-iphone-first.md](tad-v10-iphone-first.md), [tad-v11-iphone-playability.md](tad-v11-iphone-playability.md) | iPhone portrait |
| [tad-v12-clarity-management-battle.md](tad-v12-clarity-management-battle.md) | Clarity, kingdom management, battle presentation |
| [tad-v13-raven-crown.md](tad-v13-raven-crown.md) | The Raven Crown look, city screen, movement frame |
| [tad-v14-rival-human-kingdoms.md](tad-v14-rival-human-kingdoms.md) | Rival Human kingdoms |
| [tad-v15-platforms-and-worlds.md](tad-v15-platforms-and-worlds.md) | Platforms, maps, exchange, city management |
| [extra-small-poc.md](extra-small-poc.md), [roadmap.md](roadmap.md) | Plans of the first prototype |

## Where each section went

"→" names the section of today's TAD. "Dropped" means that nothing in it is a rule of today's game.

### tad-v07-consolidated.md

| Section | Now |
| --- | --- |
| Header, status, revision history | Dropped: approval state and history |
| 1, 1.1, 1.2 Vision and principles | → 1 |
| 2–2.3 Victory | → 2 |
| 3 Civilizations | → 3; Orc rules dropped (#585, #869) |
| 4, 4.1, 4.2 Maps, Extra Small, Small | → 4, 4.3 |
| 4.3 Campaign pacing | → 4 (target length), 29 |
| 4.4 Standard and Large setup | → 4, 4.1, 4.4 |
| 4.5 Guardian placement | → 4.2, 4.5 |
| 4.6 Classic | → 4.6 |
| 5–5.2 Time | → 5 |
| 6.1–6.7 Movement | → 6.1–6.7 |
| 6.8 Permanent map objects | → 14.7, 24.4 |
| 7–7.3 Interface and fog | → 7, 31, 28.6 |
| 8–8.4 Troops | → 8 |
| 9–9.10 Heroes | → 9 (prices and Tavern 9.2, leadership 9.3, stacking 9.4, limit 9.5, scouting 9.10) |
| 10–10.3 Levels | → 10 |
| 11–11.2 Death | → 11 |
| 12–12.4 Combat | → 12–12.3 |
| 12.5 Presentation | → 34 |
| 12.6 Forecast | → 12.6 |
| 13–13.2 Rewards | → 13 |
| 14.1–14.7 Settlements | → 14.1–14.7 |
| 15.1–15.3 Garrison | → 15; lanes → 32.2 |
| 16.1–16.8 Production | → 16, 32.1 |
| 17.1–17.4 Start | → 17; combat strength of the opening → 29 |
| 18–18.3 Conquest | → 18 |
| 19–19.10 Economy | → 19 |
| 20 Production and leadership | → 20 |
| 21 Neutral recruitment | → 21 |
| 22–22.3 Artifacts | → 22 |
| 23 Buried artifact | → 23 |
| 24.1–24.3, 24.6, 24.7 | → the same numbers |
| 24.4 Guards | → 24.4 |
| 24.5 Neutral configurations | → 4.5, 14.3, 21; the provisional table is dropped, the maps hold the numbers |
| 25–25.6 Kingdom Overview | → 32.5 |
| 25.7 Notifications | → 31.7 |
| 26–26.2 Settlement interface | → 32, 15.2 |
| 27 Hero history | → 26.3 |
| 28–28.6 Turn | → 28, 28.6 |
| 29, 30, 31 Progression, playstyles, balance | → 29; worked arithmetic of 31.2–31.10 dropped, the tests hold it |
| 32–32.2 Implementation | → 1.1, 16.3; state layout is in the code |
| 32.3 Contracts | → 42 |
| 32.4 Art baseline | → 30 and the style bible |
| 33–33.11 Required validation | → 39; the tests are the list |
| 34, 34.1 Roadmap | Dropped: old plan |
| 35 Deferred features | → 40 |
| 36.1 Decisions, 36.2 Baseline values | → 41 and the sections themselves |
| 36.3 Provisional decisions | → 41, "still open for tuning" |
| 37 Extra Small acceptance | → 4.3; status dropped |
| 38–38.5 Tutorial | → 37.3 |
| 39 Mobile experience | → 30, 32 |
| 40 Validation contracts | → 39, 42 |
| 41.1 Army identity | → 9.4 |
| 41.2 Meetings, splits, shared tiles | → 33.4, 33.5 |
| 41.3 Leadership artifacts | → 22.3 |
| 41.4, 41.5 Navigation, opportunities | → 28.6, 31, 33.1 |
| 41.6 Delivery, 42 pointer to v0.13 | Dropped: work plan |
| Public intelligence, daily receipts, tip, rumors | → 26.1, 26.2 |
| Watchtowers | → 25 |
| v0.16 saves | → 38 |

### Versions 0.8 to 0.12

| File and section | Now |
| --- | --- |
| v0.8 Existing code, required acceptance, backlog, open decisions | Dropped: work plan |
| v0.8 Identity and persistence | → 9.4 |
| v0.8 Military strength | → 33.1 (Army Power, #646) |
| v0.8 Command conventions, meet, merge, split, exchange, recruitment | → 33.3–33.5, 22.3, 16.3; contracts in [merge and split](../v08-army-merge-split-contracts.md), [exchange](../exchange-contracts.md), [recruiting](../recruit-split-contract.md) |
| v0.8 Navigation, responsive management | → 28.6, 31, 32 |
| v0.9 interface 1, 2, 3 Map, status, lists | → 30, 31; the always visible eight-way dial is optional today |
| v0.9 interface 4, 5 Management, transfers | → 32, 33 |
| v0.9 interface 6 Turn safety, reports, artifacts, results | → 28.6, 26.2, 22.2, 34 |
| v0.9 interface 7 Footprint; entrance amendment | → 14.7 and [settlement gates](../settlement-gates.md) |
| v0.9 interface 8 Layout sketches | Dropped: replaced by 32 and 33 |
| v0.9 interface 9–17 | Dropped: supersession lists, contract gaps, backlog, plans, reviews, checklists; 13.1 interaction targets → 30 |
| v0.9 browser acceptance, v0.9 presentation readiness (all sections) | Dropped: status reports |
| v0.10 1 iPhone portrait only | → 30 (three more platforms since #641) |
| v0.10 2, 10 CI, release acceptance | → 39 |
| v0.10 3, 4, 5 HUD, route preview, castles | → 31.1, 31.2, 14.7 |
| v0.10 6, 7, 8, 9 City, hero, tutorial, dialogues | → 32, 33.2, 37.3, 35.1 |
| v0.11 1 Platform and rules | → 30 |
| v0.11 6a Combat preview | → 12.6 |
| v0.11 2–6, 7, 8 | Dropped: work breakdown, defects, approval gates, release criteria |
| v0.12 1, 2, 8, 9 | Dropped: work breakdown, reconciliation, release criteria; validation → 39 |
| v0.12 3.1 Construction | → 14.5, 32.1 |
| v0.12 3.2, 3.8 Chests, site visits | → 24.1, 36 |
| v0.12 3.3 Unfinished actions | → 28.6 |
| v0.12 3.4 Report and Journal | → 26.2, 26.3 |
| v0.12 3.5 Markers | → 31.7 |
| v0.12 3.6 Movement points | → 6.1, 31.6 |
| v0.12 3.7 Capture | → 18.1–18.3 |
| v0.12 3.9 Artifacts | → 22 |
| v0.12 4.1–4.4 Hero, troops, movement, scouting | → 33.2, 33.3, 6.3, 9.10 |
| v0.12 5 Visual direction | → 30 |
| v0.12 6, 7 Battle, journal | → 34, 26.3 |

### Versions 0.13 to 0.15

| File and section | Now |
| --- | --- |
| v0.13 0, 2, 11, 13, 14, 15, milestones | Dropped: scope, baseline, delivery |
| v0.13 1, 10 References, asset production | [Art hand-off](../design/v0.13/art-handoff.md) and [style bible](../design/v0.13/style-bible.md) |
| v0.13 3 Theme and accessibility | → 30 |
| v0.13 3.1 Start screens | → 4.1, 37.1 |
| v0.13 4, 4.1 Navigation, layout budgets | → 31.1, 31.7; pixel budgets dropped, the layout tests hold them |
| v0.13 5 Movement frame | → 31.6 |
| v0.13 6 Settlement geometry | → 14.7, 4.2 |
| v0.13 7, 7.1 Hero sheet, city | → 33.2, 32.1 |
| v0.13 8, 9 Reports, motion | → 26.2, 34, 30 |
| v0.13 12 Decisions D1–D10 | Dropped: settled; what holds is in 30 to 34 |
| v0.14 Political identity, setup | → 3, 4.1 |
| v0.14 Forces and world | → 3, 4 |
| v0.14 Forecast | → 12.6 |
| v0.14 Neutral armies | → 7.2 |
| v0.14 Kingdom Report | → 26.2 |
| v0.14 Compatibility | → 38, 3 |
| v0.15 1 Scope and owners | Dropped: areas of work are in `AGENTS.md` |
| v0.15 2 Platforms | → 30 |
| v0.15 3 Maps | → 4, 4.2, 6.2, 31.1 |
| v0.15 4 Army Power | → 33.1 |
| v0.15 5 Rounds, power, moving things, hero, exchange, garrison, engine | → 34, 33.1, 33.3, 33.2, 33.4, [exchange contracts](../exchange-contracts.md) |
| v0.15 6 Tutorial | → 37.3 |
| v0.15 7 Tests | → 39 |
| v0.15 8 Saves | → 38 |
| v0.15 9.1, 9.2, 9.3 City screen, next city, world map | → 32.1, 32.3, 32.4 |
| v0.15 9.4, 9.5 Windows, menu | → 35 |
| v0.15 9.6, 9.7 Place buttons, what leads where | → 31.5, 31.3 |
| v0.15 9.8 Acceptance | Dropped: the tests hold it |
| v0.15 9.9 Recruiting | → 16.3 |
