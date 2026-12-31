# TAD v0.13 — The Raven Crown

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Status: **APPROVED by the owner on 2026-12-21 with the stated defaults for decisions D1 to D10 (section 12).** Implementation of Milestone A starts only after v0.12 is merged and its live SHA verified. Epic: see the epic issue linked from the PR. iPhone portrait only; **primary profile iPhone 14 at 390×844 on the Extra Small campaign (see §0)**. Engine rules, save format and balance are unchanged except where a section says otherwise; v0.13 as scoped needs **no save version bump and no migration** (§13).

## 0. Owner scope revision (2026-12-21, supersedes conflicting text below)

**Primary objective.** Deliver one polished, enjoyable, *complete* single-player campaign on an **iPhone 14** before the new presentation is extended to anything else. Success is a coherent, visually unified single-player strategy game against an autonomous Orc opponent.

**Primary reference configuration** (every v0.13 implementation and acceptance decision is measured here): iPhone 14, **390x844** logical portrait; **Extra Small** campaign; human-controlled **Human** faction; AI-controlled **Orc** faction; two factions; Raven Crown direction; existing gameplay and victory rules.

| Area | Revised scope |
| --- | --- |
| Device | 390x844 is the primary emulation profile; actual Safari chrome, safe areas and available canvas are accounted for; layouts stay responsive and 44x44 pt effective touch targets are kept. Other sizes (375x667, 430x932) are not redesigned or accepted in v0.13 and stay covered only by cheap existing regression checks. |
| Maps | Extra Small only gets dedicated graphical redesign and acceptance. Small, Standard, Large, the tutorial and hot-seat are **suspended**, not removed: scenarios, saves and engine compatibility are preserved and shared regression tests that cost little stay. |
| Reuse | Reusable components never hardcode Extra Small dimensions or iPhone 14 coordinates; those live only in the acceptance suite and profile data. |
| Default game (menus and setup revised in §3.1) | **New Campaign starts an Extra Small Human-vs-AI-Orc campaign immediately**, with no map, faction, player or hot-seat selection. Main menu: **Continue Campaign, New Campaign, How to Play, Settings**. Existing configurations stay reachable under **Advanced Setup**. |
| AI Orc | The existing `computer_opponent.gd` is audited first (no rewrite before inspection). The Orc uses the same engine rules as the human: no resource advantage, no knowledge of unexplored territory. It develops, recruits troops and heroes, defends its capital, explores, collects treasure and artifacts, evaluates strength, attacks suitable targets, captures and recaptures settlements and pursues victory. When the human ends the turn the AI plays automatically without a hot-seat handoff, visible enemy movement and attacks are shown (fog respected), "thinking" feedback is shown, and the human's Kingdom Report opens at the start of the next human turn. |
| Acceptance | A dedicated **Extra Small single-player suite at 390x844** plays New Campaign to victory or defeat and covers movement, autonomous Orc turns, construction and recruitment, treasure and artifacts, capture and occupation, hero progression, troop management, combat animation, save and resume (including AI turn boundaries), Kingdom Reports, victory and defeat. It detects AI deadlocks, endless turns, invalid commands, unresponsive controls and stalls. Deterministic scenarios guard regressions; multiple seeds evaluate balance. Engine correctness tests are not weakened. Expensive unrelated scenario validation moves to an on-demand compatibility workflow. |
| Milestone shape | A = playable Raven Crown Extra Small adventure map at 390x844 (theme, terrain, 3x3 settlements, ribbon, carousels, movement frame, default new-game flow, AI turn flow). **Owner visual approval gate after A is deployed.** B and C (hero/city, reports, battle, victory) continue on Extra Small only. The redesign is **not extended to other maps or the tutorial until the owner approves the complete Extra Small experience on a physical iPhone** (#463 remains the physical gate; emulation is never described as physical). |

Sections 4.1 and 11 quote budgets for 375x667 and 430x932; those figures remain valid arithmetic examples, but the 390x844 budget (to be recorded in issue A3) is the acceptance target and the others are not gated in v0.13.

Where this document conflicts with TAD v0.12 or earlier it wins *for presentation*. Engine rules from v0.8 to v0.12 carry forward. The written geometry, data and interaction requirements win over any illustrative detail in the concept images.

**Relationship to v0.12.** v0.12 (epic #521) is implemented on the unmerged branch `v012-a` and is not yet merged or deployed. v0.13 reuses and *skins* what v0.12 builds (status badges, Kingdom Report, settlement markers, unit stats, scouting cards, battle stage, campaign summary). It never re-implements them. **v0.13 implementation starts only after v0.12 is merged and its live SHA verified.** This proposal and its issues are independent of that work.

## 1. Visual references

All four images are owner-supplied AI concept illustrations (provenance: supplied with the v0.13 planning brief, 2026-12-21; generator and prompts not recorded by the owner; licence posture needs the owner's sign-off, §10). They are *references only*. A flattened screenshot never becomes a working UI; every label, count, icon and frame is rebuilt as live Godot nodes with dynamic text.

| Image | Role | What we take | What the written spec overrides |
| --- | --- | --- | --- |
| ![Map composition](../design/v0.13/01-map.png) `design/v0.13/01-map.png` | **PRIMARY composition** | Refined painted square-grid board, legible miniatures, upper roster ribbon, lower-left carousels, route dots, crossed swords, chest, bridge | Settlements are drawn as exact 3×3 cells with the gate in a fixed local cell (§6); in the image the castle gate sits near a corner. The 6 MP hero has a **yellow right half-frame** (§5), which the image does not show. Carousel frames use colour only; we add a number and a glyph. The lion crest is replaced by the raven. |
| ![Hero sheet](../design/v0.13/02-hero.png) `design/v0.13/02-hero.png` | Portrait, equipment, stat hierarchy, army inspection | Parchment stat band, seven equipment slots, army row, selected-unit strip, Split/Done | Three stacks become **six** slots in a fixed order (§4); equipment slots follow the real item model, not the seven pictured. |
| ![City scene](../design/v0.13/03-city.png) `design/v0.13/03-city.png` | Integrated settlement, hotspots, garrison, visitor | Illustrated scene with building hotspot tags, construction scroll, garrison and visiting-army panels, Build/Recruit | Every **actual** building and all six troop types are covered, including those absent from the image. Garrison capacity and transfers come from the engine. |
| ![Theme comparison](../design/v0.13/04-theme.png) `design/v0.13/04-theme.png` | Comparison sheet | Left: parchment, ink, ravens. Centre: timber, bronze, Nordic atmosphere. Right: illumination, used **sparingly** for victory and chronicles | The map in 01 takes precedence. Fleur-de-lis, wolf heads and human heralds in panels II and III are off-brand and are not used. |

Style direction: original art, raven heraldry, carved oak, aged brass, parchment, restrained knotwork. Avoid chunky retro pixels, perspective landscapes and oversized HUD panels. These images are 887–1536 px wide and 3.5–4.2 MB each; they live in `docs/design/` only and are never packed into the game export.

## 2. Baseline (verified on main `5cc85a7`)

| Area | State | Source |
| --- | --- | --- |
| Settlements 3×3 with one centred gate | **Shipped** since v0.10, for capitals **and** hamlets (`build()` loops both). Local gate cells N(1,0) E(2,1) S(1,2) W(0,1) already equal this brief. | `scripts/core/footprints.gd` `centered()`, `build()` |
| Gate movement | Three outward steps only (cardinal plus two outward diagonals); the other cells block all movement including flight | `scripts/core/movement.gd` `step_cost`, `docs/settlement-gates.md` |
| Road generation | `connect_roads` links each gate's access cell into one tree; an unreachable access cell can remain a stub | `footprints.gd:186-238` |
| Troop ids | **Seven** ids: spearmen, archers, cavalry, heavy_shooters, giant_eagles, wyverns, dragons. Wyverns have no leadership value and cannot join a leadership-checked army | `movement.gd:14-22` |
| Movement points | Quarter-point storage (`UNITS_PER_POINT = 4`); remaining MP is a rational number | `movement.gd:12,41-45` |
| Movement ring | Circular, 8 sectors, thresholds red ≤2, yellow ≤6, green >6, relative to the daily allowance | `scripts/ui/movement_ring.gd`, `tests/movement_ring_acceptance.gd` |
| Theme | No Theme resource, no `.tres`, no bundled font; styling is imperative `UiStyle` | `scripts/ui/ui_style.gd` |
| Terrain | Single `_draw` board using a 4×2 ground atlas, edge blending and overlays | `scripts/ui/terrain_board.gd` |
| Settlement art | `castle-3x3-{n,e,s,w}.png` (~300 KB each) plus single-orientation village/town art | `terrain_board.gd:35-50` |
| Save | Version 12 (`CASTLE_3X3_VERSION`); footprints are validated on load | `scripts/core/campaign_save.gd:12,118` |
| Export | Web, single-threaded, no extensions, gl_compatibility renderer | `export_presets.cfg:12-15`, `project.godot` |

**Stale documentation to correct in this release:** `docs/settlement-gates.md` still describes 3×2/2×3 plots and "version 10". `Footprints.castle()` and `_legacy_offsets` still contain 3×2/2×3 shapes for legacy layouts; the footprint test in A5 asserts 3×3 on every scenario and seed, including tutorial and extra-small, and any legacy-only path is proven unreachable or migrated.

**v0.12 overlap (do not duplicate; skin only).** #522 construction status and `status_badge.gd`; #525 Kingdom Report/Journal; #526 settlement markers; #527 MP display; #529 hero identity portraits; #530 troop art and transfer limits; #531 `unit_stats.gd`; #532 scouting cards; #533 static visual cohesion (**superseded by the v0.13 theme**; linked, not duplicated); #534 `battle_events.gd`, `battle_stage.gd`, `reduced_motion.gd`; #535 `campaign_summary.gd`. #235 (animation and polish) is related to the optional motion in §9; ownership is an owner decision (§12). #462 and #463 keep their original acceptance requirements; #463 stays the physical-iPhone gate. #149 stays deferred.

## 3. Theme, typography and accessibility

**Superseded for the interface (0.17.8, #837):** screens, windows and map controls are night blue and gold. The palette is in the [style bible](../design/v0.13/style-bible.md) and the pieces are in `RealmUi`. The palette, the theme resource and the frames below are the original plan.

**Palette (tokens in one Theme resource)**

| Token | Hex | Use |
| --- | --- | --- |
| ink | `#1B1410` | text on parchment (contrast > 10:1) |
| oak-dark / oak | `#2A1D14` / `#4A3322` | frames, toolbar, panel backs |
| bronze / brass-hi | `#8A6A32` / `#D9B45A` | trims, buttons, gold selection pointer `#F2C94C` |
| parchment / shadow | `#E9DCB8` / `#CDBB8C` | readable panels and scrolls |
| raven-navy / raven-blue | `#1C2C5A` / `#2F4B8F` | player heraldry, primary buttons |
| blood-red / moss | `#9E2A2B` / `#5E7A3A` | danger / ready |

**Typography.** One display face for **short titles only** (candidates, all SIL OFL 1.1: Grenze Gotisch, UnifrakturCook, Pirata One) and one high-contrast serif for body text and numerals (Source Serif 4, lining figures by default; Gelasio as alternate). Avoid fonts with oldstyle numerals as default. Latin plus Latin-1 subsets, at most three font files, budget 200 KB total; each ships with `OFL.txt` and a provenance row. Text is always dynamic; drawn glyphs (arrows, close) stay vector so they do not depend on fonts on the web.

**Accessible states.** Colour is never the only cue:

| State | Colour | Second cue |
| --- | --- | --- |
| Selected | gold `#F2C94C` | corner brackets and a pointer glyph |
| Ready / complete | green | check |
| Building / in progress | amber | hourglass and progress bar |
| Blocked / locked | grey | padlock |
| Danger / attack | red | crossed swords |
| Visitor | blue | crown |
| MP frame | red / yellow / green / purple | exact number and a spoken description |

**Safe areas.** Assumed worst case for the web app in standalone mode: 430×932 top 59 / bottom 34, 375×667 top 20 / bottom 0. Margins are 6 px. All budgets below are computed with these insets.

**Reusable Godot resources.** One `raven_theme.tres` applied at the root with type variations (`ButtonGold`, `PanelOak`, `PanelParchment`, `LabelScroll`, `LabelTitle`); nine-slice `StyleBoxTexture` frames (oak, parchment, scroll, ribbon, three button states, margins 24/32/40 px, flat 75% interior); an icon `AtlasTexture` atlas for buildings, statuses and badges; sprite anchors as data beside each atlas. `UiStyle` remains as a thin shim while about 12 K lines of UI migrate incrementally.

### 3.1 Start screens (owner, 2026-12-22, #609; supersedes conflicting text in §0 and earlier TADs)

- **Title.** The landscape with the castle stays free in the upper part; below it a small crown and the title, then wide equal buttons (#787): Continue Campaign, New Campaign, How to Play, Settings. Continue exists only with a valid save, shows its day, difficulty and kingdom, and is then the blue button; otherwise New Campaign is. A save that cannot be read is reported in words.
- **New Campaign** is one screen (owner, 2026-12-30, #920): the map, then every kingdom of that map with its color and who plays it. A tap on a kingdom names the next player: Human, AI Easy, AI Normal, AI Hard. "Humans" has a minus and a plus for the number of people and seats them: the first keeps their kingdom and the others are spread evenly round the map, so two start in opposite corners and three of six at every second kingdom. "All AI" sets every computer kingdom at once and leaves the people. At least one kingdom must be Human before Start Campaign can be pressed. There is no first-turn choice: kingdoms move in the order of the list, Blue first. Defaults are Blue as Human against Normal. Start Campaign remembers the choices; Back discards them. Where the screen is too short for one kingdom per row (under 800 CSS px for six, 700 for four), they stand in pairs.
- **Map** (owner, 2026-12-30, #917, #920). New Campaign offers Extra Small (XS on the button), Small, Standard, Large and [Classic](tad-v07-consolidated.md#46-classic-map). Below the choice stand the number of warlords, which counts every kingdom, and of neutral cities, then the size. The info button beside them previews where each kingdom starts, in its color, and the neutral cities. The hand-drawn maps, Extra Small and Classic, also show their land; a generated map does not, because its land is there to be discovered. The previewed map is the one the campaign uses. When two or more people play, choosing a map with another number of kingdoms spreads them again, as many as it has room for. The buttons are drawn 38 CSS px high in a touch area of 44.
- **Hot Seat** (owner, 2026-12-25, #807; any number of people since 2026-12-30, #920). Two or more kingdoms set to Human share one device. Every other kingdom is a computer of its own difficulty. Each color always has the same seat. The campaign opens on the pass screen, and each turn between the players ends on it. A first day with nothing to report opens with the Tip of the day alone, or without a Kingdom Report when tips are off (#889). When only one player is left, they play on without pass screens. Shared campaigns have no Hall of Fame entry. Online play stays deferred (#149).
- **What the AI levels do** (owner, 2026-12-30, #920). The line below the kingdoms says how the chosen rivals behave and by how much they multiply the score. The info button beside it explains all three levels, mixed levels and that a shared campaign has no score.
- **Rivals of different strength** (#920). The score and the Hall of Fame count them as their average difficulty, rounded down, so one Hard rival among Easy ones earns nothing extra. The garrisons of neutral cities follow the strongest rival, as in [TAD section 4.4](tad-v07-consolidated.md).
- **Saves.** Starting a campaign asks nothing and never touches a slot; it replaces the autosave (#920). New Campaign does not mention saves. Saving over a different campaign asks first and names what would be lost; saving the same campaign again does not ask. Leaving a campaign with unsaved progress asks first.
- **Settings** holds application preferences only: Animations (System, On, Off; stored as before) and About with version and build.
- **How to Play** offers one recommended Guided Tutorial, the Game Guide (written from the rules in the code; change it with them) and The Legend.
- **Suspended configurations** (custom seats and map seeds, the fixed Small map, the practice map) have no player-facing entry. Their setup screen, code, tests and saves stay; browser tests open it with `window.wotlcOpenAdvancedSetup()`.
- Menu sizes are CSS px, with touch heights of at least 44, and pages fit 390x844 and 390x664 without horizontal scrolling.

## 4. Adventure navigation

**Toolbar (unchanged).** Compact menu, gold, day, End Turn, 44 px high.

**Fixed selection ribbon** directly beneath it, with a **constant height (74 px at 375 wide, 82 px at 430 wide)**, so changing the selection never shifts the map. Layout: hero portrait (64×64, 72×72 at 430) at left; to its right a name row with the **exact remaining MP**; below it **six equal troop slots** in stable order: **Spearmen, Archers, Cavalry, Ordinary flyers (giant_eagles), Heavy shooters, Dragons**. Each slot shows the troop illustration, a count badge and a subtle empty state. The six slots are a **display capacity only**. Leadership, army composition and merged multi-hero armies are unchanged; no stack is discarded and no recruitment cap is created.

**Overflow.** Wyverns are not a leadership-legal player troop (no leadership value). If a wyvern stack or more than one hero ever appears in a selected army, the ribbon shows a seventh "+" chip (44×44) that opens the stack list; the six slots never reorder. Merged armies show the leading hero's portrait with a small "×N" badge; tapping it cycles heroes (grouped hero navigation) and the hero sheet lists all of them. See open decision D1.

**Interaction.** Tap a stack: unit stats (reusing v0.12 `unit_stats.gd`), movement remaining and the **limiting stack**. For a selected city the same space shows name, status, income and garrison; **current and normal income are shown separately** under occupation.

**Carousels (lower left).** Two independently swipeable vertical carousels, **Heroes** and **Cities**, each 54 px wide with 44×44 tiles, containing **every** owned hero and settlement. Selection scrolls into view automatically and the selected tile is kept clear of overlays. Single tap selects and centres the map; double tap opens details. No unintended move and no lost first activation tap. Pinch zoom, pan, route dots, two-tap movement and the crossed swords at the first known combat-triggering step are unchanged. A swipe that starts on a carousel never pans the map and a map pan never scrolls a carousel (hit-testing precedence: carousel rect first, map second). **Compact state:** each carousel collapses to a 54×54 chip (see §4.1).

**City badges** identify actionable construction, progress, completion, attacks and visitors. Priority (one shown, highest wins): **under attack > completed > ready to build > in progress > visitor**. A badge clears when the player acknowledges or acts on it (open the city, start construction, or the attack resolves); a completion badge clears when the city is opened.

### 4.1 Measured layout budgets

Arithmetic in CSS points. The canvas stretches to the safe-area window, so usable height is 667 at 375×667 (assumed full-screen, no notch) and 932 − 59 − 34 = 839 at 430×932. The 70% rule is measured against the full viewport height (467 and 652).

| | 375×667 | 430×932 |
| --- | --- | --- |
| Usable height | 667 | 839 |
| Toolbar (44 touch + 4 + 4 padding) | 52 | 52 |
| Ribbon (4 + 4 padding, name row 18/20, gap 2, slot row) | 74 | 82 |
| Fixed chrome | 126 | 134 |
| **Map height** | **541** | **705** |
| Map share of viewport height | **81.1%** (needs 467; +74) | **75.6%** (needs 652; +53) |
| Side margins | 8 + 8 → 359 | 8 + 8 → 414 |
| Portrait + 6 gap | 64 + 6 = 70 → 289 for slots | 72 + 6 = 78 → 336 for slots |
| Six slots | 6 × 44 + 5 × 5 = **289** (exact fit) | 6 × 50 + 5 × 7 = 335 |
| Touch target per slot | **44×44**, no overlap | 50×50 |

No compact alternative is needed for the six slots. If a font or six-digit-count rework ever needs more width, the fallback is a 56 px portrait (297 px for slots, 6 px gaps); slots never go below 44 and hit areas are never extended into the 5 px gaps. Counts above 999 render as "1.2k" so a badge covers at most about 55% of a slot.

**Carousels.** Each is 54 wide (44 tile + 4 + 4 padding + 2 border) at left margin 6 with a 4 px gap, right edge at 118. Height is 20 (title) + tiles at pitch 48 + 16 (chevron band), capped at 40% of the map height: 3 whole tiles plus a half-tile peek at 667 (204 px) and 4 plus a peek at 932 (252 px).

| Unobstructed map area (measured separately) | 375×667 | 430×932 |
| --- | --- | --- |
| Map area | 375 × 541 = 202,875 | 430 × 705 = 303,150 |
| Carousel footprint | 118 × 204 = 24,072 | 118 × 252 = 29,736 |
| Unobstructed, carousels only | **88.1%** of the map | **90.2%** |
| With the movement pad open (150×150 = 22,500 added) | 77.0% | 82.8% |
| Both carousels collapsed to chips (112 × 54 = 6,048) | 97.0% | 98.0% |

The ≥ 70% requirement holds at both sizes with margin even with the carousels and the pad counted as overlays. If the 375×667 canvas is ever run inside Safari with its URL bar (innerHeight ≈ 553) the map is 427 px: 64% of 667 but 77% of the visible 553; the acceptance text must state which it means, and the emulation profile used is recorded in the evidence. Current CI taps hard-coded coordinates on a 390×664 profile (`portrait-hud.spec.cjs`); v0.13 moves every one of them, and Milestone A rewrites those specs for 375×667 and 430×932 explicitly.

**Carousel behaviour.** Two independent vertical `ScrollContainer`s; a touch that starts inside a carousel frame belongs to it until release (dead zone about 10 px). Selection fires on release only, for a move under 10 px and a press under about 300 ms, so scrolling never selects or moves the camera. Horizontal drags inside do nothing; chevrons are indicators, not targets. Auto-reveal scrolls a changed selection fully into view, clear of the title and chevron bands (150 ms, instant under reduced motion); the camera recentres the selected entity outside the carousel and pad rectangles, and a carousel collapses to a 54×54 chip (selected tile plus count; the chip and title row form a 44×44+ target, state kept for the session) while a route preview or crossed-swords marker would sit beneath it. The movement pad moves to the lower right when open (a change from today's lower-left cluster; decision D10); 8 + 118 + 4 + 150 = 280 fits in 375. Single tap selects and centres immediately; a second tap on the same entity within the existing 450 ms double-tap window opens details. This **supersedes TAD v0.11 §8** (one tap on an owned city opens City Details), and the tests that assume it are rewritten. Tiles are release-action buttons with no hover or arming state, with a test that the first tap after load changes state. Hit-testing precedence, top to bottom: modal dialogs, toolbar, ribbon, carousel frames, open pad, map (pan, pinch, tile tap).

**Merged armies and overflow.** A carousel shows one tile per army (lead hero portrait, a 3 px offset card behind it, a count badge). In the ribbon a merged army shows a "1/3" pager on the portrait; tapping the portrait cycles heroes; name and stats follow the shown hero while MP and troops stay army-wide. Seven tiles cannot fit at 375 (7 × 44 + 6 × 5 = 338 > 289), so any type outside the six goes on a second page of the troop row, turned with a "1/2" button in the name row (a tap, because a swipe on the ribbon competes with map panning); cohorts of one type are summed and a tap opens the stack's card. Tapping the name/MP row opens the full army sheet. That row is 27 px tall, so the full-size way to the sheet is a second tap on the hero's card. Nothing is discarded or hidden. This refines the "+" chip in §4.

**Hero badge.** A hero with a level-up choice waiting carries the purple level-up arrow top-right on their card, whichever army is selected. The collapsed Heroes chip carries it while any hero has a choice waiting. It clears when the last choice is made (owner, 2026-12-22).

**Slots in one row.** The seven artifact slots, the hero's troop stacks and the visiting army and garrison stacks each stay in one row on every screen; tiles get smaller instead of wrapping. At 390 pt wide every slot keeps a 44 pt target. On narrower phones the artifact slots share the width and only their height is guaranteed (owner, 2026-12-22).

**Names.** Each side is named by its colour: "Blue Kingdom", with "Blue Capital" as its first city. The people (Human) is not part of the name (owner, 2026-12-22).

**City badges.** *(Amended by §7.1: recruitment has its own slot.)* Two slots per tile: an alert slot top-right and an independent visitor slot bottom-left, each a glyph of at least 16 px with shape, colour and accessibility label. Alert priority, highest wins: **1 under attack** (red crossed swords) › **2 construction complete, unacknowledged** (green check) › **3 construction actionable** (gold hammer; slot idle and a project affordable and unlocked) › **4 in progress** (blue hourglass with days left). Visitor: blue shield with a count capped at "9+". Clearing: *under attack* is derived and clears when no hostile army is adjacent and no attack notice from the current day remains; *complete* is a saved notice that clears when City Details opens, the Kingdom Report row is tapped, or at the end of the owner's next turn (the v0.12 rule), never on a plain select-tap; the other badges are derived from state and never stored.

## 5. Exact movement frame

Replaces the v0.12 circular ring. Remaining MP is **absolute**, not a percentage of the daily allowance.

- The frame traces the perimeter of the square hero portrait **clockwise from the top midpoint** at constant distance per MP. **1 MP = 1/12 of the perimeter** (P = 4s, so 6 MP ends at the bottom midpoint and covers exactly the right half). Fractions are preserved (quarter-points are real engine values); 0 draws nothing.
- Colour by band, applied to the whole trace: **(0, 3] red, (3, 6] yellow, (6, 12] green.**
- Above 12: a full green perimeter plus a **purple second pass** of (MP − 12)/12 of the perimeter, same start and direction, capped at a full purple frame at 24. The exact MP always stays visible in the ribbon, including above 24 (number only).
- A separate gold selection pointer (not drawn in a frame colour) marks the selected hero. On the map (#833) the selected hero also stands in a bold gold ring, outside the ring in the kingdom's colour. The pointer stands above the banner, or below the hero where the view ends or the square above shows something. It is left out when both squares do, so it does not hide a route, battle, site or army. On the whole map of a large campaign, where it spans several squares, it takes the side without markers and is always shown. An accessibility description reads, for example, "6 movement points remaining, yellow band, half frame".
- Implementation: a pure geometry function `point_at(distance)`, and a polyline in a mouse-transparent `Control._draw` (round caps). No shader. Integer maths: MP = allowance_units × (den − spent) / (4 × den); band tests multiply, they do not divide.

| MP | Fraction of frame | Colour | Purple pass |
| --- | --- | --- | --- |
| 0 | none | — | — |
| 0.25 | 1/48 | red | — |
| 1 | 1/12 | red | — |
| 2 | 1/6 | red | — |
| 3 | 1/4 | red | — |
| 3.25 | 13/48 | yellow | — |
| 6 | 1/2 (right half) | yellow | — |
| 6.25 | 25/48 | green | — |
| 9 | 3/4 | green | — |
| 12 | full | green | — |
| 15 | full | green | 1/4 |
| 18 | full | green | 1/2 |
| 24 | full | green | full (all purple) |

Tests cover all thirteen values plus 30 (number only), exact boundaries 3, 6 and 12, one perimeter segment per 1/12, polyline start, end and corner count, and a pixel check that **the 6 MP hero in the reference scene has a yellow right half-frame**. **This replaces `tests/movement_ring_acceptance.gd`** (it currently asserts 2.25 MP is yellow; v0.13 says red). The rewrite is an explicit issue (A9), never a silent edit. Call sites to migrate: `main.gd:1383,1581,1725,1754`, `terrain_board.gd:809`, `troop_panel.gd:349,475`, `test_runner.gd:6509-6723`. Rollback: the old ring stays behind a constant for one release.

## 6. Settlement geometry

All hamlets, villages, towns and castles occupy **exactly 3×3 equal cells at every zoom**. The art fills all nine cells with no inset and no interactive spill into neighbours. Keep or main hall is centred; corners are anchored; there is a **single gate inside the footprint**. Zero-based local (column,row): **N=(1,0), E=(2,1), S=(1,2), W=(0,1).** The engine already matches (§2); v0.13 is art, rendering and road work. Four directional variants share one perspective. Roads leave the exterior neighbour in the gate direction. The other eight cells block travel. Legal approaches, gate targeting from any visible part, visiting-hero placement, fog and ownership rules are unchanged (`docs/settlement-gates.md`).

Annotated diagram (world cells, zero-based; columns across, rows down; `C` castle cell, `H` hamlet cell, `g` gate, `=` road, `x` blocked footprint cell):

```
col:   0   1   2   3   4   5   6   7   8   9
row 0  .   .   .   .   .   .   .   .   .   .
row 1  .   C   C   C   .   .   H   H   H   .
row 2  .   C   C   g=  =   =   H   H   H   .      castle east gate E = local (2,1) = world (3,2)
row 3  .   C   C   C   .   =   H   g   H   .      hamlet south gate S = local (1,2) = world (7,3)
row 4  .   .   .   .   .   =   =   =   .   .
```

Road (all steps orthogonal): `(3,2) gate → (4,2) → (5,2) → (5,3) → (5,4) → (6,4) → (7,4) → (7,3) hamlet south gate`. Check: castle spans columns 1–3, rows 1–3, so its E gate is world (3,2); the hamlet spans columns 6–8, rows 1–3, so its S gate is world (7,3); (4,2) is the exterior neighbour east of the castle gate; (7,4) is the exterior neighbour south of the hamlet gate. No stub, no road through a wall. The diagram is an illustration of the *rules*; tests assert **properties** (one connected network, no dead-end stub, no road cell inside a footprint, each access cell is the exterior neighbour in the gate direction), not these exact tiles, because roads come from a seeded generator.

**Gate-road generator.** Pair gates (minimum spanning tree), route with A* preferring straight runs and penalising turns, forbid diagonal road steps, then remove dead-end leaves. Today's `connect_roads` can leave a stub when no path exists; the generator closes that gap. Roads are generated **for new maps only**; saved terrain is never re-roaded.

**Artwork.** Sprites are drawn over the 9-cell rect, anchored at the footprint top-left derived from the gate (`gate − centered(facing)`); gate cell offsets and hotspot cells live in JSON beside each sprite; the footprint index remains the source of truth for hit-testing, never the artwork bounds. The existing `_draw_settlement` outline box and gate badge are re-checked against "no inset".

## 7. Hero sheet, city scene and transfers

**Hero sheet** (02): portrait, class, level, XP, remaining/max MP, attack/defense/leadership/scouting, equipment, backpack, abilities, **six troop slots**, selected unit details and a contextual **Split / Done**. Persistent hero identity regardless of settlement culture (builds on v0.12 #529).

**City scene** (03): illustrated settlement with **tappable building hotspots**, each with an icon plus colour status (reusing the v0.12 status model), a construction scroll with progress, garrison and visiting-hero panels, capacity-aware transfers (reusing the v0.12 transfer limit) and Build/Recruit. Every actual building is covered, including those absent from the illustration. Hotspot positions are data, so the art can change without code. The illustrated background is art; tags, badges and text are live nodes.

### 7.1 City management revision (owner, 2026-12-22; supersedes conflicting text in §4.1, §7 and TAD v0.11 §8)

Presentation only. Prices, durations, prerequisites, production, reserves, capacities, recruitment restrictions, AI policy, TAD v0.14 rules and saves do not change. Every state shown below is read from the engine (`Construction.status`, `preview_recruit_all`, `preview_garrison_transfer`, `Economy`); presentation code never recomputes a rule.

**Test of success.** A first-time player who opens a city can say within a few seconds what is built, what is being built and when it finishes, what can be built, and which troops can be bought at what price.

**Shell.** City management covers the whole portrait screen; no part of the adventure map shows, whichever route opened it (map, Kingdom Report, end-turn queue). Reference viewport: iPhone 14, 390×844, and the same phone inside Safari with its toolbars, 390×664; nothing needed for a decision or a purchase may fall below the fold at either. Top to bottom, on every tab:

1. **Header:** Map button (returns to the map; it reads "Kingdom" and returns to the Kingdom Report when the city was opened there), city name and tier, treasury and daily income.
2. **Construction status:** in progress = building illustration and name, progress bar, days left and completion day. Idle = "No construction in progress", how many buildings can be started now, and a Choose button when that number is not zero. Occupied cities say when work resumes. It is never inside a scroll area.
3. **Tabs:** City | Build | Recruit, at least 44 pt high, selected state shown by shape as well as colour. Build carries the number of buildings that can be started; Recruit carries the number of troops in reserve.
4. Tab content. The Tavern stays a page reached from its building, under the City tab: City returns to the illustrated city, Map to the map.

**City.** An illustrated portrait city that grows with the player. Ten plots, positions as data. Built = full colour; available = cleared plot with a golden plus; under construction = scaffolding, hourglass and days left; locked = subdued with a padlock. Military buildings show the troops in reserve. A tap acts on release: built military building → Recruit at that troop; built Tavern → Tavern; everything else → that building's details on Build. The garrison and the visiting army are shown in lanes under the scene (#888).

**Build.** A grid of equal cards: illustration, name, one status line, and cost and days where they apply. Built, Available, Under construction, Locked and short of gold ("220 gold short") each differ in frame, icon and words, never colour alone. "Busy" is not shown on a card: the single construction slot is reported once, in the construction status, and the other buildings keep their own state. A tap opens a bottom sheet (purpose, benefit, prerequisites with their own state, cost, days, troop production and reserve capacity). Only its Build button spends gold; when building is impossible the sheet says why and, if another project holds the slot, on which day work can begin.

**Recruit.** One row per troop type: portrait, name, reserve, price, production and next delivery, and minus / plus / Max. Rows without a building or without reserve say so. A fixed summary above the bottom edge shows troops selected, cost, treasury left and destination (Garrison, or the visiting army when there is one) with its room. **Recruit Selected** buys the chosen quantities. **Recruit All** first fills the rows with what the engine would buy and names what gold or room excludes; nothing is spent until the player confirms. Both go through `preview_recruit_split` / `recruit_split`, so a stale quote is refused rather than bought.

**Cities carousel.** The alert slot (§4.1) keeps its priority: under attack › complete › construction available › in progress with days left. Numbers never sit on the city picture: a strip along the bottom of the tile holds the days left (hourglass, "3d") and the troops in reserve (soldier, "28") side by side. Attack, complete and construction-available badges stay top-right; the visitor badge stays on the left, above the strip.

**Artwork.** Individual building illustrations and a tall city backdrop do not exist yet. Manifest entries `building_*` and `city_backdrop_*` define them for A1; until then the files are marked `temporary` and are cut from the approved city plate and map sprites, so final art replaces them without code changes.

## 8. Reports, battle presentation and victory

Daily reports become **scrolls**; scouting and battle become **opposing heraldic cards**; victory becomes an **illuminated chronicle** (restrained). Data, battle event stream, replay equivalence and journal functionality from v0.12 are untouched; only skins change.

## 9. Motion

Optional, restrained, off under `prefers-reduced-motion` (reusing v0.12 `reduced_motion.gd`): banner sway, torch flicker, raven idle, scroll unfurl. No gameplay timing depends on it. Budget: no per-frame shaders; verified at 30 fps on emulation (labelled as emulation).

Delivered for v0.14 (#564, #235; decision D4: one owner, one slice): the Kingdom Report and the ending fade in, the battle verdict settles into place, the treasury glows when it changes, next to the existing battle strike and the computer's move cues. Each lasts under a second, plays once, keeps its place and answers taps from the first frame; `motion.gd` holds them. The setting (System, On, Off) applies at once, to the battle strike as well. Endless map motion (banner sway, torches, the raven) is left out: it adds no feedback, and each frame of it would draw the map again.

## 10. Asset production strategy

| Asset class | Approx. count | Source |
| --- | --- | --- |
| Nine-slice panels, scroll, ribbon, buttons | ~8 skins | **Programmatic** (generated textures and StyleBox; an optional 128 px painted corner) |
| Knotwork borders, dividers | 3–4 tiles | **Programmatic** (parametric interlace generator) |
| Movement frame, pointer, route dots, crossed swords, badges, status glyphs | ~25 | **Programmatic** (`_draw`/SVG) |
| HUD and stat icons | ~20 | **Programmatic** (SVG, existing pattern) |
| Grid, fog, vignette, shadows | n/a | **Programmatic** |
| Raven silhouettes, dividers | 3 | **Programmatic** vector |
| Painted terrain tiles (8 types × 2–3 variants) plus road/bridge/shore pieces | 24–30 | **Image generation** (seams edge-blended in code; roads and shores stay procedural) |
| Settlements (4 types × 4 directions × 2 factions) | 32 | **Image generation** (north first, then re-rendered, not mirrored; gate verified by an automated cell check; gate sprite composited in code if placement is unreliable) |
| Troop portraits (6 troop types × Human and Orc) | 12–18 | **Image generation** (extends existing atlas) |
| Map miniatures (hero, armies, enemy, chest) | ~10 | **Image generation** (existing markers may stay) |
| Hero portraits (3 classes × 2 cultures plus extras) | 6–12 | **Image generation**; final identity **owner decision** |
| City illustration (one per culture) | 2 | **Image generation** (background only) |
| Equipment icons | ~30 | **Image generation** (atlas) |
| Heraldic card crests, illuminated chronicle border and initials | 4–6 | **Image generation** (frames programmatic) |
| Hero identity faces, raven emblem and faction crests, final style approval | n/a | **Owner-supplied or owner decision** |
| Font licence sign-off, AI-art licence posture | n/a | **Owner decision** |

Pipeline: a one-page style bible and a locked six-image anchor board (terrain, settlement, portrait, icon, panel, creature) used as the reference for every later generation; fixed prompt templates with variable slots; whole-atlas generation (no seeds are available); power-of-two atlases with 2 px bleed; `provenance.csv` with a CI check that every shipped file has a row (purpose, tool, prompt, references, source, transforms, licence); source PNGs excluded from export; AI outputs treated as non-copyrightable and recorded as such. **Size budget (web delta): terrain 1.5 MB, settlements 3, portraits and troops 2, icons and markers 1, UI panels 0.5, fonts 0.2, city illustrations 2: total under 10 MB**, WebP q80, enforced by a CI size gate. Mobile VRAM compression is off in the current export, so atlases stay ≤ 2048 px.

**Playable reference scene first (Milestone A).** A0: placeholder rectangles with real grid, viewport maths, ribbon, six slots, frame driven by the 13 values, carousels and one 3×3 settlement, with all assertions running. A1: theme resources. A2: terrain plus one painted settlement (human castle, four directions), reviewed by the owner as the style gate. A3: mass production only after that approval.

## 11. Milestones and delivery

| Milestone | Scope |
| --- | --- |
| **A** | Shared theme, grid, terrain, settlements, adventure navigation (ribbon, six slots, frame, carousels, badges) |
| **B** | Hero sheet, city scene, transfers |
| **C** | Reports, battle presentation, journal/victory, motion, acceptance |

One integration PR per milestone with focused tests during implementation, an independent visual review, full regression at integration, merge, deployment and live-SHA verification (`version.json` equals the merged commit). Tests: headless GDScript for state, geometry and hit-testing (frame values, 3×3 in all four orientations, map corners and edges, every scenario and seed, all nine cells selecting the gate, saved-footprint equality for v10–v12 fixtures); Playwright WebKit iPhone emulation at 375×667 and 430×932 with strict taps, layout assertions (map ≥ 70%, 44×44 targets, six slots without overlap, no layout shift on selection change) and screenshots inspected by a separate reviewer after state assertions. Existing CI gates are preserved. Physical iPhone acceptance is the owner's and is tracked separately (#463); emulation is never described as physical.

## 12. Risks and open decisions

Risks: merge conflicts with v0.12 in `main.gd`, `terrain_board.gd`, `ui_style.gd`; AI style drift (mitigation: anchor board, whole-atlas generation, A2 review gate); AI-art licence posture; web export size and load time; ribbon arithmetic (shown above, passes); rewriting ring tests could mask a regression (mitigation: explicit ticket and a golden table); generated art can contradict the grid (mitigation: gate-cell automated check).

Open decisions for the owner:

- **D1** Seventh troop: wyverns (no leadership, not a player army). Proposal: not shown in the six slots; a "+" chip appears only if one ever exists.
- **D2** Do the two outward diagonal gate steps stay legal? Default: **yes, preserve** the engine.
- **D3** May v0.13 re-road existing saved maps? Default: **no** (new maps only, no migration).
- **D4** Does #235 (animation) fold into v0.13 motion, or stay separate? Default: link, keep one owner.
- **D5** Font choice for gothic display lettering and licence sign-off.
- **D6** Above 24 MP the frame stays full purple and only the number grows (default).
- **D7** 375×667 carousel default: collapsed (default) or full four-tile.
- **D8** AI-art licence posture and the reference-image provenance rule for the anchor board.
- **D10** Move the movement pad to the lower right while the carousels occupy the lower left (proposal: yes).
- **D9** Faction crests and raven emblem: owner-supplied or generated.

## 13. Compatibility, migration and rollback

No save change is planned: the frame, theme, fonts, ribbon, carousels and art are presentation only. A save bump (13) is needed only if a ticket changes footprints, saved roads, gate orientation, persisted UI state or hero data; if one does, it ships with a migration test, byte-identical-footprint checks on v10–v12 fixtures, and a rollback (keep writing v12 behind a flag). v0.12 adds saved data (`campaign_stats`, receipts) on `v012-a`; its version impact is checked before v0.13 starts. New-game road changes may alter seeded fixtures; affected goldens are listed in the road issue. Presentation rollback: the old ring behind a constant and `UiStyle` as a shim.

## 14. Implementation sequence

1. Merge and deploy v0.12 (separate work, not part of this proposal).
2. Owner approves this TAD and decides D1–D9.
3. **A**: A0 reference scene → theme/nine-slice/atlas → frame renderer and test rewrite → ribbon and six slots → carousels and gestures → terrain and one settlement (owner style gate) → remaining settlements, badges, roads → integration PR.
4. **B**: hero sheet → city scene → transfers and identity → integration PR.
5. **C**: scroll report → heraldic cards → chronicle → motion → full regression and deployment evidence → integration PR.
6. Physical iPhone acceptance by the owner (#463 and the v0.13 checklist).

## 15. Issues

Epic: [#541](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/541).

## Milestone A: theme, grid, terrain, settlements, adventure navigation
- [ ] #542 A1 Theme tokens, fonts and Godot Theme resource
- [ ] #543 A2 Nine-slice panels, knotwork and icon atlas (programmatic first)
- [ ] #544 A3 Playable reference scene (A0 placeholder board)
- [ ] #545 A4 Painted terrain art pass
- [ ] #546 A5 3x3 settlement art, four orientations and footprint tests
- [ ] #547 A6 Gate-road generator and annotated grid diagram
- [ ] #548 A7 Fixed selection ribbon
- [ ] #549 A8 Six-slot army display with count badges
- [ ] #550 A9 Exact movement frame and replacement of the ring tests
- [ ] #551 A10 Stack inspection on the ribbon (reuses v0.12 unit stats)
- [ ] #552 A11 Vertical Heroes and Cities carousels
- [ ] #553 A12 Selection gestures and no first-tap loss
- [ ] #554 A13 City badges, priorities and clearing rules
- [ ] #555 A14 Small-phone compact state and movement pad placement
- [ ] #567 X1 Docs, provenance and asset pipeline foundation

## Milestone B: hero, city, transfer
- [ ] #556 B1 Hero sheet
- [x] #557 B2 Grouped hero navigation and overflow
- [ ] #558 B3 City scene with building hotspots
- [ ] #559 B4 Capacity-aware troop transfers
- [ ] #560 B5 Persistent hero portraits and portrait pipeline
- [ ] #595 B6 Construction status, Build tab and building sheet (§7.1)
- [ ] #596 B7 Recruit tab (§7.1)
- [ ] #597 B8 Construction and recruitment indicators on the Cities carousel (§7.1)
- [ ] #598 A1 art for the city screen (§7.1; replaces the temporary files)

## Milestone C: reports, battle presentation, journal, acceptance
- [ ] #561 C1 Scroll-style Kingdom Report
- [ ] #562 C2 Heraldic scouting and battle cards
- [ ] #563 C3 Victory chronicle and journal skin
- [ ] #564 C4 Optional restrained motion and reduced motion
- [ ] #565 C5 Full regression, acceptance report and deployment evidence
- [ ] #566 C6 Physical iPhone checklist for v0.13 (owner)

External links: #235 (animation, linked from C4), #462/#463 (unchanged; physical acceptance stays the owner's), #521 (v0.12 epic, prerequisite), #533 (superseded by A1/A2), #149 (deferred).
