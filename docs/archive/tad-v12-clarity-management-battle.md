# TAD v0.12 — Gameplay clarity, kingdom management and battle presentation

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Status: **scope approved by the owner in the v0.12 goal brief (2026-12-21); independent review recorded in the PR.** Epic: #521. Where this document conflicts with TAD v0.11 or earlier it wins; v0.8 to v0.11 engine rules carry forward unchanged unless a reproducible defect is recorded in the child issue first. iPhone portrait only (375x667 and 430x932, Safari safe areas). No multiplayer (#149 stays deferred), no new factions, no major combat balance change.

**Why this release exists.** The owner physically played v0.11 on an iPhone through campaign victory on Day 15, including losing and recapturing the Human Capital, capturing the Orc Capital and defeating enemy heroes. The playtest exposed functional, visual and communication deficiencies. The owner's observations are recorded in #463; device model, iOS version and tested build SHA were **not reported** and are not asserted here. Nothing in v0.12 claims unconditional physical acceptance; the final physical session stays with the owner (#463).

**Evidence classes.** *Observed* = reported by the owner. *Investigation* = read from code by independent subagents, not yet reproduced unless stated. Each child issue classifies its defect as engine, presentation, asset or deployment.

## 1. Work breakdown

| Milestone | Issue | Area |
| --- | --- | --- |
| A Gameplay correctness, economy, turn reporting | #522 Construction status and building management | presentation |
| | #523 Treasure chest interactions | presentation (engine to confirm) |
| | #524 Unfinished actions and End Turn confirmation | engine query, presentation |
| | #525 Kingdom Report and Kingdom Journal | engine data, presentation |
| | #526 Settlement markers and notifications | presentation, notice lifecycle |
| | #527 Movement points display and attack eligibility | presentation |
| | #528 Capture economy and occupation display | presentation |
| | Site visits that appear to do nothing (Library, Mercenary Camp) | presentation (owner addendum) |
| | Army-bonus artifacts replace personal hero bonuses | engine data (owner addendum) |
| B Hero, settlement, troop, scouting presentation | #529 Hero identity and faction portraits | presentation (wrong key) |
| | #530 Troop artwork and transfer usability | presentation, asset mapping |
| | #531 Individual troop movement and unit statistics | presentation, documented engine gap |
| | #532 Graphical enemy scouting | presentation, deterministic estimation |
| | #533 Visual direction and cohesion | art |
| C Animated combat, journal, integration | #534 Animated battle resolution | core events, presentation |
| | #535 Campaign journal and victory screen | engine data, presentation |
| | #536 Validation and integration acceptance | tests, release |

Delivery is three consolidated PRs (one per milestone), each with an independent review and a full regression at the integration boundary, then merge, deploy and live-SHA verification.

## 2. Reconciliation
- **#462 / #463:** all #462 engineering children (#464 to #474, #503) are closed; #463 stays open as the only physical gate. The owner's v0.11 campaign observations are recorded in #463, and the findings transfer to #522 to #535 with explicit links. #463 is not closed and v0.11 is not described as product-ready.
- **#127 into #227:** #127's optional first-time-player observation moves into #227 (iPhone portrait only). Landscape, iPad, desktop and Android wording is retired as obsolete per TAD v0.10 and v0.11.
- **#235:** keeps bounded animation and polish. Static visual cohesion is owned by #533, animated battle by #534; no work is duplicated.
- **#149:** deferred, unchanged.

## 3. Milestone A — Gameplay correctness, economy and turn reporting

### 3.1 Construction status (#522)
One status model drives City Details and Construction. Each status has a procedural icon, a distinct background and a short label; color is never the only signal.

| Status | Icon | Label |
| --- | --- | --- |
| Built | green check | Built |
| Available | gold hammer | Available |
| Under construction | blue hourglass | Building |
| Insufficient funds | orange coin | Need gold |
| Missing prerequisites | gray padlock | Locked |
| Slot occupied | gray clock | Busy |

There is one construction slot per settlement and no queue, so "Queued" is not shown. Priority when several apply: Built, Under construction, Locked, Slot occupied, Insufficient funds, Available. Built buildings show current benefits; the active project shows days remaining, completion day and a progress bar; each requirement is stated once.

### 3.2 Treasure chests (#523)
Guarded chests are intentionally locked while their protecting band lives (`Guardians.locked`). A reachable treasure must always yield feedback: reward dialog (art, quantity, confirm); a choice where supported; "guarded by ..." with location; or the movement restriction. Collected chests disappear or show spent. Rewards are granted exactly once.

### 3.3 Unfinished actions (#524)
Pending actions are *actionable decisions* (block End Turn with a justified warning) or *optional advice* (never blocks, never repeated). A city whose only legal action is covered by a project underway is not unfinished. A warning names the exact action and offers direct navigation, in a compact framed dialog.

### 3.4 Kingdom Report and Journal (#525)
Start-of-turn compact report from authoritative engine events: day/week, previous treasury, income by settlement and other sources, expenses, net change, completed construction, new troops, attacks and defenses, casualties, captured/lost settlements, occupation and recovery, level-ups. Rows tap through to the hero or settlement. One-tap dismiss; reopen via the Kingdom Journal. Saved with the game (receipt version; old receipts still load). Hot-seat privacy per audience is preserved.

### 3.5 Settlement markers (#526)
The persistent yellow circle is the settlement notice dot (completed/recruited/replenished/Undefended notices), previously cleared only at the owner's next turn. Marker taxonomy: selected (double gold ring with brackets), available action (gold pennant), completed construction (green tick), visiting army (blue shield with count), Undefended (own glyph). Opening or acknowledging the city clears completed/recruited notices. Markers never cover the gate or intercept taps.

### 3.6 Movement points (#527)
Movement is stored in quarter points; fractional MP is real. Display is always `remaining / maximum MP` in decimals (0.75 / 8 MP). Previews show available, required and remaining-after-confirmation; refusal always states the reason ("Attack requires 1 MP. You have 0.75 MP remaining."). Rules unchanged.

### 3.7 Capture economy (#528)
TAD 18.2 occupation is retained: capture sets a one-turn occupation with zero income and suspended production, then income and production resume automatically. During occupation new recruitment and construction stay provisionally disabled (TAD 18.2), and the UI must say so rather than offer them. The UI shows normal income, current income, resume day and the production countdown state.

### 3.8 Site visits (owner addendum)
**Cause (investigation, read from code):** standing on a chest or artifact opens its prompt automatically, but an unguarded Library (`improvement`) and a cleared Mercenary Camp (`production`) only reveal a small drawer button ("Visit" / "Recruit"). Nothing opens and nothing is said, so the tile looks dead; a Library already used by every hero in the army, or a still-guarded site, also gave no explanation. **Rule:** arriving on a usable site opens its dialog; an unusable one states why (`GameState.site_feedback`). Not reproduced on a device.

### 3.9 Army-bonus artifacts (owner addendum)
Artifacts no longer grant personal hero attack or defense. Armor of the Immortal becomes +10% troop defense, Iron Helm +3% troop defense and Steel Blade +5% troop attack, using the existing army bonus channels (highest commander applies, no stacking across heroes). Item ids are unchanged so saves load. Leadership, income, movement and scouting artifacts are already army or kingdom effects and stay.

## 4. Milestone B — Hero, settlement, troop and scouting presentation

### 4.1 Hero identity (#529)
Hero portraits derive from persistent hero identity, never from the visited settlement. Settlement culture, ownership and visiting hero faction are distinct concepts. One shared lookup replaces three duplicated tables.

### 4.2 Troop artwork and transfer (#530)
`portrait_for` never returns null. Transfers use an automatically computed maximum legal quantity (destination capacity, leadership, unit weight, existing restrictions), projected counts, and a compact two-sided layout.

### 4.3 Individual troop movement (#531)
The engine tracks one movement fraction per army; all stacks share the slowest allowance. The unit panel shows base, remaining and effective movement and names the limiting stack. **Documented gap and proposed semantics:** per-stack accounting does not exist. If ever required, track a spent fraction per troop cohort, merge with the *higher* spent fraction, split by copying, and keep garrison fatigue per batch. This is a proposal only; fundamental movement rules do not change in v0.12. Tests prove split, merge and exchange never restore spent movement.

### 4.4 Graphical scouting (#532)
A reusable troop card shows ranges (e.g. Spearmen 20-30), strength, threat and confidence. Ranges follow the TAD 9.10 tier (Poor to Excellent; the radius-to-tier mapping stays provisional) and show exact numbers only where that tier permits (Excellent). Ranges are deterministic (seeded from match seed plus target tile); a test must show that repeated inspection, and the range edges as true counts change over time, do not leak more than the tier allows.

## 5. Visual direction (#533)
Original medieval fantasy cohesion: shared panel styles, ornamental frames, readable typography, recognizable building icons. HoMM I/II, Warlords and King's Bounty are references for usability and atmosphere only; no protected artwork is copied. Reuse approved assets, record provenance, prioritize clarity over decoration.

## 6. Milestone C — Animated battle (#534)
The combat engine already resolves simultaneous rounds with a seeded RNG and applies rewards before presentation. v0.12 adds a **pure, read-only event stream** (battle_start, round_start, hit, collapse, round_end, adjust, battle_end), aggregated per stack per round and capped like existing round details. `adjust` records post-resolution engine corrections (saved troops, stranded heroes) so folded events equal the engine result. Events are not saved; a test asserts saved-game bytes and the `report_history` projection are unchanged by recording. Recording never consumes RNG, changes order, runs combat twice or grants rewards twice. The presenter shows both armies on one portrait screen with Normal, Double, Skip and Replay; it folds the same events whether animated or skipped, so final state is identical. Reduced motion (`prefers-reduced-motion`) steps per round without tweens. Reports without events keep the existing view.

## 7. Campaign journal (#535)
A new saved `campaign_stats` per faction (captured, lost, won, lost battles, heroes defeated, artifacts found) feeds a graphical Victory/Defeat summary and an expandable day-grouped timeline; detailed history remains a secondary view. Old saves default to zero and are labeled untracked.

## 8. Validation (#536)
Deterministic scenarios and layers:

| Scenario | Layer |
| --- | --- |
| Building status transitions | GDScript + Playwright |
| Treasure chest collection | GDScript |
| End Turn without false warnings | GDScript + Playwright |
| Daily report and treasury reconciliation | GDScript |
| Settlement marker dismissal | GDScript + Playwright |
| Adjacent attack with insufficient movement | GDScript + Playwright |
| Individual troop movement | GDScript |
| Capture and occupation recovery | GDScript |
| Human hero visiting an Orc settlement | GDScript + Playwright |
| Every troop type rendering | GDScript coverage + Playwright pixel check |
| Capacity-limited transfers | GDScript + Playwright |
| Scouting information restrictions | GDScript |
| Animated vs skipped battle equivalence | GDScript |
| Campaign victory and history | GDScript + Playwright |

Screenshots are inspected for correctness; capture alone is insufficient. Targeted tests run during development, the complete regression at each milestone boundary. Emulated WebKit is always labeled as emulation.

## 9. Release criteria
Each child's acceptance is met with behavior tests and inspected screenshots at both sizes; CI is green on the deployed commit and the deployed `version.json` commit equals `main`; the owner performs #463 on a physical iPhone. Until then the release is a candidate, never product-ready.
