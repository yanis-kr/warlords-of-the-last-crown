# Warlords of the Last Crown

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Current amendments: [TAD v0.15 — Platforms and Worlds](tad-v15-platforms-and-worlds.md) takes precedence for platforms, map sizes, battle presentation, the hero screen, moving troops and artifacts, city navigation, the menu and other blocking windows, place buttons at the movement dial, and browser tests; [TAD v0.14 — Rival Human Kingdoms](tad-v14-rival-human-kingdoms.md) for kingdom and roster rules.

> **Superseded by [v0.14](tad-v14-rival-human-kingdoms.md#compatibility-and-delivery) and #869.** All Orc references below, including setup, settlements, alternative troop names, encounters, art and test requirements, are historical. Rival human kingdoms use different banner colors. Campaigns containing retired factions, heroes, settlements or troop origins cannot be loaded.

## TAD v0.9 — Proposed consolidated Game Design Document

- **Status:** Proposed new design baseline; awaiting owner approval. Until approval, v0.8 remains the approved baseline.
- **Short name:** WTLC
- **Tagline:** Many kingdoms. One throne.
- **Genre:** Turn-based fantasy strategy
- **Target platforms:** iPhone, iPad, desktop
- **Initial implementation:** Two-player local hot-seat multiplayer
- **Supersedes on approval:** TAD v0.8 presentation provisions and earlier unfinished v0.6/v0.7 player-experience provisions. v0.8 gameplay rules and engine contracts remain authoritative unless explicitly changed here.
- **Baseline inspected:** `e8e08f96d1194c3d7d4fdae17eb7cda2fed73a45`.

All numerical balancing parameters must be configurable. Established gameplay decisions should be preserved unless playtesting identifies significant problems.

## Revision history

| Version | Changes |
| --- | --- |
| v0.2 | Predecessor identified in the supplied v0.3 document. |
| v0.3 | Consolidated game design and working balance baseline. |
| v0.4 | Adopted the WTLC identity, linked the authoritative lore, and named the artifact category and both victory paths. Added the Awakening of the Crown as the narrative conclusion of artifact victory. Gameplay rules, balance values and implementation decisions carry forward from v0.3. |
| v0.4 clarifications | Recorded owner decisions for simultaneous elimination, Grand Guardian casualty recovery, and the opening Small hamlet defender baseline. |
| v0.5 | Defined Standard and Large faction setup and AI difficulty. Changed Victory of the Crown to require one living hero to assemble the scenario's Crown Relics and confirm forging at the Ancient Forge. |
| v0.5 clarification | Recorded the owner-approved provisional bonuses for the four additional Crown Relics used across Standard and Large. |
| v0.5 AI playtest baseline | Set initial Easy and Hard behavior and Hard resource advantages for larger campaigns. |
| v0.6 | Consolidated mobile UX and 1995 graphical target; multi-tile settlements; neutral aggression and protected rewards; attack confirmation and scouting-based predictions; reachable terrain shading; action navigation; guided tutorial; engine/presentation agent ownership and validation. |
| v0.7 | Mobile-first safe-area layouts, persistent selection, remote encounter inspection, improved combat and settlement presentation, immediate hero recruitment and migration, and deterministic player-driven regression. Unchanged v0.6 rules carry forward. |
| v0.8 | Owner-approved unified hero, army and settlement management, explicit meetings and multi-hero splits, authoritative military strength, safe leadership artifact operations, navigation and opportunity handling. |
| v0.9 proposal | Map-first mobile adventure interface, persistent hero focus, contextual management, direct carousel navigation, safe movement and turn flows, retained reports, responsive layouts and complete multi-day browser acceptance. No gameplay expansion. |
| v0.19 clarification | Owner decision (#888): each hero leads their own troops within their own leadership; troops of one type share the movement of the most tired in a garrison; hero and garrison lanes at the bottom of the city. See sections 6.5, 9.8, 9.9 and 15.2. |
| v0.22 clarification | Owner decisions (#892): ranks pay earlier and late ranks more, levels need 30% less experience, more treasure chests, Ancient Tomes, and places that improve heroes help the whole army without asking. See sections 10, 24.1, 24.2 and 24.7. |
| v0.14 clarification | Owner decision (#599): armies of one faction may share a tile. Merge is offered there, and Split is offered to an army with two or more heroes. See section 41.2. |

**Approval state:** This document is a proposal under review. Do not use it as authorization for production implementation until the owner approves and merges the documentation PR. The detailed v0.9 interaction rules, architecture review, backlog reconciliation and post-approval migration checklist are in [TAD v0.9: Adventure Interface and Player Experience](tad-v09-adventure-interface.md).

---

# 1. Game vision

Warlords of the Last Crown is a turn-based fantasy strategy game inspired by:

- Warlords and Warlords II.
- King's Bounty.
- Heroes of Might and Magic.

Players control competing kingdoms, explore the world, develop settlements, recruit heroes and armies, discover artifacts and compete for military or artifact victory.

The game should provide strategic depth without unnecessary micromanagement and remain realistic for an individual developer to implement.

See [LORE.md](../LORE.md) for the official legend and mythology, and [PRESENTATION.md](../PRESENTATION.md) for the planned screens and player-facing copy.

## 1.1 Design principles

- All combat is automatic.
- Heroes develop; ordinary troops do not.
- Gold is the only economic resource.
- Heroes are primarily commanders and explorers rather than overwhelmingly powerful individual combatants.
- Exploration remains relevant throughout the campaign.
- Multiple strategies should be viable.
- Players should regularly experience meaningful rewards.
- Rules should be transparent and predictable.
- Human and computer factions use the same gameplay rules and actions. Larger campaigns configure computer behavior and advantages by difficulty.
- Prefer reusable, configurable mechanics.
- Avoid unnecessary gameplay exceptions.
- Avoid complicated city management.
- Minimize repetitive player actions.
- Make movement limits, encounter risks and the consequences of actions understandable before commitment.
- Use the visual quality and readability of the original Heroes of Might and Magic (1995) as the near-term art benchmark, not its proprietary assets or exact interface. Keep the existing automatic combat design.
- Every significant investment should involve an opportunity cost.

A standard campaign should take approximately 2–3 hours.

## 1.2 Economic design philosophy

- Settlements finance ordinary armies.
- Basic faction income provides additional funding for heroes and other expenditures.
- Exploration and conquest accelerate development.
- Leadership determines how much military power can be deployed.
- Production determines how quickly military losses can be replaced.
- A fully developed settlement's recurring income should approximately equal the recruitment cost of all its regular troop production.

These are economic balancing principles, not restrictions on how players spend their gold.

---

# 2. Victory conditions

There are two simultaneous and independent victory conditions.

## 2.1 Victory of Steel (military victory)

Eliminate all competing factions.

A faction is eliminated when it has:

- No controlled settlements.
- No living heroes.

A faction without settlements but with surviving heroes can continue exploring, recruiting at neutral locations, conquering settlements and collecting artifacts.

A faction without heroes but with controlled settlements can construct Taverns and recruit replacement heroes.

Legacy pending recruitment at a captured settlement is canceled under its original rules (§9.6).

Fallen heroes do not prevent faction elimination.

## 2.2 Victory of the Crown (ultimate artifact victory)

**Extra Small exception (#615).** A kingdom can forge the Crown when its living heroes collectively hold the Helm of Sovereignty, Sword of Dominion and Ring of Abundance in equipment or backpacks, wherever they stand. Guard Shield is ordinary. No walk to a forge and no elimination is required. A player is asked once the relics are together, and only a yes begins the forging; after Not Now the campaign goes on and Forge Crown stays available while the relics are held (#693). **Forging takes a day (#789).** It begins on the kingdom's own turn and wins the Crown when that kingdom's next turn begins, so every other kingdom has one full turn to answer. A computer kingdom begins as soon as it is its turn and it holds all relics. Losing a relic stops the forging; it must be begun again. While it goes on, every other kingdom sees the heroes who hold the relics, its day report opens with the warning, and a computer rival treats those heroes as an urgent target under its usual attack rules. A forging in progress is saved. Larger maps with the Ancient Forge are not affected. Crown takes precedence over Steel: a kingdom that holds every relic when its last rival falls wins the Crown, also after an earlier Not Now. A restored campaign follows the same rules.

In XS, battle spoils go to the first surviving hero's backpack without changing equipment. Automatic pickup stops at 12 backpack items. The remaining ground bag persists until collected. If another defender holds the square, overflow stays on the winning attacker’s tile. Explicit Collect Loot uses unlimited backpack storage. Computer players may also collect explicitly.

**Other scenarios.** One living hero must carry every Crown Relic required by the scenario. Relics in that hero's equipment and backpack count. Ultimate artifacts cannot be destroyed or sold.

The carrying hero must stand on the **Ancient Forge**, the exact tile where the buried Crown Relic was excavated. On that tile, selecting any required Crown Relic carried by that hero offers **Forge the Lost Crown**. Confirming the action awards Victory of the Crown and ends the campaign immediately. Finding, recovering, trading or assembling the relics leaves the campaign in progress until that confirmation.

The interface continuously displays victory progress.

Example:

- Crown Relics: 2 / 3.
- Enemy kingdoms remaining: 1.

The **Awakening of the Crown** is the narrative conclusion shown after artifact victory is awarded. See [The Last Crown](../LORE.md#the-last-crown) for the mythology and [Artifact victory](../PRESENTATION.md#artifact-victory) for the screen. Victory ends the campaign immediately under the rules above.

## 2.3 Mutual elimination

If a single action eliminates every remaining competing faction, the campaign ends in a draw. A faction is eliminated only after losing both its controlled settlements and its living heroes.

---

# 3. Civilizations and political factions

Initial civilizations:

- Human Kingdom.
- Orc Clans.

Civilization and political faction are separate concepts.

Multiple political factions in Standard and Large campaigns may choose the same civilization. Each faction has its own color, controller, territory and victory progress.

Equivalent Human and Orc troops have identical gameplay statistics.

Civilization differences are visual and thematic.

Captured settlements retain their original civilization.

Heroes can command mixed armies without penalties.

Do not introduce:

- Racial morale.
- Racial combat bonuses.
- Civilization-specific economies.
- Separate research trees.
- Restrictions on mixed armies.

---

# 4. Map configurations

| Parameter | Extra Small | Small | Standard | Large |
|---|---:|---:|---:|---:|
| Dimensions | 24 × 24 | 40 × 40 | 64 × 64 | 96 × 96 |
| Factions | 2 | 2 | 4 | 6 |
| Starting capitals | 2 | 2 | 4 | 6 |
| Neutral settlements | 0 | 4 | 12 | 24 |
| Total settlements | 2 | 6 | 16 | 30 |
| Ultimate artifacts | 3 | 3 | 5 | 7 |
| Lesser artifacts | 6 | 12 | 20 | 28 |
| Buried ultimate artifacts | 1 | 1 | 1 | 1 |
| Obelisks | 4 | 4 | 4 | 4 |
| Maximum heroes per faction | 3 | 4 | 6 | 8 |
| Maximum heroes per army | 3 | 3 | 3 | 3 |
| Target duration | 15–30 min | 45–90 min | 2–3 hours | 3–4 hours |

All quantities are configurable.

## 4.1 Extra Small POC

The original hot-seat acceptance fixture uses these settings:

- Handcrafted 24 × 24 map.
- Two human-controlled factions.
- One Human capital.
- One Orc capital.
- No neutral settlements.
- No AI opponents.
- Three ultimate artifacts.
- Six lesser artifacts.
- Four treasure map discovery locations.
- Ten treasure chests.
- Six Ancient Tomes (section 24.7).
- Four permanent hero improvement locations.
- Approximately twelve stationary neutral armies.
- One Eagle Nest.
- One Dragon Lair.

The Extra Small map validates the complete basic game loop. Use the [Extra Small POC plan](extra-small-poc.md)
for the original two-human milestone checks. In the shipped campaign setup, choose Two human players for that fixture or
choose Computer as Human or Computer as Orc for the later single-player option. The [AI delivery issue](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/83)
records the separate AI acceptance.

Start Tutorial opens a separate player-driven practice scenario with a developed starting capital and a level-10
Warlord. Its controls and pacing are tracked in [tutorial playtest #127](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/127).
Section 38 and TAD v0.15 §6 specify the separate Guided Tutorial.

## 4.2 Small map

The Small map introduces four neutral hamlets.

Each faction should have comparable access to two neutral hamlets, preferably one Human and one Orc settlement.

The nearest neutral hamlet should be conquerable during the first day if the player purchases all twelve initially available Spearmen and follows a valid route.

The player should not need to withdraw troops from the capital garrison to achieve this.

Neutral hamlets should have different defending army compositions of comparable combat difficulty.

Starting capitals should not be reachable by opposing starting heroes or armies during the first day, including heroes traveling without ordinary troops.

Map fairness should be evaluated using terrain-adjusted travel costs rather than geographical distance alone.

## 4.3 Campaign pacing

Provisional Extra Small campaign target:

- Typical campaign: 12–20 days.
- Extended campaign: 20–30 days.

Not every Extra Small campaign should reach advanced military tiers.

These timing targets can be assessed through optional hot-seat playtesting; human timing is not an engineering release gate.

## 4.4 Standard and Large campaign setup

Before starting the campaign, the person setting it up chooses their faction slot and configures each slot, including rival factions:

- Select a distinct faction color.
- Select Human, Orc or Random for civilization. Resolve Random when the campaign starts. Multiple factions can use the same civilization independently.
- Select a Human or AI controller.
- For an AI controller, select Easy, Normal or Hard.

Save the resolved factions, colors, controllers and AI difficulty with the campaign. All AI levels use the same scouting and battle rules.

| AI difficulty | Provisional behavior | Starting advantages and income |
| --- | --- | --- |
| Easy | Prioritizes exploration and neutral sites, leaves treasure chests untouched and sends no distant expeditions. Visible gates remain local scouting goals, especially after finding a relic. Attacks undefended rival settlements and takes favorable field fights within three tiles of an owned settlement. | Baseline resources and income |
| Normal | Takes favorable fights, invests in safe towns and sends established armies scouting distant territory from day 9. | Baseline resources and income |
| Hard | Prioritizes visible rivals, takes even as well as favorable fights and launches distant expeditions from day 3. Except on Extra Small, an army with at least a fifth of its leadership free returns to an own city where it would fill as much, from stock the kingdom can pay for and up to half of the garrison groups that keep its pace. | 600 extra starting gold, 12 extra Spearmen in the opening army, and bonus settlement-based income rounded down: 25% on Extra Small, 75% on every other map (#730) |

On maps larger than Extra Small, expedition forces scout unexplored sectors opposite their own start. They require at least 16 leadership worth of troops on Normal or 20 on Hard. A threat at home or an immediate opportunity can divert them. Forces with at least 40 leadership in troops can revisit a previously sighted rival gate, reevaluating defenders on arrival. A displaced faction with 800 gold and spare hero capacity can rebuild a lost hiring point before losing its last hero. Extra Small retains local targeting. There, through day 10, a Hard rival with more than one army keeps one army standing at its capital to lead the defense. That army recruits there, takes up to half of each larger garrison group each day, and attacks a clearly weaker army beside the gate when it can step back the same day (owner, 2026-12-29, #901). Normal and Hard can pay for legal neutral offers while keeping 200 gold, and can spend surplus on reserve defenders at the hero limit. Easy and Normal favor a Market when safe. These are computer decisions and do not change movement, scouting or battle rules.

On maps with neutral hamlets (#806), use the highest configured AI difficulty for all settlements at creation. Easy and human-only games retain the baseline. Normal adds 8 Spearmen and 4 Archers per neutral hamlet and 16 capacity to every settlement. Hard adds 20 Spearmen and 8 Archers and 36 capacity respectively. Apply capacity after the ordinary building calculation in §15.1, including after capture. Existing campaigns retain their original defenses and capacities.

Normal prioritizes a reachable free artifact on day one when no opening hamlet is in sight and gives nearby neutral settlements priority over obelisks for three days. Outside Extra Small, Normal and Hard equip fresh armies immediately, route depleted armies toward a recruiting gate after urgent orders and may wait at a recruiting gate below 16 troop leadership when no rival is within three tiles. A lone hero can also hold the recruiting gate under threat. Hard can spend the first day mobilizing Archers, prioritizes Stables then City Walls at an unattended capital (#809) and protects 24 leadership there after day one. It defers discretionary hires at that gate until 16 more leadership is available or a threat appears. On Extra Small a computer player gives up that opening only for a goal its hero sees; what only the walls of its city see (section 7) can wait a day (#922).

**Hard campaign plan (owner, 2026-12-29, #908).** On every map but Extra Small a Hard rival gathers strength before it marches. Threats and clear chances come first; then:

1. Armies collect the unguarded artifacts, tomes, chests, gold, obelisks and improvements they know within 18 squares of an own city (24 for helpers), cheapest first, beat guards where the estimate is Favorable, and explore the land around their cities.
2. The hero with the highest leadership limit is the champion. Tomes are left to it, it takes experience from chests up to level 8 while at least half its limit is filled, and other heroes join its army while it has room for their troops.
3. Neutral villages near home are taken as soon as the estimate allows. Every city builds and recruits as before, and armies return for recruits.
4. The champion marches with troops worth 60 leadership plus 2 for every day, or 90% of its limit. It goes to the nearest rival city it has seen, or explores toward the far corners to find one, and while it knows a rival city it goes back for recruits that add at least a third to it (a quarter once it is out of sight of the gate, so that it doesn't turn around on the road). Before a city that is too strong it waits for them. The others keep gathering or wait in a city.

The plan uses the same scouting, estimates and commands as a player, and keeps no memory outside the campaign state. `tests/hard_rival_benchmark.gd` measures it.

Tune the provisional values toward a Hard campaign that is very difficult for a human player, using automated simulations for engineering acceptance. Optional human playtests can inform later calibration; they do not block engineering acceptance.

## 4.5 Guardian placement and map validation

Retain the existing 24 × 24, 40 × 40, 64 × 64 and 96 × 96 map dimensions and hero limits. The Extra Small map continues to target approximately twelve stationary neutral armies; these are not neutral settlements. Existing scenario object counts are unchanged.

The following guarded-object counts are provisional playtest targets, not mandatory generation quotas.

| Object | Extra Small count | Proposed guarded |
|---|---:|---:|
| Chests | 10 | 5 |
| Obelisks | 4 | 2 |
| Lesser artifacts | 6 | 3 |
| Visible Crown Relics | 2 | 2 |
| Buried Crown Relic | 1 | 0 directly |
| Permanent improvement sites | 4 | 2 |
| Eagle Nest | 1 | 1 |
| Dragon Lair | 1 | 1 |
| Ancient Tomes | 6 | 0 |
| Total | 35 | 16 |

One group may guard several nearby objects. Not all stationary groups must guard an object. Include unguarded rewards and low-risk exploration near starting capitals; stronger guardians may protect more valuable objectives farther away. Use the existing combat engine to calibrate strength, travel cost and opportunity cost for equivalent starting positions.

Validate footprints, entrance connectivity, reachable objectives, guardian placement and safe alternative routes. Essential objectives must not be permanently inaccessible. Preserve the first-day neutral hamlet and anti-capital-rush rules in section 4.2. Avoid spawning a hero inside a hostile aggression zone. Procedural generation must apply the same constraints when introduced.

## 4.6 Classic map

Classic (owner, 2026-12-30, #917) is a fixed, hand-drawn map in the manner of the old warlord games: a tall continent of 80 × 120 squares with six kingdoms, 42 named neutral cities and uneven land. It is an original work. It must not reproduce the layout, place names, art or text of any published game, and its description must not refer to one.

- The coast, terrain, roads, cities and sites are the same in every campaign. The place of the buried relic (one of six), the gold piles and the extra chests and tomes change with the seed. The grass lanes of Open lanes are laid with one fixed seed, before the gold, so they are the same too.
- Three kingdoms lie in the west and three in the east. Every capital has one neutral city 2 MP from its gate. No rival capital can be reached on the first day.
- The land is not mirrored, so kingdoms are not equally placed. Each has the same kinds of sites at comparable distances from its capital.
- It has 7 ultimate and 24 lesser artifacts, 4 obelisks and a limit of 8 heroes for each kingdom. Rival behavior, income and score are those of Large.

---

# 5. Game time

## 5.1 Days and rounds

One complete game round represents one game day.

During each day, every active faction receives one turn.

Day numbering begins at Day 1.

A faction's economic processing occurs at the beginning of its own turn.

## 5.2 Production weeks

One production week equals five game days.

A production week is a duration, not a globally synchronized replenishment event.

Each military building maintains its own five-day production countdown.

Different buildings can replenish on different days, even within the same settlement.

The game does not require a global weekly military production event.

Gold income, hero recruitment, movement restoration and construction continue to operate daily.

---

# 6. Map movement

## 6.1 Tile movement

The map uses square tiles.

Each mobile army occupies one tile when on the adventure map. Armies of one faction may share a tile (section 41.2); armies of different factions never do. Visiting armies inside settlements use the settlement's internal state (section 14.7). Permanent objects can occupy multiple tiles.

Movement is allowed in eight directions.

- Horizontal or vertical movement: 1 movement point.
- Diagonal movement: 1.5 movement points.
- Terrain modifies the movement cost.
- Ground armies cannot move diagonally between two impassable neighboring tiles.
- Permanent object occupancy, entrance rules and encounters are evaluated by the same engine used for route planning and movement execution.

## 6.2 Terrain

| Terrain | Ground cost | Flying cost |
|---|---:|---:|
| Grassland | 1 | 1 |
| Road | 0.5 | 1 |
| Forest | 2 | 1 |
| Hills | 2 | 1 |
| Swamp | 3 | 1 |
| Snow | 2 | 1 |
| Mountains | Impassable | 1 |
| Water | Impassable | 1 |

Bridges allow ground armies to cross rivers.

Diagonal movement multiplies the terrain cost by 1.5.

Movement should use fixed-point integer arithmetic, with four internal movement units per displayed movement point.

## 6.3 Base movement

| Unit | Movement |
|---|---:|
| Spearmen | 8 |
| Archers | 8 |
| Cavalry | 16 |
| Ordinary flying creatures | 20 |
| Heavy shooters | 6 |
| Dragons | 20 |
| Independent hero | 12 |

The slowest ordinary troop determines army movement.

Heroes do not limit ordinary troop movement.

A hero accompanying cavalry travels at cavalry speed.

A hero accompanying flying creatures travels at flying speed.

Hero movement bonuses increase army movement.

When multiple heroes combine, only the strongest applicable movement bonus is used.

## 6.4 Flying armies

An army can fly when:

- It contains at least one flying creature.
- All ordinary troops in the army can fly.

Heroes are carried by flying creatures.

Flying armies:

- Can cross mountains and water.
- Can finish their turns above mountains and water.
- Ignore terrain movement penalties.
- Cannot be attacked by ground armies while occupying inaccessible terrain.
- Cannot bypass guardians protecting treasure or interactive locations.
- Castle and hamlet walls block flying armies. Flying armies use the gate approaches in §14.7.
- Ground guardians cannot attack flying armies over terrain inaccessible to the guardian. A fully flying guardian may engage a flying army over such terrain within its aggression radius. Explicit protected-object restrictions still apply (section 24.4).

If the last flying creature dies above impassable terrain, all remaining heroes perish.

Players cannot voluntarily transfer or disband the last flying creature if doing so strands a hero.

Artifacts and fallen hero markers remain on the tile.

## 6.5 Movement exploit prevention

Movement cannot be restored through:

- Army merging.
- Army separation.
- Troop transfers.
- Equipment changes.
- Changing army composition.
- Recruiting heroes.
- Resurrection.

Track the proportion of movement consumed during the current turn.

Combined armies inherit the lowest remaining movement proportion.

Separated armies preserve previously consumed movement.

Troop transfers through city garrisons must not reset previously consumed movement.

The implementation must preserve sufficient movement state to prevent troop-relay exploits.

A garrison keeps one movement state for each troop type (#888): when fresh and tired troops of one type come together there, all of them have the moves of the tired ones until the next day. The interface asks before a transfer that costs any troops remaining moves, whether tired troops join them or they join tired ones, in a garrison or an army. The same rule applies to computer opponents. In saves from before this rule, the troops of a type that is held in several states take the most tired one. Recruits who join a tired stack become as tired; the Recruit tab says so before payment (#896).

The authoritative v0.8 transfer and separation contracts, including edge cases, are specified in [the management implementation design](tad-v08-management.md).

## 6.6 Mobile armies

Every player-controlled mobile army must contain at least one living hero.

Heroes may travel without ordinary troops.

Ordinary troops cannot independently travel across the world map.

Stationary neutral armies and city garrisons are exempt.

## 6.7 Authoritative movement and encounter routing

Compute paths and reachable tiles using the same movement cost, occupancy, diagonal, terrain and flight rules as command execution. Preserve fixed-point arithmetic and current movement accounting. A route may span multiple turns, but only the affordable portion is executable this turn.

Known hostile aggression zones are dangerous rather than inherently impassable. Prefer a safe route for ordinary travel. If no safe route exists, show the dangerous route and require confirmation before entering a known encounter. Explicit selection of a hostile army, castle or guarded object authorizes only the named encounter after confirmation; other known encounters require separate confirmation. Unexplored dangers are not disclosed by the planner.

Evaluate encounters on each traversed tile, not merely the destination. Stop movement at the first encounter, resolve it before further movement or object interaction, and recalculate the route afterward. Do not silently resume a route into a second known encounter. An undiscovered hostile guardian that detects an entering army triggers mandatory combat under section 24.4.

The engine must distinguish unreachable, insufficient movement, occupied, encounter-required and valid destinations and provide a player-readable reason. A rejected or canceled uncommitted command consumes no movement. Once movement is executed, spent movement is not refunded.

## 6.8 Permanent map objects

Represent each permanent object by a stable identifier, anchor coordinate, footprint offsets, per-cell occupancy and interaction rules. Standard castle footprint and entrance rules are in section 14.7. Other objects may have configurable footprints; no arbitrary new settlement sizes are required initially. Sprite bounds, tile occupancy and interaction targets are independent. Validate non-overlap, map boundaries and accessible interaction points at scenario load.

---

# 7. Movement interface and fog of war

Support:

- Destination-based pathfinding.
- Optional eight-direction movement dial; destination-based touch movement is primary.
- Movement cost indicators.
- Multi-day routes.
- Reachable tile indicators.
- Expected stopping positions on future turns.
- Automatic stopping at encounters and interactive locations.

Initial presentation should support landscape-oriented touchscreens.

Visibility states:

1. Unexplored.

2. Previously explored.

3. Currently visible.

Scouting radius determines visible terrain.

A city with at least one troop in it, in its garrison or with an army of its owner at the gate, also shows its owner every square within 3 squares of any of its walls, diagonals included (owner decision, #922). This holds for capitals and hamlets of every kingdom, computer players included. An empty city shows only its own gate, and a neutral city gives nobody sight. The sight ends when the last troop leaves or the city is lost; ground already seen stays explored.

Effective scouting controls visibility and the precision of enemy information and battle predictions (sections 9.10 and 12.6).

## 7.1 Continuous adventure map and camera

Use a single continuous adventure map rather than separate hero and city terrain screens. Selecting a hero or settlement centers the camera on it; drag pans and pinch zooms around the gesture focal point. Preserve selected objects and logical state during zoom. Support strategic overview, normal adventure view and close inspection through continuous zoom. Provide a minimap or equivalent overview where useful.

Use landscape-first iPhone presentation, adaptive iPad and desktop layouts, safe-area-aware controls and touch targets of approximately 44 points or larger. The map should dominate the available screen. Keep gold, day, active faction and relevant movement visible; put context actions in compact panels. Do not require a direction dial for normal movement.

Tap a destination to preview the route, then confirm with a second tap or explicit Move control. Selecting a hostile object opens the confirmation in section 12.6 instead of issuing a movement or attack command. Tapping any visible part of a castle selects the whole settlement or routes the selected army to its gate. Provide a recenter control. Panning and zooming never issue movement commands.

**City names on the map (1.0.0, #928).** Every city whose gate the kingdom has explored, own, rival or neutral, shows its name centered below its walls, dimmed under fog of war. The name says nothing about the owner. It lies on the ground: sites, heroes, routes and forecasts are drawn over it, and a tap on it acts on the square beneath. The letters grow with the zoom: from 11 to 16 CSS pixels on a phone and from about 13 to 20 on a tablet or computer. All names are hidden when a square is smaller than about 24 CSS pixels on a phone, 30 on larger screens.

## 7.2 Current-turn movement range

While a mobile hero/army is selected, keep safely reachable terrain at normal brightness and slightly desaturate or dim terrain outside its remaining current-turn movement allowance. Use the engine's reachable-tile calculation, not a geometric radius.

| State | Presentation |
|---|---|
| Safely reachable this turn | Normal brightness |
| Reachable only in later turns | Slightly grayed out |
| Impassable or occupied | Distinct blocked indication on inspection |
| Reachable only through combat | Danger indication; do not imply safe access |
| Previously explored / unexplored | Existing fog-of-war presentation takes precedence |

Known hostile zones may have a subtle danger outline when inspecting a monster or planning a route. Never reveal undiscovered terrain or hidden enemies through shading or route previews. Base previews on the acting faction’s known map and encounters; hidden obstacles and enemies must not affect a preview until revealed. Check authoritative state at each actual movement step. Keep terrain and objects readable even when dimmed. Grid lines are hidden or subtle during normal exploration and may be shown when useful for movement.

Recompute on selection, movement, combat, troop transfers, army composition changes, equipment changes, turn refresh, relevant occupancy changes and new scouting information. Remove the overlay on deselection. Destinations outside today's range remain selectable for multi-day planning, with expected stopping positions and remaining movement shown. Use engine output for both rendering and command validation.

## 7.3 Action navigation

Use the shared action queue in section 28.6. Provide Previous Army, Next Army, Next Available Army, Previous City, Next City, Next Actionable City, Done/Skip and End Turn. Ordinary previous/next includes all owned entities; availability means a legal movement action. Required non-movement decisions remain accessible. Manual selection and return to a skipped entity remain available.

---

# 8. Ordinary troops

| Tier | Human | Orc |
|---|---|---|
| 1 | Spearman | Orc Spearman |
| 2 | Archer | Goblin Archer |
| 3 | Cavalry | Wolf Rider |
| 4 | Giant Eagle | Wyvern |
| 5 | Ballista | Cyclops |

Additional neutral creature: Dragon.

## 8.1 Revised troop statistics

The #819 balance revision supersedes the earlier numerical values retained in v0.14. A full army can trade three Spearmen for one Cavalry, two Archers for one Eagle or six Archers for a Ballista. The advanced troops should improve a well-protected force while basic troops retain their cost and supply advantages. New early hamlets use infantry and Archers so the mounted upgrade does not make one opening region harder than the others. Existing campaigns keep their troops and use the revised statistics and leadership costs for future actions.

| Unit | Attack | Defense | HP | Move | Leadership | Gold |
|---|---:|---:|---:|---:|---:|---:|
| Spearman | 1 | 8 | 10 | 8 | 1 | 10 |
| Archer | 4 | 1 | 8 | 8 | 2 | 25 |
| Cavalry | 9 | 5 | 15 | 16 | 3 | 60 |
| Eagle | 12 | 6 | 20 | 20 | 4 | 200 |
| Ballista | 26 | 12 | 60 | 6 | 12 | 375 |
| Dragon | 145 | 30 | 320 | 20 | 70 | 1,000 |

Equivalent Orc units use identical statistics.

All statistics and prices remain configurable.

## 8.2 Troop roles

### Spearmen

- Inexpensive frontline troops.
- Low attack.
- High defense.
- Protect more vulnerable and expensive troops.
- Suitable for absorbing ordinary combat casualties.

Spearmen should remain useful throughout the campaign.

### Archers

- High attack relative to cost.
- Low defense and HP.
- Protected by Spearmen under the casualty priority system.
- Vulnerable once the frontline collapses.

An army consisting exclusively of Archers should have substantial offensive power but limited survivability.

### Cavalry

- High mobility.
- Balanced attack and durability.
- Useful for rapid conquest, reinforcement transportation and exploration.

### Eagles and Wyverns

- Exceptional mobility.
- Ability to cross inaccessible terrain.
- Expensive and relatively scarce.

Flying creatures provide strategic mobility rather than superior attack per gold.

### Ballistas and Cyclopes

- Powerful ranged damage.
- High leadership requirements.
- Slow movement.
- Protected behind lower-tier troops.

### Dragons

In new campaigns (#835), three Dragons guard a Lair, sixteen Giant Eagles guard each Nest or Roost, and 36 Spearmen, 18 Archers and 9 Cavalry (99 leadership) defend each Mercenary Camp or Forest Encampment: one and a half times the guards of #835 (1.0.0, #930). With Spearmen, Archers and Cavalry it takes about 105 to 110 leadership to win there; one Dragon (70) or 25 Giant Eagles (100) win about nine times out of ten. The troops for hire did not change. These guards are separate from recruitment stock. Existing saves keep their defenders and troops. A field Dragon uses 70 leadership, so a lone starting hero must grow or find help. The tutorial provides the leadership needed for its scripted exercises.

**Lair guardians (0.18.0, #883).** Dragons that guard a Lair are weaker than Dragons in an army: attack 100, defense 20 and 250 health, instead of 145, 30 and 320. Army Power and battle forecasts use the same values. This applies to the guardians only, in existing campaigns too; a recruited Dragon has the full values.

- Rare and expensive.
- High individual durability.
- Powerful attack.
- Excellent movement.
- Available only through special neutral recruitment locations.

## 8.3 Infantry and ranged troop relationship

Using the existing combat defense formula:

Effective durability = HP × (1 + Defense / 20).

| Unit | Attack | Effective durability |
|---|---:|---:|
| Spearman | 1 | 14 |
| Archer | 4 | 8.4 |

An Archer delivers four times the attack of a Spearman.

A Spearman absorbs approximately 67% more raw damage than an Archer.

Once the Spearmen are eliminated, the enemy begins damaging the more vulnerable Archers.

This creates meaningful army composition decisions without introducing specialized combat abilities.

## 8.4 Troop restrictions

Ordinary troops:

- Do not gain experience.
- Do not level up.
- Do not have individual special combat abilities.
- Do not require upkeep.
- Recover full HP after surviving combat.

Do not introduce:

- Creature promotions.
- Critical hits.
- Dodge mechanics.
- Tactical combat movement.
- Ammunition management.
- Manual combat orders.
- Rock-paper-scissors bonuses.

---

# 9. Hero system

Heroes are persistent individual characters, explorers and army commanders.

Each hero has:

- Unique identifier.
- Name and portrait.
- Civilization and faction.
- Class and title.
- Level and experience.
- Attributes.
- Class abilities.
- Equipment and backpack.
- Army membership.
- Achievement history.
- Life status.

Life statuses:

- Active.
- Fallen.
- Under recruitment.

Heroes cannot voluntarily be dismissed or change class.

## 9.1 Hero personal combat strength

A level-1 hero should have approximately the individual combat strength of ten Spearmen.

A hero is not intended to replace an entire army.

Revised personal combat statistics:

| Attribute | Previous | Revised |
|---|---:|---:|
| Attack | 20 | 10 |
| Defense | 12 | 10 |
| HP | 50 | 55 |
| Independent movement | 12 | 12 |
| Effective durability | 80 | 82.5 |

Ten Spearmen have a combined attack of 10 and effective durability of 140.

However, Spearmen gradually lose attack power as casualties occur, while a hero retains their full attack until defeated.

Therefore, matching a hero's durability directly to the combined durability of ten Spearmen would make the hero excessively powerful.

The balancing target is comparable actual combat performance, not identical aggregate statistics.

## 9.2 Hero starting attributes

| Attribute | Warlord | Warden | Ranger |
|---|---:|---:|---:|
| Personal attack | 10 | 10 | 10 |
| Personal defense | 10 | 10 | 10 |
| HP | 55 | 55 | 55 |
| Independent movement | 12 | 12 | 12 |
| Leadership | 60 | 60 | 50 |
| Army attack bonus | +10% | 0% | 0% |
| Army defense bonus | 0% | +10% | 0% |
| Movement bonus | 0 | 0 | +1 |
| Scouting radius | 3 | 3 | 4 |

The Ranger has an effective independent movement allowance of 13.

## 9.3 Commander versus personal combat bonuses

Proposed v0.3 balancing rule:

- Army attack bonuses apply only to ordinary troops.
- Army defense bonuses apply only to ordinary troops.
- Commander bonuses do not automatically improve personal hero combat statistics.
- Artifacts, buildings and map sites do not provide personal combat bonuses (v0.12 section 3.9; section 24.2).
- Movement and scouting bonuses continue benefiting the entire army.

This prevents a hero's commander abilities from turning the hero into an excessively powerful independent combatant.

An ordinary army attack bonus should not be applied twice through both the hero's personal attack and the combined army attack.

This rule supersedes the previous provisional rule under which army bonuses also improved personal hero combat statistics.

It requires final confirmation.

## 9.4 Starting heroes

Each faction starts with one free level-1 hero.

For the initial POC, starting heroes should be defined by the scenario configuration.

Opposing factions should initially use equivalent hero classes for balance testing.

Future scenarios may use different classes or seeded random assignment.

The final starting hero selection policy remains configurable.

## 9.5 Hero recruitment

Heroes can be recruited through operational friendly Taverns.

All Taverns belonging to a faction display the same candidates.

Proposed candidate rules:

- Two randomly generated hero candidates.
- The second hero's candidates preferably represent the two classes not represented by the starting hero.
- Subsequent recruitment permits duplicate classes.
- Candidates refresh every three faction turns.
- Recruiting removes the selected candidate from the pool.
- Existing active and fallen heroes cannot appear as new candidates.
- Candidate generation uses seeded randomness.
- Save and reload cannot reroll candidates.

The faction can initiate a maximum of one recruitment per day.

On a valid recruitment command, charge the price and create the hero immediately at the selected settlement, atomically removing the candidate and consuming the daily recruitment allowance. The hero is immediately available for inspection and troop management. Full movement on recruitment is the working baseline, subject to seeded campaign balance simulations; no balance change is made without a recorded decision.

The selected settlement, including the capital, remains selectable immediately after recruitment. Investigate the reported capital-selection failure independently of the recruitment timing change.

Newly recruited heroes start at level 1 without troops or artifacts.

Hero recruitment is independent of military building production cycles.

## 9.6 Hero recruitment prices

| Existing active and pending heroes | Recruitment price |
|---:|---:|
| 0 | 500 |
| 1 | 500 |
| 2 | 1,000 |
| 3 | 1,500 |
| 4 | 2,000 |
| 5 | 2,500 |
| 6 | 3,000 |
| 7 | 3,500 |

Recruitment price:

500 × maximum of 1 or existing active and pending hero count.

The scenario-provided starting hero is free.

Pending recruits count toward faction hero limits.

Fallen heroes do not count toward active hero limits.

Recruitment is not allowed when no legal hero position is available at the destination settlement.

For saves created under v0.6, preserve existing pending recruits and their originally scheduled completion and capture-cancellation rules; do not charge twice or complete them early. Migrate idempotently, retaining daily limits, caps, placement validation, candidate identity and deterministic state. Invalid placement or duplicate requests must not charge, consume a candidate or create duplicates.

## 9.7 Maximum active heroes

| Map size | Starting heroes | Maximum active heroes | Maximum heroes per army |
|---|---:|---:|---:|
| Extra Small | 1 | 3 | 3 |
| Small | 1 | 4 | 3 |
| Standard | 1 | 6 | 3 |
| Large | 1 | 8 | 3 |

The number of controlled settlements does not increase the faction hero limit.

Pending recruitment and resurrection must respect the applicable limits.

## 9.8 Hero leadership

Leadership determines ordinary troop capacity.

Heroes do not consume leadership themselves.

Leadership increases through:

- Level-up improvements.
- Class abilities.
- Artifacts.
- Permanent exploration improvements.

Each hero leads their own troops within their own leadership, also in a combined army (#888). Heroes do not lend each other leadership, so a troop that needs more than any one hero has cannot join, however many heroes travel together.

Existing troops are not automatically destroyed if involuntary changes reduce leadership capacity. An army from an older save, or a hero whose leadership fell, keeps its troops and only cannot receive more.

An overcapacity army cannot recruit or receive additional troops.

Players cannot intentionally create overcapacity armies through recruitment, transfers or separation.

## 9.9 Hero stacking

A combined army can contain a maximum of three heroes.

The army travels and fights as one: its troops are the sum of what its heroes lead, and its movement is that of its slowest and most tired member. Each hero leads their own troops (#888, section 9.8); this replaces the shared pool of earlier versions.

| Attribute | Combination |
|---|---|
| Leadership | Each hero's own; the army's total is only a sum for display |
| Army attack bonus | Highest applicable |
| Army defense bonus | Highest applicable |
| Movement bonus | Highest applicable |
| Scouting | Highest applicable |
| Personal combat | Every living hero |
| Identical class abilities | Do not stack |
| Complementary class abilities | May combine |

Heroes retain their individual equipment, experience, class and attributes.

A hero who leaves takes their own troops along. Before or after, players redistribute ordinary troops while respecting leadership, terrain, occupancy and movement restrictions. Casualties are taken from the heroes in proportion to what each led of that type. The troops of a fallen hero pass to the survivors.

## 9.10 Scouting and enemy information

Use the highest applicable effective scouting of heroes in a combined army, consistent with existing stacking rules. Equipment and progression bonuses continue to affect scouting. Do not change existing starting scouting values or class bonuses.

Scouting determines the amount of information available about a visible opponent. Use four configurable information tiers as a working baseline; the mapping from scouting radius to tier remains provisional.

When the selected attacking army is outside its own scouting radius of a known target, its attack preview uses no more than the Poor tier even if another friendly source currently sees that target. This does not reveal a target that the faction is not allowed to know.

| Information | Poor | Basic | Good | Excellent |
|---|---|---|---|---|
| Enemy composition | Partial or vague | Known types when revealed | Detailed types | Exact visible composition |
| Enemy quantities | Vague | Broad ranges | Narrow ranges | Exact where permitted |
| Victory likelihood | Qualitative | Broad estimate | Probability range | More precise estimate |
| Casualties | Qualitative risk | Broad total range | Estimated by troop type | Detailed ranges |
| Enemy hero bonuses | Hidden | Hidden or limited | Partial | Detailed where permitted |

Scouting must never reveal entities outside the faction's allowed knowledge. Low information still provides an actionable risk assessment and broad casualty indication when supported; explicitly show uncertainty when information is insufficient. Excellent scouting does not remove combat randomness. See section 12.6.

---

# 10. Hero progression

Maximum hero level: 20.

Cumulative XP required for level L:

XP = 35 × L × (L − 1)

The factor was 50 until #892 (owner, 2026-12-29). A hero in an older save who has enough experience by the new table chooses at once.

| Level | Required XP |
|---:|---:|
| 1 | 0 |
| 2 | 70 |
| 3 | 210 |
| 4 | 420 |
| 5 | 700 |
| 10 | 3,150 |
| 15 | 7,350 |
| 20 | 13,300 |

Each level-up presents three distinct randomly generated improvement options.

| Attribute | Improvement |
|---|---|
| Army attack | +5 percentage points |
| Army defense | +5 percentage points |
| Leadership | +20 |
| Movement | +1 |
| Scouting | +1 |

Hero class influences the probability of available improvements.

Generated choices are persisted in saved games.

If a hero gains multiple levels from one action, each level-up is resolved separately.

A level-up that raises the army's movement allowance, by the chosen improvement or a class milestone, takes effect at once: the added points are available the same day, so an army with 0 points left has 1 after +1 movement. Points already spent stay spent. An improvement below the army's strongest movement bonus adds nothing (owner, 2026-12-22).

Base personal attack, defense and HP do not automatically increase with levels.

Heroes rarely reach level 15 in an ordinary campaign, so most of what the ranks give comes at levels 5 and 10. The later ranks are rare and strong (owner, 2026-12-29, #892). A hero in an older save has the bonuses of this table for the level already reached. The bonuses of all earned ranks add up.

## 10.1 Warlord milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Warlord | Starting class |
| 5 | Captain | +15% leadership, +10% army attack |
| 10 | General | +15% army attack, +25% more against settlements |
| 15 | Field Marshal | +40% leadership, +20% army attack, +10% army defense |
| 20 | Supreme Commander | First strike, +30% army attack, +15% army defense, +30% leadership |

First strike: in the first round of every battle the enemy deals no damage, in attack and in defense. When both sides have a Supreme Commander, neither strikes first. Forecasts and the one-word estimate include it; Army Power does not.

## 10.2 Warden milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Warden | Starting class |
| 5 | Guardian | +15% army defense, +10% leadership |
| 10 | Sentinel | +30% army defense in settlements, 20% of the troops lost in a victory return |
| 15 | Protector | +40% leadership, +25% army defense, +10% army attack |
| 20 | Grand Guardian | Another 30% of the lost troops return, +30% army defense, +15% army attack, +30% leadership |

After a victory, if a Warden of level 10 or higher survives in the winning force, count the winning side's ordinary troop losses together in the normal casualty order. At 20% every fifth casualty returns, at 50% every second. If several such Wardens survive, the best one counts, once.

## 10.3 Ranger milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Ranger | Starting class |
| 5 | Pathfinder | No forest movement penalty, +1 movement |
| 10 | Trailblazer | No hills, snow or swamp movement penalties |
| 15 | Explorer | +5 movement, +2 scouting |
| 20 | Master of the Wild | The whole army crosses mountains and water, +3 movement, +25% leadership |

An army with a Master of the Wild may step onto, stop on and fight over mountains and water with any troops, at the cost of grassland. Ground guardians cannot attack it there, as with a flying army. Roads keep their lower cost, and city walls and watchtower approaches keep their rules. The Ranger cannot leave the others there: a split, merge, exchange or disbanding that would leave walking troops over water without the Ranger is refused. If the Ranger falls in a fight there, the other heroes are lost like the heroes of a flying army that loses its flyers.

Rangers cannot bypass excavation timing requirements.

---

# 11. Hero death and resurrection

Heroes fight until their personal HP is exhausted.

Combat retreat is not supported.

When a hero dies:

- Their status becomes Fallen.
- A fallen hero marker is created on the death tile.
- Their active hero slot becomes available.
- Their artifacts are transferred or deposited according to artifact preservation rules.
- Death is recorded in their achievement history.

Fallen heroes provide no leadership, army bonuses or artifact ownership.

## 11.1 Resurrection requirements

A living hero belonging to the same faction must physically reach the fallen hero marker.

Resurrection requires:

- Sufficient gold.
- An available active hero slot.
- An available position in the combined army.
- Absence of hostile forces on the tile.

Remote resurrection through cities or Taverns is not supported.

Proposed resurrection cost:

500 + 50 × fallen hero level.

## 11.2 Resurrection outcome

The resurrected hero retains:

- Original identity.
- Class.
- Level and experience.
- Permanent improvements.
- Class abilities.
- Previously visited improvement locations.
- Achievement history.

The resurrected hero returns with full HP but without troops or lost artifacts.

Resurrection completes immediately and consumes all remaining movement of the resurrecting army.

A resurrected hero cannot independently move until the next faction turn.

Resurrection on mountains or water requires a flying army or a Master of the Wild (section 10.3).

---

# 12. Automatic combat

Combat is resolved in simultaneous rounds.

There is no separate tactical battlefield.

For each round:

1. Calculate total attack from surviving ordinary troops.

2. Apply effective ordinary army attack bonuses.

3. Add personal combat attack from surviving heroes.

4. Apply an independent random multiplier between 0.8 and 1.2 for each army.

5. Apply raw damage according to casualty priority.

6. Reduce damage using effective defense.

7. Remove defeated units.

8. Carry excess raw damage to the next unit.

9. Repeat until one or both armies have no surviving combatants.

Both armies calculate attack before applying damage.

Units defeated during a round still contribute their attack during that round.

## 12.1 Damage formula

Raw damage = Effective total attack × Random multiplier.

Actual damage = Incoming raw damage / (1 + Effective defense / 20).

Effective durability = Remaining HP × (1 + Effective defense / 20).

When a unit is eliminated, subtract the raw damage consumed by that unit before applying remaining damage to the next unit.

## 12.2 Casualty priority

1. Spearmen.

2. Archers.

3. Cavalry.

4. Ordinary flying creatures.

5. Dragons.

6. Ballistas and Cyclopes.

7. Heroes.

When multiple heroes remain, the weakest hero is attacked first.

Determine weakness using effective defense, effective attack and a deterministic identifier.

Equivalent Human and Orc troops within the same tier experience proportionally distributed casualties.

## 12.3 Frontline collapse

Spearmen are intended to absorb the majority of early combat damage.

Once all Spearmen are eliminated, damage reaches the more vulnerable Archers.

Losing the frontline can rapidly reduce the army's remaining attack power.

This behavior emerges naturally from existing casualty priority and unit statistics.

No special frontline combat subsystem is required.

## 12.4 Combat recovery

Partial damage persists between combat rounds.

Surviving units and heroes recover full HP after combat.

Do not introduce hospitals, healing potions or recovery turns.

## 12.5 Combat presentation

Display:

- Opposing armies.
- Troop quantities.
- Casualties.
- Damage inflicted.
- Hero survival.
- Remaining army strength.
- Current exposed troop tier.

Support cinematic, normal, fast and instant combat playback.

Offer the four modes in the attack confirmation and remember the player's preference. They render one immutable authoritative resolved outcome and event stream, without changing gameplay, consuming additional campaign randomness or rerolling combat. Cinematic playback animates the existing automatic resolver; it is not tactical combat.

Results use nearly the full safe screen and show outcome, captured settlement if any, casualties and survivors on both sides, gold, experience, hero survival and progression. An expandable detailed log presents actual recorded rounds, damage, applied attack/defense modifiers, luck, troop losses and relevant hero bonuses. If an older saved report lacks a field, label it unavailable instead of fabricating it. Bound event storage and virtualize long logs as necessary on mobile.

Provide the scouting-dependent pre-combat assessment and confirmation defined in section 12.6.

Random combat outcomes must remain deterministic across save and reload.

## 12.6 Attack confirmation and probabilistic battle prediction

*Superseded in part by v0.14 (#562): on the map the first tap shows a one-word forecast, and the second tap attacks without this dialog when the forecast is a victory or a close battle and contact is possible today. All other attacks use the dialog as described here. See `docs/combat-predictions.md`.*

Selecting another faction's hostile army, a hostile neutral army, a guardian or an enemy settlement while a valid attacking army is selected opens a confirmation dialog. If no attacker is selected, show inspection and allow the player to select an eligible attacker before confirming. Friendly armies and nonhostile neutral recruitment offers use their existing interaction rules.

For an adjacent hostile army, mark its direction control with a battle icon. Pressing that direction opens confirmation for that specific target; it does not immediately move or attack. If several hostile armies are adjacent, each applicable direction identifies its own target. With an army selected, tapping a known distant enemy army opens confirmation for that target; confirming orders a legal approach and engagement subject to the movement, encounter and revalidation rules below.

Visible distant hostile armies and neutral recruitment offers can be inspected without approaching. Show only information permitted by the active faction's knowledge and scouting, including available troop information, offer price and intentions, route and known risks. Outside scouting range use the no-scouting disclosure level. Inspection does not spend movement or gold; a separate confirmation authorizes an approach, and offers are revalidated before recruitment. Do not expose hidden information through route errors, forecasts or logs.

An accepted distant order can span ordinary turns and must survive saving and resuming. It never ends a turn automatically. Pause for renewed consent when the named target, allowed forecast, attacker or route materially changes, and require separate consent for other known encounters.

Show the attacking army and hero, known enemy composition and quantity, estimated victory likelihood, expected ordinary troop casualties, hero survival risk and any known protected reward. At higher scouting tiers show casualty ranges by troop type and more precise estimates. Use clear labels such as Trivial, Easy, Moderate, Hard and Deadly; thresholds are configurable and provisional. Explicitly label all forecasts as estimates.

Provide Cancel and Attack (or Capture for an undefended settlement). Cancel changes no campaign state or movement. If a target is distant, confirmation authorizes approach to that target, not unrelated battles. Revalidate target, route and prediction before contact; request renewed confirmation if material conditions change. An attack that is not currently legal must explain why. Known aggression zones require confirmation before entry. Surprise encounters and defensive battles are mandatory; no retreat after combat begins.

Use the existing automatic combat resolver for isolated simulations, including actual applicable terrain/settlement bonuses, hero abilities, casualty order and recovery. A provisional starting budget is 200 simulations for a detailed prediction; measure mobile latency and tune or cache as necessary. Prediction uses a separate deterministic seed and never advances the campaign random stream or mutates state. Recompute or invalidate forecasts whenever relevant circumstances change before combat.

Prediction output must not leak hidden enemy attributes: at limited scouting, simulate plausible enemy compositions and bonuses consistent with the faction's visible knowledge, or return appropriately broad/qualitative estimates if reliable simulation is unavailable. Do not simply simulate the hidden exact army and disclose the result. The same visible information must not expose different hidden state through the forecast, route overlay or cache. Distinguish victory probability, mutual destruction and defeat; state whether casualty estimates are conditional on victory or include all outcomes. The actual combat result remains governed by section 12.

Cache only against the relevant state and knowledge revision. Repeated preview, cancellation, save/reload and changing presentation speed cannot reroll actual combat. AI uses the same legal attack commands and information restrictions; it does not require a UI modal.

---

# 13. Combat rewards

## 13.1 Gold

Proposed gold reward:

Floor of 20% of the defeated ordinary troops' recruitment value, plus 50 gold per defeated enemy hero.

Only the victorious faction receives gold.

Protected treasure is awarded separately.

A victorious city garrison can generate faction gold without a hero.

Disbanded troops never generate battle rewards.

## 13.2 Experience

| Defeated unit | XP |
|---|---:|
| Spearman | 10 |
| Archer | 20 |
| Cavalry | 30 |
| Eagle | 40 |
| Ballista | 120 |
| Dragon | 700 |
| Enemy hero | 100 + 25 × hero level |

Ordinary troop XP equals ten times leadership cost.

XP is divided equally among surviving participating victorious heroes.

Any remainder is distributed deterministically.

Fallen heroes receive no XP from the battle in which they died.

Victorious garrisons without heroes receive no hero XP.

Repeated resurrection and defeat of the same hero must be tested for potential gold and XP farming.

---

# 14. Settlement development

Settlements have a small collection of fixed building slots.

There is no free-form construction placement.

## 14.1 Settlement classifications

- Hamlet: No administrative building.
- Town: Town Hall constructed.
- City: City Hall constructed.

Classification is derived from the administrative building.

Capital designation is independent of development level.

A starting capital is therefore classified as a hamlet with existing military and recruitment facilities.

## 14.2 Starting capital

In a normal campaign, each starting capital contains exactly two completed buildings. The separate practice tutorial uses its own setup (§4.1).

- Tavern.
- Barracks.

No other buildings are constructed automatically.

Specifically, the capital does not start with:

- Archery Range.
- Stables.
- Market.
- Town Hall.
- City Hall.
- City Walls.
- Aerie.
- Siege Workshop.

Initial military configuration:

| Component | Quantity |
|---|---:|
| Starting mobile Spearmen | 8 |
| Starting mobile Archers | 8 |
| Stationary capital garrison | 10 Spearmen |
| Available recruitment reserve | 12 Spearmen |

The garrison, mobile army and recruitment reserve are independent troop containers.

The starting capital has a garrison capacity of 40 leadership points, so the whole starting army (34) fits in it (owner decision of 2026-12-30, #918).

The eight starting Archers are provided by the scenario despite the absence of an Archery Range.

Additional Archers cannot be recruited in the capital until an Archery Range is constructed.

## 14.3 Neutral hamlets

Neutral hamlets start without any constructed buildings.

They have:

- No administrative buildings.
- No recruitment facilities.
- No recruitable troops.
- No active troop production.

Neutral hamlets may contain stationary defending armies.

Defending armies must vary in composition while remaining comparable in combat difficulty for equivalent strategic positions.

Neutral armies do not require production buildings to explain their initial presence.

The standard neutral garrison capacity is 20 leadership points.

Illustrative defender compositions:

| Garrison | Leadership |
|---|---:|
| 20 Spearmen | 20 |
| 16 Spearmen + 2 Archers | 20 |
| 12 Spearmen + 4 Archers | 20 |
| 18 Spearmen + 1 Archer | 20 |

Equal leadership does not guarantee equal combat difficulty.

Each defender composition must be evaluated using the combat engine before being included in a scenario.

The baseline early conquest army is:

- One level-1 hero.
- Twenty Spearmen.
- Eight Archers.

A player should be able to conquer the nearest standard neutral hamlet using this army without withdrawing the capital garrison.

## 14.4 Buildings

| Building | Cost | Days | Prerequisite | Benefit |
|---|---:|---:|---|---|
| Barracks | 150 | 1 | None | Spearman production |
| Archery Range | 200 | 1 | Barracks | Archer production |
| Stables | 350 | 2 | Archery Range | Cavalry production |
| Aerie | 650 | 4 | Stables | Flying creature production |
| Siege Workshop | 900 | 4 | Stables, Town Hall | Heavy shooter production |
| Tavern | 400 | 2 | None | Hero recruitment, +10 garrison |
| Market | 250 | 2 | None | +50 income/day |
| Town Hall | 450 | 3 | None | +75 income/day, +10 garrison |
| City Hall | 600 | 3 | Town Hall | +75 additional income/day, +20 additional garrison, +75 XP for each visiting hero, once per city |
| City Walls | 450 | 2 | None | +20 garrison; in defense of the city +5 effective defense for everyone, +30% troop attack and +30% troop defense |

The Archery Range requires an existing completed Barracks.

City Hall replaces Town Hall and satisfies Town Hall prerequisites.

**City Hall experience (owner, 2026-12-30, #933; in 1.0.0).** A finished City Hall gives each hero of the city's own kingdom +75 XP on arriving at the gate, once per city for life, also after death and resurrection. Every hero of the army who has not had it there gets the full amount, without a question, and a card names the city, the bonus and the heroes. Heroes standing at the gate when the City Hall is finished get it then. A captured City Hall pays its new owner at once, besides the capture XP, but no hero twice for the same city. A hero hired in the city gets nothing at hiring, only on a later arrival. The same holds for computer rivals. City Halls in older saves pay on the next arrival.

Human and Orc buildings have different visual appearances but identical functionality.

## 14.5 Construction

- One active construction project per settlement.
- Different settlements may construct simultaneously.
- Gold is deducted when construction begins.
- Buildings complete at the beginning of the appropriate future faction turn.
- Completed buildings immediately provide their benefits.
- Newly completed military buildings immediately provide a full troop production batch.

For example, a two-day construction started on Day 3 completes at the beginning of Day 5.

No demolition, maintenance or construction acceleration in the initial implementation.

## 14.6 Settlement specialization

Players are not required to fully develop every settlement.

Possible specializations:

- Economic center.
- Infantry and ranged troop recruitment center.
- Cavalry recruitment center.
- Flying creature recruitment center.
- Fortified defensive settlement.
- Hero recruitment center.
- Fully developed military stronghold.

All settlements contribute to the same faction treasury.

## 14.7 Settlement footprint, entrance and internal occupancy

A castle or hamlet occupies a 3 × 2 or 2 × 3 rectangle. Its single gate occupies the middle cell of a long edge and may face north, south, east or west. The remaining five cells are impassable, including to flying armies.

An army enters or leaves from the three outward-facing adjacent squares. A legal diagonal gate step bypasses generic corner blocking and retains ordinary movement costs. Select the whole castle by tapping its artwork. Movement and attack target its gate under the existing scouting and confirmation rules. Only an army on the gate counts as visiting. Draw its icon over the gate. Garrison and visiting troops remain distinct. Existing meeting, merge, exchange, recruitment, combat and capture rules apply.

The gate is an interaction point, not an ordinary through-route. A hostile gate triggers settlement conquest rules; capture requires a surviving hero. A settlement's civilization, administrative level and constructed buildings affect appearance, not its logical footprint. A visual sprite may extend beyond its occupied cells without changing collision. Map validation prevents overlaps, out-of-bounds footprints and blocked gates.

---

# 15. Garrison management

Garrison capacity is measured using ordinary troop leadership costs.

## 15.1 Capacity calculation

| Component | Capacity |
|---|---:|
| Base settlement | 20 |
| Tavern | +10 |
| Town Hall | +10 |
| City Hall instead of Town Hall | +30 |
| City Walls | +20 |
| Starting capital, whatever its buildings | +10 |

Maximum ordinary garrison capacity: 80, or 90 in a starting capital.

| Development | Capacity |
|---|---:|
| Undeveloped hamlet | 20 |
| Starting capital | 40 |
| Town with Tavern | 40 |
| City with Tavern | 60 |
| City with Tavern and Walls | 80 |

The city garrison and visiting hero army are separate troop containers.

Visiting heroes provide additional leadership capacity for their own armies.

A settlement can accommodate a maximum of three visiting heroes.

All defending heroes and their troops participate alongside the settlement garrison in automatic combat.

## 15.2 Troop transfers

Players can:

- Recruit troops directly into a settlement garrison.
- Recruit troops into a visiting hero army.
- Transfer troops between garrison and hero army.
- Withdraw the entire garrison.
- Transfer troops between distinct friendly armies at a legal meeting.

Transfers are free but must respect leadership, garrison and movement restrictions.

Players are responsible for defending their settlements.

### Lanes (owner decision, #888)

The City and Recruit tabs always show two lanes at the bottom: the chosen visiting hero above, the garrison below. Each lane has seven places, the hero or the castle and six troops, and names power and leadership, used and available, in the same way. Tabs choose the hero; All shows every troop in the city together with the total power, only to look at. Without a hero the garrison's lane remains and says so.

- The frame of each picture shows its own remaining movement, in the colors and segments of the map.
- Tap troops, then a place in the other lane. A free place, the hero or the castle, and troops of the same type take them; troops of another type change places when both leaderships allow it. Chosen troops stay chosen when another hero's tab opens. Dragging does the same.
- Hold troops, then choose the place, to decide how many go. When not all fit, the same question opens at the most that do. A swap that does not fit moves nothing and says why.
- Two taps on troops show their details. Two taps on the hero, or Manage, open the management screen, Armies here.
- A line in the lanes always names what can be done, or what just happened.

Armies here shows two lanes, each with tabs for every hero in reach and the garrison. It offers Split evenly, Split by leadership, All to either side, Fast troops to one side and Swap everything, and shows the result of each before it happens. Heroes join or part there, and artifacts are exchanged below. The same screen serves heroes who meet on the map.

There is no mandatory minimum garrison.

A player may intentionally leave a settlement completely undefended.

## 15.3 Troop disbanding

A hero wishing to travel alone must transfer their ordinary troops to:

- A settlement garrison.
- Another friendly hero.

If there is insufficient capacity, the player may retain or disband excess troops.

Disbanding:

- Permanently removes selected troops.
- Provides no gold refund.
- Does not replenish recruitment reserves.
- Does not generate experience or other rewards.
- Requires player confirmation.

Troops cannot be automatically disbanded without player authorization.

---

# 16. Troop production and recruitment

## 16.1 Recruitment model

Military buildings automatically produce recruitment reserves.

Production itself does not cost gold.

However, troops recruited from these reserves must be purchased with faction gold.

Automatically produced troops do not become active military units for free.

Unpurchased reserves:

- Do not participate in combat.
- Do not occupy garrison capacity.
- Do not consume hero leadership.
- Accumulate only up to their configured maximum reserve.

The scenario-provided starting army, initial garrison and special exploration rewards are exceptions to paid recruitment.

## 16.2 Independent building production cycles

Each military building has an independent production cycle.

Standard production duration: five days.

When construction completes:

1. Immediately make one full production batch available.

2. Initialize the building's production countdown to five days.

3. Replenish the recruitment reserve after five days.

4. Reset the countdown to five days.

5. Repeat while the building remains operational.

Purchasing troops does not reset the countdown.

Production continues regardless of whether the previous batch has been purchased.

Production that would exceed the reserve maximum is discarded.

The production countdown continues normally when the reserve is full.

A full reserve does not postpone the next scheduled production event.

## 16.3 Example production schedule

| Building | Initial availability | Subsequent production days |
|---|---|---|
| Starting Barracks | Day 1 | 6, 11, 16, 21 |
| Archery Range completed Day 2 | Day 2 | 7, 12, 17, 22 |
| Stables completed Day 4 | Day 4 | 9, 14, 19, 24 |
| Aerie completed Day 8 | Day 8 | 13, 18, 23, 28 |

Buildings constructed on different days replenish on different days.

There is no global weekly recruitment reset.

## 16.4 Production quantities and recruitment prices

| Unit | Price | Initial batch | Regular batch | Cycle | Maximum reserve |
|---|---:|---:|---:|---:|---:|
| Spearman | 10 | 16 | 16 | 5 days | 32 |
| Archer | 25 | 8 | 8 | 5 days | 16 |
| Cavalry | 60 | 4 | 4 | 5 days | 8 |
| Eagle | 200 | 2 | 2 | 5 days | 4 |
| Ballista | 375 | 1 | 1 | 5 days | 2 |
| Dragon | 1,000 | 1 | 1 | 10 days | 1 |

Equivalent Orc units use identical values.

The standard military production progression is:

16 → 8 → 4 → 2 → 1.

Dragons are excluded from ordinary settlement production.

All quantities are configurable.

## 16.5 Starting Barracks exception

The starting capital's Barracks begins with twelve available Spearmen rather than the normal initial batch of sixteen.

The first regular replenishment occurs on Day 6.

Subsequent replenishments occur every five days.

No additional regular production occurs on Day 1.

## 16.6 Immediate availability after construction

A newly completed military building provides its entire normal production batch immediately.

Examples:

- Barracks: 16 Spearmen.
- Archery Range: 8 Archers.
- Stables: 4 Cavalry.
- Aerie: 2 Eagles.
- Siege Workshop: 1 Ballista.

The player can purchase the entire available batch immediately, provided sufficient gold and receiving army or garrison capacity exist.

Initial availability means one complete regular production batch, not the two-batch maximum accumulated reserve.

## 16.7 Reserve accumulation

Unpurchased troops accumulate up to two regular production batches.

Example for Spearmen:

| Event | Available if none purchased |
|---|---:|
| Day 1 starting reserve | 12 |
| Day 6 replenishment | 28 |
| Day 11 replenishment | 32 |
| Day 16 replenishment | 32 |

Excess production is discarded.

Players cannot store unlimited unpurchased armies.

Dragon reserves are limited to one creature.

## 16.8 Recruitment interface

For each available troop type, display:

- Troop name and portrait.
- Recruitment price.
- Currently available quantity.
- Maximum reserve.
- Production batch quantity.
- Days until next replenishment.
- Current recruitment destination.
- Available receiving capacity.
- Total selected recruitment cost.

Example:

Barracks

- Available: 12 Spearmen.
- Price: 10 gold each.
- Next replenishment: 3 days.
- Production: +16 Spearmen.
- Maximum reserve: 32.

The player should be able to purchase multiple troops in one transaction.

Provide quantity selection and a Buy Maximum action.

Buy Maximum must respect:

- Available recruitment reserves.
- Available faction gold.
- Hero leadership.
- Garrison capacity.

---

# 17. Starting army and resources

## 17.1 Starting configuration

Use this baseline for a normal campaign. Apply the existing Hard adjustments where that profile is offered (§4.4). The separate practice tutorial uses the starting state described in §4.1.

| Parameter | Value |
|---|---:|
| Starting gold | 400 |
| Starting heroes | 1 |
| Starting mobile Spearmen | 8 |
| Starting mobile Archers | 8 |
| Capital garrison Spearmen | 10 |
| Initial Barracks reserve | 12 Spearmen |
| Starting faction income | 200 gold/day |

Initial gold and scenario-provided troops are available on Day 1.

Recurring income begins on Day 2.

## 17.2 Starting recruitment

Purchasing all twelve initially available Spearmen costs 120 gold.

The player must be able to purchase all twelve Spearmen at once, provided leadership allows.

The player can also withdraw all ten capital garrison Spearmen.

Both actions can occur during the same faction turn.

| Configuration | Spearmen | Archers | Garrison | Gold spent | Leadership |
|---|---:|---:|---:|---:|---:|
| Starting army | 8 | 8 | 10 | 0 | 24 |
| Buy all available Spearmen | 20 | 8 | 10 | 120 | 36 |
| Withdraw entire garrison | 18 | 8 | 0 | 0 | 34 |
| Buy all and withdraw garrison | 30 | 8 | 0 | 120 | 46 |

All four configurations are legal.

## 17.3 Maximum opening army

The maximum army immediately available through starting capital recruitment and transfers is:

- One level-1 hero.
- Thirty Spearmen.
- Eight Archers.

Total ordinary troops: 38.

Total leadership consumed: 46.

| Hero class | Leadership | Used | Remaining |
|---|---:|---:|---:|
| Warlord | 60 | 46 | 14 |
| Warden | 60 | 46 | 14 |
| Ranger | 50 | 46 | 4 |

All three hero classes can command the maximum opening army without requiring leadership increases.

## 17.4 Opening army combat strength

The following calculations exclude class bonuses and artifacts.

| Configuration | Base attack | Base HP |
|---|---:|---:|
| Hero alone | 10 | 55 |
| Hero + starting troops | 50 | 199 |
| Hero + purchased Spearmen | 62 | 319 |
| Hero + withdrawn garrison | 60 | 299 |
| Maximum opening army | 72 | 419 |

Withdrawing all garrison troops is an intentional high-risk strategy.

The capital remains undefended unless the player purchases replacement troops, returns an army to defend it or has another defending hero present.

---

# 18. Settlement defense and conquest

Use the existing automatic combat system.

No separate siege combat engine. Hostile settlement interaction is routed through the designated gate (section 14.7), with confirmation and scouting-based prediction under section 12.6. Flying armies cannot bypass settlement defense.

City Walls add +5 to effective defense of all defending combatants, heroes included. Since 1.0.0 they also add **+30 percentage points of troop attack and +30 of troop defense** for all troops defending the city, garrison and visiting army alike (owner, 2026-12-30, #926).

- The percentages add to the leading hero's bonuses, as all percentages do: a hero with +20% attack behind walls gives +50%. A garrison without a hero has them too.
- A hero's personal attack and defense get no percentage. The flat +5 is not multiplied.
- They count only when the city is attacked, never when an army attacks from it. A watchtower's defense has no percentages.
- The battle, the forecast and the settlement defense strength use the same values (`Battle.CITY_WALLS`). The battle report names both percentages with the City Walls and not with the hero. Existing City Walls in saved campaigns have the bonus; older battle reports show what they recorded.

Walls do not independently attack or have separate HP.

When an attacking army defeats all defending combatants and has at least one surviving hero, settlement ownership changes immediately.

An undefended settlement can be captured without combat.

If both armies are destroyed, settlement ownership does not change.

## 18.1 Capture consequences

| Property | Result |
|---|---|
| Original civilization | Preserved |
| Completed buildings | Preserved |
| Ongoing construction | Canceled |
| Legacy pending hero recruitment | Canceled under its original rules |
| Recruitment reserves | Reset to zero |
| Production countdowns | Preserved and paused during occupation |
| Defeated garrison | Removed |
| Previous faction treasury | Unaffected |
| New faction ownership | Immediate |
| Income and production | Temporarily suspended |

## 18.2 Occupation period

A captured settlement skips one turn of income and troop production.

Example:

- Day 3: Settlement captured.
- Day 4: No income or production.
- Day 5: Normal economic operation resumes.

Occupation is measured relative to the new owner's faction turns.

Ownership changes immediately after conquest.

During occupation:

- Heroes may occupy the settlement.
- Existing troops may be transferred into or out of the garrison.
- The settlement can be defended.
- New recruitment and construction are provisionally disabled until normal operation resumes.

No missed income is awarded retroactively.

Recapturing a settlement restarts its occupation period.

## 18.3 Captured production countdowns

Proposed rule:

Existing military building countdowns are preserved when ownership changes.

The countdown does not advance during the skipped occupation turn.

Example:

- Day 3: A captured Barracks has two days until replenishment.
- Day 4: Occupation; countdown remains at two days.
- Day 5: Normal operation; countdown decreases to one day.
- Day 6: Countdown reaches zero; sixteen Spearmen become available.

Capturing a settlement does not grant a new-building initial production batch.

Capture does not allow players to repeatedly generate fresh recruitment reserves.

This behavior requires dedicated automated edge-case testing.

---

# 19. Economy

Gold is the only economic resource.

Gold belongs to the faction.

There is no troop upkeep, hero upkeep, taxation management or separate construction resources.

## 19.1 Daily income

| Source | Gold/day |
|---|---:|
| Basic faction income | 125 |
| Each operational settlement | 75 |
| Market | +50 |
| Town Hall | +75 |
| City Hall instead of Town Hall | +150 |
| Lesser economic artifact | +25 |
| Ultimate economic artifact | +50 |

The basic faction income of 125 and base settlement income of 75 are established design decisions.

Basic faction income requires at least one operational settlement under the current provisional rule.

A faction without settlements retains accumulated gold and can receive exploration, combat and equipped artifact income.

Income is calculated once at the beginning of the faction turn.

Artifact transfers must not generate duplicate income.

## 19.2 Settlement income

| Development | Gold/day | Gold/5 days |
|---|---:|---:|
| Hamlet | 75 | 375 |
| Hamlet + Market | 125 | 625 |
| Town | 150 | 750 |
| Town + Market | 200 | 1,000 |
| City | 225 | 1,125 |
| City + Market | 275 | 1,375 |

Tavern, Barracks and other military facilities do not increase income.

## 19.3 Fully developed city economic balance

A fully developed settlement's own recurring income should cover the recruitment cost of all its regular military production.

Basic faction income must not be included in this calculation.

The relationship is:

Five-day city income = Cost of one full production batch from every standard military building.

## 19.4 Full military production cost

| Unit | Quantity | Price | Total cost |
|---|---:|---:|---:|
| Spearmen | 16 | 10 | 160 |
| Archers | 8 | 25 | 200 |
| Cavalry | 4 | 60 | 240 |
| Eagles | 2 | 200 | 400 |
| Ballistas | 1 | 375 | 375 |
| **Total** | **31** | | **1,375** |

## 19.5 Fully developed city revenue

| Income source | Daily | Five days |
|---|---:|---:|
| Base settlement | 75 | 375 |
| Market | 50 | 250 |
| City Hall | 150 | 750 |
| **Total city income** | **275** | **1,375** |
| Full military recruitment expenditure | | **1,375** |
| **Remaining city income** | | **0** |

The basic faction income remains separately available:

125 × 5 = 625 gold.

Dragons are excluded from this calculation because ordinary settlements cannot produce them.

This is a steady-state balancing relationship.

Actual daily cash flow may vary because different buildings replenish on different days, reserves can accumulate and construction creates initial production batches.

## 19.6 Scaling across multiple developed cities

| Fully developed cities | City income/5 days | Faction income/5 days | Total income | Full troop costs | Remaining |
|---|---:|---:|---:|---:|---:|
| 1 | 1,375 | 625 | 2,000 | 1,375 | 625 |
| 2 | 2,750 | 625 | 3,375 | 2,750 | 625 |
| 3 | 4,125 | 625 | 4,750 | 4,125 | 625 |
| 5 | 6,875 | 625 | 7,500 | 6,875 | 625 |
| 10 | 13,750 | 625 | 14,375 | 13,750 | 625 |

When purchasing every regular production batch, fully developed settlements finance their own ordinary military production.

Owning additional cities increases available military production but does not automatically increase surplus gold under this particular purchasing strategy.

A player who chooses not to purchase all troops retains the unused gold.

This does not eliminate military snowballing: a faction with more cities can still produce substantially more troops.

## 19.7 Settlement specialization economics

Basic faction income is excluded from this table.

| Settlement specialization | Income/5 days | Troop costs/5 days | Surplus |
|---|---:|---:|---:|
| Undeveloped hamlet | 375 | 0 | 375 |
| Hamlet with Barracks | 375 | 160 | 215 |
| Hamlet with Barracks and Range | 375 | 360 | 15 |
| Hamlet with Tiers 1–3 | 375 | 600 | −225 |
| Economic city without military buildings | 1,375 | 0 | 1,375 |
| Developed city with Tiers 1–3 | 1,375 | 600 | 775 |
| Fully developed military city | 1,375 | 1,375 | 0 |

Economic centers can finance military recruitment elsewhere.

Players may choose not to recruit troops from every available building.

## 19.8 Territorial expansion

| Operational undeveloped settlements | Faction income/day |
|---|---:|
| 1 | 200 |
| 2 | 275 |
| 3 | 350 |
| 4 | 425 |
| 5 | 500 |
| 6 | 575 |

Capturing the first additional hamlet increases recurring income by 37.5%.

This provides a meaningful economic reward without immediately doubling the conquering faction's income.

## 19.9 Economic investment payback

| Building | Cost | Additional income/day | Income payments to recover cost |
|---|---:|---:|---:|
| Market | 250 | 50 | 5 |
| Town Hall | 450 | 75 | 6 |
| City Hall upgrade | 600 | 75 | 8 |

Completion pays on the same turn. For a continuously held operational settlement at baseline income, break-even comes 6, 8 and 10 days after ordering respectively. The upgrade replaces Town Hall. Building both halls consecutively costs 1,050 and breaks even 11 days after ordering Town Hall (three payments of 75 followed by six of 150). Occupation interrupts payments. A single construction slot means an early Market delays military construction by two days.

Town Hall and City Hall additionally provide garrison capacity.

Economic development should compete with immediate military recruitment, exploration and hero acquisition.

## 19.10 Gold expenditures

Primary expenditures:

- Troop recruitment.
- Hero recruitment.
- Hero resurrection.
- Settlement construction.
- Rare creature recruitment.

Do not introduce additional gold sinks until playtesting demonstrates a need.

---

# 20. Military production versus leadership

One complete production cycle of a fully developed city provides:

| Troop | Quantity | Leadership required |
|---|---:|---:|
| Spearmen | 16 | 16 |
| Archers | 8 | 16 |
| Cavalry | 4 | 12 |
| Eagles | 2 | 8 |
| Ballistas | 1 | 12 |
| **Total** | **31** | **64** |

Compare available army capacities:

| Military container | Leadership |
|---|---:|
| Starting Ranger | 50 |
| Starting Warlord | 60 |
| Starting Warden | 60 |
| Fully developed city garrison | 80, or 90 in a starting capital |
| Combined Warlord, Warden and Ranger | 170 |

An empty fully developed city garrison can accommodate one complete military production cycle.

A single starting hero cannot.

This is intentional.

Players should:

- Develop hero leadership.
- Recruit additional heroes.
- Maintain multiple armies.
- Transfer troops strategically.
- Select which troop types best support their current objectives.

The game must not automatically increase leadership or garrison capacity merely because more recruitable troops are available.

---

# 21. Neutral recruitment locations

| Location | Available troops |
|---|---|
| Mercenary Camp | Human Spearmen, Archers, Cavalry |
| Forest Encampment | Orc Spearmen, Goblin Archers, Wolf Riders |
| Eagle Nest | Giant Eagles |
| Wyvern Roost | Wyverns |
| Dragon Lair | Dragons |

Neutral recruitment locations do not belong to factions.

Guardians must be defeated before recruitment becomes available. Use the shared protected-object mechanism in section 24.4. Once unlocked, the location remains accessible to all factions; its existing shared reserve and independent production countdown rules are unchanged.

Rare creature guardians do not surrender or offer to join.

Recruitment prices are identical to ordinary settlement prices.

Recruitment reserves are shared across competing factions.

Neutral locations maintain independent production countdowns.

Unlike settlement production, neutral location countdowns advance once per complete game day, not once per participating faction turn.

Standard neutral recruitment locations use five-day production cycles.

Dragon Lairs use ten-day production cycles.

The initial Dragon Lair may contain one recruitable Dragon.

Initial reserves and production countdowns are defined by scenario configuration.

Other neutral encounters may be hostile, offer to join for gold or offer to join for free.

Leadership restrictions always apply.

---

# 22. Artifacts

Artifacts provide real equipment bonuses.

Two categories:

- Lesser artifacts.
- Ultimate artifacts, collectively called **Crown Relics**. See the [named relics](../LORE.md#crown-relics) for their narrative identities.

Equipment slots:

1. Weapon.

2. Shield.

3. Helmet.

4. Armor.

5. Boots.

6. Ring.

7. Amulet.

Heroes may carry additional artifacts in an initially unlimited backpack.

## 22.1 Artifact attributes

Artifacts may improve:

- Ordinary army attack.
- Ordinary army defense.
- Personal hero combat statistics, when explicitly specified.
- Leadership.
- Movement.
- Scouting.
- Terrain traversal.
- Gold income.

Ultimate artifacts should be powerful but not make heroes invincible.

The additional Crown Relics use these owner-approved starting values for Standard and Large playtests.

| Crown Relic | Slot | Equipped bonus |
| --- | --- | --- |
| Shield of Eternity | Shield | +15% ordinary troop defense |
| Armor of the Immortal | Armor | +10% ordinary troop defense (army bonus; v0.12 replaced the former +4 personal defense) |
| Boots of the Windwalker | Boots | +2 movement points |
| Amulet of the Ancients | Amulet | +2 scouting range |

## 22.2 Automatic equipment

Automatically equip an acquired artifact when its slot is empty and equipping is legal, or when its replacement is unambiguously superior and the resulting army state is legal. Move replaced artifacts to the backpack. Leave incomparable artifacts in the backpack. Apply the capacity checks in §41 and the linked technical design to automatic and manual equipment changes outside combat.

## 22.3 Artifact transfers and preservation

Friendly heroes in one army or in a legal adjacent meeting can exchange artifacts without gold or movement cost. Validate each affected army, including leadership capacity, before committing; Crown Relics may be exchanged subject to the existing victory and forging rules.

Artifacts never permanently disappear from the campaign.

When heroes die:

- Victorious friendly heroes recover their artifacts.
- Victorious enemy heroes recover their artifacts.
- If no eligible victorious hero exists, artifacts remain in a bag on the battle tile.

Artifact bags and fallen hero markers are independent.

Resurrection does not restore lost artifacts.

Artifacts stranded above water or mountains require a flying army or a Master of the Wild (section 10.3) for recovery.

---

# 23. Buried ultimate artifact

Each map contains exactly one buried ultimate artifact.

The artifact is buried at the Ancient Forge, on an accessible terrain tile without a visible forge marker before successful excavation.

Four **obelisks** stand on every map; each one a kingdom visits shows part of the way. An obelisk may be guarded under section 24.4; the visit and its XP count only once the interaction is legal. The player never reads the word "fragment" (1.0.0, #929); only save keys and code use it. A visited obelisk is gray with a green tick, in sight and under fog of war; an unvisited one is in full color in sight and plain gray under fog. Each kingdom sees only its own visits. The hidden Ancient Forge itself has no visible marker before excavation.

Knowledge is shared across the faction and survives hero death.

Visiting all obelisks reveals the exact excavation location.

A hero may attempt excavation without having visited all obelisks.

Excavation:

- Requires a full unused movement allowance.
- Consumes the entire army turn.
- Completes at the beginning of the next faction turn.
- Returns the artifact if the location is correct.
- Returns nothing otherwise.

If the excavating hero dies before completion, the artifact remains buried.

Excavating the buried relic uncovers the Ancient Forge on that same tile. The forge stays there after the relic is moved. Use the campaign's normal discovery and visibility rules to display it. Any faction can win there by meeting the conditions in section 2.2.

---

# 24. Exploration rewards

## 24.1 Treasure chests

Players choose between gold and experience.

| Chest quality | Gold | XP |
|---|---:|---:|
| Small | 150 | 100 |
| Medium | 250 | 200 |
| Large | 350 | 300 |
| Exceptional | 500 | 450 |

Proposed Extra Small distribution:

- Four small chests.
- Five medium chests.
- One large chest.

Total potential gold: 2,200.

Small has 16 chests, Standard 20 and Large 24, all medium, the same number for each kingdom (owner, 2026-12-29, #892). The chests added then lie off the roads, at least two squares from anything else, and in the same places of every kingdom's part of the map. On the drawn maps, Extra Small and Small, they are the same in every campaign.

The small chest next to each Extra Small capital has no guard and opens for the first hero to arrive. A chest that only tells the player to defeat a distant army is not placed near a starting capital (owner, 2026-12-22).

## 24.2 Permanent improvement locations

Examples:

- Warrior's Academy.
- Fortress of Knowledge.
- Ancient Monument.
- Ranger's Lodge.
- Fountain of Endurance.
- Library.
- Raven Shrine (experience, half as much as a Library).

Improvement locations help the hero's troops or give experience; none raises the hero's personal attack, defense or HP (owner, 2026-12-22). On Extra Small: Warrior's Academy +10 leadership, Ranger's Lodge +1 scouting, Library +200 XP, Fountain of Endurance +5 percentage points troop defense (it was +5 hero HP; heroes keep HP gained before the change). Small, Standard and Large have the same four places for every kingdom, two near home and two farther out; computer rivals make a detour for one they have scouted (#720). They also have a Raven Shrine near home, +100 XP (#729); Extra Small does not. Since 1.0.0 the Academy gives +10 leadership instead of +5, and the Shrine +100 XP instead of +50 (owner, 2026-12-30, #931); a campaign saved earlier keeps the values it was started with.

Whoever arrives benefits at once, without a question: every hero of the army who has not been there yet (owner, 2026-12-29, #892). A card names the place, the bonus and the heroes. A hero who joins an army that already stands there uses Visit, which also asks nothing.

Each hero can benefit from a particular permanent improvement location only once.

Eligibility uses persistent hero identity.

Death and resurrection do not reset eligibility.

## 24.3 Exploration experience

| Achievement | XP |
|---|---:|
| First visit to each obelisk by a faction | 100 |
| First recovery of a particular ultimate artifact by faction | 300 |
| First capture of a particular settlement by faction | 200 |
| Each later capture by the same faction, even undefended (#827) | 25 |
| Library visit | 200 |
| Raven Shrine visit | 100 |
| Ancient Tome, each hero of the army | 200 |
| City Hall of the own kingdom, each hero once per city (#933) | 75 |

Conquest XP is shared by surviving capturing heroes separately from ordinary combat XP. Entering a friendly settlement grants neither reward; only its City Hall gives experience, once for each hero (14.4).

One-time faction rewards cannot be repeated through city exchanges, artifact transfers or revisiting locations.

Combined armies share XP unless a reward specifically targets an individual hero.

## 24.4 Neutral monsters, guardians and protected objects

Stationary neutral groups occupy one tile and do not require a hero. Reuse existing ordinary troop definitions and the automatic combat resolver. A hostile group is independent of all competing factions and hostile regardless of shared civilization. Nonhostile recruitment encounters are distinct and do not have mandatory hostile aggression unless configured as guardians.

A hostile stationary group has a default aggression radius of one tile: its own tile and all eight adjacent tiles (Chebyshev distance at most one). On each legal movement step into this area, it detects and attacks the moving army immediately, subject to flight and terrain engagement rules. Its local detection is not faction scouting or shared map visibility. It does not move on the adventure map, pursue outside the zone, replenish, grow or respawn in the initial implementation.

A guardian is a hostile group explicitly linked to one or more protected objects. Objects may require more than one guardian to be defeated. Supported objects include chests, lesser artifacts, visible Crown Relics, obelisks, improvement sites and neutral recruitment locations. A protected object cannot grant its reward or effect until all linked guardians are defeated, even if a flying army approaches from another direction. Place guardians near their objects and validate a legal engagement route. Not every object needs a guardian.

A player selecting a known guardian or protected object receives the confirmation in section 12.6. If a guardian is discovered unexpectedly while entering its zone, combat is mandatory. For overlapping zones, stop on the first triggering step and resolve eligible guardians sequentially in deterministic stable identifier order; re-evaluate after each battle and stop if the hero dies or the campaign ends. No reward or further movement occurs before all mandatory encounters on that step are resolved. Do not silently combine unrelated neutral groups into a new army.

| Outcome | Persistent result |
|---|---|
| Player victory | Defeated guardian removed; linked objects unlock when no required guardian remains |
| Guardian victory | Surviving troop counts persist at original location; normal HP recovery |
| Mutual destruction | Guardian removed; no victorious-faction combat reward; objects remain unclaimed |
| Another faction defeats guardian | Unlock applies globally |
| Guardian defeated without collecting reward | Any eligible hero may later claim it |

Use existing battle gold and XP rules; protected rewards are separate interactions and are never granted twice. Persistent object eligibility rules (one-time faction or hero rewards, chest consumption, artifact ownership and shared recruitment reserves) remain unchanged. If the triggering tile is the object tile, resolve combat first and then offer the normal interaction to a surviving eligible hero. If the hero is elsewhere, require legal approach and interaction.

Ground guardians cannot attack a flying army above terrain inaccessible to them. Fully flying guardians can engage such an army within their radius. Flying armies must still defeat required guardians before protected interaction. Apply existing stranded-hero and artifact recovery rules after combat. Castle and hamlet walls cannot be entered (§14.7).

**Armies of other kingdoms (v0.16, #832).** An army of another kingdom has the same one-square zone. A step onto any of the eight squares around it starts a battle at once, with the moving army as the attacker, also when that army was out of sight. The same flight and terrain rule applies. Rival armies and neutral groups around one square fight one after another in the stable order above, one battle per occupied square; if several armies share that square, the strongest defends. Ordinary hero battle rewards, artifact recovery and reports for both kingdoms apply, and the winner stays on the square it stepped onto. Routes avoid the zone of a rival in sight when another way exists; otherwise the forecast and confirmation of a guardian zone apply.

An army inside a settlement and troops posted in a watchtower without a hero have no zone. Only a step starts such a battle: recruiting, exchanging, merging, splitting, taking a gate and advancing onto a beaten defender's square never do. Armies already side by side fight only when one of them attacks or steps onto a square beside the other; stepping out of every zone is free. Computer players accept such a battle only at the odds at which they would attack.

## 24.5 Provisional neutral army configurations

Reuse equivalent Human/Orc unit statistics. These example compositions are starting points for simulation, not approved difficulty ratings.

| Group | Composition | Intended relative difficulty |
|---|---|---|
| Orc Scouts | 4 Orc Spearmen | Very easy |
| Goblin Raiders | 6 Goblin Archers | Easy |
| Orc Band | 8 Orc Spearmen | Easy |
| Orc Warband | 8 Orc Spearmen, 6 Goblin Archers | Moderate |
| Wolf Riders | 6 Wolf Riders | Moderate |
| Mercenary Company | 12 Spearmen, 8 Archers | Moderate |
| Orc Legion | 20 Orc Spearmen, 12 Goblin Archers | Hard |
| Wyvern Pack | 4 Wyverns | Hard |
| Dragon Guardian | 1 Dragon | Strong |
| Dragon Brood | 3 Dragons | Very strong |

Actual difficulty depends on the attacking army and must be computed and playtested. Do not assume the labels are accurate. Avoid introducing additional creature statistics until the existing units have been validated.

## 24.6 Gold piles

Small has 6, Standard 18 and Large 24 small piles of gold for every kingdom. They lie away from the roads, so that a hero with a small army finds something in the open country (owner, 2026-12-24, #745). Extra Small has none; its balance was measured without them.

| Pile | Share | Gold, in steps of 10 | Guards |
|---|---:|---:|---|
| Open | two in three | 50 to 150 | none |
| Guarded | one in three | 120 to 200 | 5 Spearmen, 3 Archers, 8 Spearmen, or 5 Spearmen and 2 Archers, equally often |

- A hero who enters the square takes the gold for the kingdom at once. There is no choice and no window; a short note shows the amount. The pile is then gone for everyone and does not come back.
- Guards follow section 24.4: they strike a hero who comes next to the pile. The fight therefore normally ends beside it, and the gold comes with the next step, onto the square itself.
- The guards are measured for a new hero (level 1, 55 health, no equipment; owner, 2026-12-24). 6 Spearmen and 2 Archers beat every group. One Cavalry wins as well, survives 5 Spearmen, survives 3 Archers in a little more than half of the fights, and falls against the other two. A hero without troops beats the first three groups and nearly always dies against 5 Spearmen and 2 Archers.
- Every kingdom has the same piles, amounts and guards at the same places of its region. The map number decides them with random numbers of their own, so terrain, roads and every other site are those of the same map without gold.
- Each pile takes the emptiest of twelve squares drawn at random, at least 3 squares from any other site, gate or pile, never on a road. Guards stand at least 4 squares away from those, and never within reach of a road or of the buried relic; the squares around their reach are open ground, so nobody has to fight them to pass. On a very full map one or two of a kingdom's guarded piles may find no such place; their gold then lies open.
- Computer rivals: Normal and Hard pick up an open pile they have seen within 3 squares on the way to anything else, and go farther only when nothing better is in sight. They set out for a guarded pile only when the estimate is Favorable, and do not walk into the reach of guards at a Risky one, except on the way to the Forge with all relics. Easy takes a pile only by chance.
- Campaigns saved earlier keep their map without piles.

## 24.7 Ancient Tomes

An Ancient Tome gives experience and nothing else (owner, 2026-12-29, #892). The first army to walk onto it reads it at once: every hero of that army gains 200 XP, and the tome is gone. Tomes are about half as many as the chests: 6 on Extra Small, 8 on Small, 12 on Standard and 12 on Large, the same number for each kingdom. They have no guards and are placed like the chests added with them (section 24.1). Computer rivals on Normal and Hard make for a tome they have scouted, as for a chest.

---

# 25. Kingdom Overview interface

The game must provide a centralized Kingdom Overview screen.

The player should not need to individually open every settlement to determine available troops, construction status or economic activity.

This is especially important for Standard and Large maps.

The Kingdom Overview contains three primary tabs:

- Recruitment.
- Settlements.
- Heroes.

## 25.1 Recruitment overview

Display all controlled settlements in one centralized screen.

For each settlement, display:

- Settlement name.
- Civilization.
- Settlement classification.
- Available troop quantities by type.
- Days until replenishment for each military building.
- Maximum reserve where relevant.
- Visiting heroes.
- Available garrison capacity.
- Occupation status.

Example:

| Settlement | Spearmen | Archers | Cavalry | Eagles | Ballistas |
|---|---|---|---|---|---|
| Capital | 12 / 2d | 8 / 4d | 4 / 1d | 2 / 3d | 1 / 5d |
| Blackstone | 16 / 3d | 4 / 1d | — | — | — |
| Greenfield | — | — | — | — | — |
| Ironhold | 8 / 2d | — | — | — | — |
| **Total available** | **36** | **12** | **4** | **2** | **1** |

The notation 12 / 2d means twelve troops currently available and two days until the next replenishment.

A dash indicates that the corresponding recruitment building is absent.

Zero available troops must be visually distinguishable from an absent recruitment building.

## 25.2 Recruitment overview actions

Players can:

- Select a settlement.
- Center the world map on the settlement.
- Open detailed recruitment.
- Purchase selected troops.
- Purchase the maximum affordable and legally supportable quantity.
- Recruit directly into a local garrison.
- Recruit into a hero army physically present in that settlement.

Remote recruitment into travelling hero armies is not allowed.

The centralized screen is a convenience interface, not a troop teleportation mechanic.

All recruitment actions use the same rules as the individual settlement interface.

## 25.3 Recruitment overview filters

Recommended filters:

- All settlements.
- Settlements with available troops.
- Settlements with newly replenished troops.
- Settlements with visiting heroes.
- Settlements with available garrison capacity.
- Settlements producing a selected troop type.

Recommended sorting:

- Settlement name.
- Available troops.
- Next replenishment.
- Recruitment value.
- Distance from selected hero, if convenient to implement.

For mobile screens, use compact rows or expandable settlement sections.

Avoid requiring horizontal scrolling for the essential recruitment actions where practical.

## 25.4 Settlement overview

Display:

- Settlement name and civilization.
- Hamlet, Town or City classification.
- Capital designation.
- Current income.
- Completed buildings.
- Current construction project.
- Days until construction completes.
- Garrison capacity and utilization.
- Number of visiting heroes.
- Occupation status.

Allow players to initiate construction remotely.

Construction does not require a hero to be present.

## 25.5 Hero overview

Display living heroes separately from fallen heroes.

Include:

- Name and portrait.
- Class and title.
- Level and experience.
- Movement.
- Location.
- Army membership.
- Leadership utilization.
- Pending level-up decisions.
- Resurrection cost where applicable.

Selecting a hero centers the map on their location.

Heroes sharing an army are visually grouped.

Provide a Next Available Army action.

## 25.6 Faction summary

The Kingdom Overview should display:

- Current gold.
- Daily recurring income.
- Number of controlled settlements.
- Active hero count and maximum.
- Available troop quantities by type.
- Victory of the Crown progress.

A future enhancement may display estimated recruitment expenditure for all currently available troops.

## 25.7 World map notifications

Proposed lightweight indicators:

- New troops available.
- Building construction completed.
- Hero recruited immediately or a legacy pending recruitment completed.
- Settlement undefended.
- Pending hero level-up.

Indicators should reduce unnecessary city visits.

Do not require the player to dismiss multiple modal dialogs every day.

---

# 26. Individual settlement interface

The settlement interface should display:

- Settlement name and civilization.
- Classification.
- Capital designation.
- Income.
- Occupation status.
- Existing buildings.
- Construction progress.
- Available construction options.
- Recruitment reserves.
- Troop production countdowns.
- Garrison capacity and utilization.
- Visiting heroes.
- Hero recruitment candidates.

Clearly distinguish:

1. Unpurchased recruitment reserves.

2. Actual defending garrison.

3. Visiting hero armies.

Players should be able to manage recruitment and transfers in a responsive interface that fills the available safe screen on phones.

## 26.1 Defense warning

Warn the player when troop withdrawal leaves a settlement undefended.

The warning does not prevent the action.

Players remain free to leave settlements without defenders.

## 26.2 Capacity warnings

If recruitment would exceed leadership or garrison capacity:

- Disable the invalid purchase quantity.
- Display the capacity restriction.
- Allow the player to choose a different destination if available.

Never silently destroy excess troops.

---

# 27. Hero achievement history

Automatically record meaningful hero events:

- Recruitment.
- Battles won.
- Enemy heroes defeated.
- Settlements captured.
- Dragons defeated.
- Artifacts discovered.
- Obelisks visited.
- Class milestones.
- Death.
- Resurrection.
- Final victory participation.

Achievements provide no gameplay bonuses.

Hero history remains available after death and resurrection.

---

# 28. Turn processing

At the beginning of each faction turn:

1. Advance the faction turn/day counter.

2. Determine which settlements are operational.

3. Apply occupation restrictions.

4. Complete eligible building construction.

5. Complete eligible legacy pending hero recruitment under its original rules.

6. Calculate recurring faction income.

7. Process military building production countdowns.

8. Reset movement.

9. Resolve pending excavation.

10. Refresh Tavern candidates when applicable.

11. Enable player actions.

## 28.1 Building completion processing

When a military building completes:

- Award its full initial production batch.
- Initialize its production countdown.
- Do not decrement the newly initialized countdown on the same turn.
- Do not award an additional regular production batch.

## 28.2 Production countdown processing

For each previously completed operational military building:

- Decrease days remaining by one.
- If the countdown reaches zero, add the configured production batch.
- Apply the maximum reserve limit.
- Reset the countdown to its configured production duration.

Occupation pauses the countdown.

Production must not occur more than once during the same eligible production event.

## 28.3 Initial scenario processing

On Day 1:

- Starting gold is already available.
- Starting heroes and troops are already available.
- Starting garrisons are already populated.
- Starting Barracks reserves contain twelve Spearmen.
- Starting Barracks countdowns contain five days.
- No additional recurring income is awarded.
- No additional regular production is awarded.

## 28.4 Neutral location processing

Neutral recruitment locations advance once per complete game day.

They must not replenish multiple times because several factions are active.

## 28.5 Victory processing

Check Victory of Steel and mutual elimination after completed actions and relevant turn-start events. Award Victory of the Crown upon valid confirmation at the Ancient Forge.

## 28.6 Hero and settlement action queue

Maintain a deterministic per-faction-turn action queue. Present active mobile armies with remaining useful actions first, then owned settlements with meaningful available actions (affordable legal construction, recruitment, pending decisions or other actionable notifications). A city with no useful legal action is skipped. An army inside a settlement remains selectable through its visiting state.

Keep the surviving selected hero or army selected when movement is exhausted and after ordinary movement, recruitment, combat, capture, rewards, artifact management, level-up and closing dialogs. Preserve camera position and zoom unless the player navigates or the target becomes invalid. Advance on explicit army or city navigation or Done/Skip; End Turn remains explicit. Any optional automatic-advancement setting must be opt-in and preserve mandatory decisions. Recompute eligibility without silently changing selection, spending gold, moving armies or constructing buildings. Rebind stable selection identities after state replacement; handle death, ownership changes and merges gracefully, and clear or replace selection at private handoff so another player's information cannot leak.

Players may manually select owned entities and revisit skipped entities; never duplicate queue entries. Resolve mandatory decisions, encounter playback and reward selection before advancing. Pending hero level-up choices persist across turns and saves. They do not block movement, attacks, offers, recruitment, artifact collection or End Turn. Commands use currently applied hero statistics until the player selects an upgrade.

After the queue is exhausted, present End Turn. End Turn is an explicit faction action, with a concise warning for unfinished meaningful actions and an option to proceed. Never automatically end a faction turn merely because the queue is empty. Existing income, construction, production and victory processing are unchanged.

Stationary hostile guardians do not take independent turns. Their combat is triggered by player/AI movement or explicit legal attacks, not by neutral recruitment production processing.

---

# 29. Campaign progression

## 29.1 Early game

Approximate Days 1–5:

- Independent exploration.
- Immediate Spearman recruitment.
- Early neutral hamlet conquest where available.
- Construction of Archery Range or other initial buildings.
- First economic investment.
- Decision between recruiting another hero and strengthening the army.
- Potential use of the capital garrison for offensive operations.

Players should be able to engage in meaningful exploration and conquest from Day 1.

## 29.2 Middle game

Approximate Days 6–15:

- Additional heroes.
- First regular military replenishments.
- Cavalry armies.
- Settlement specialization.
- Larger battles.
- First flying creatures.
- Competition for ultimate artifacts.
- Increasing hero leadership.

## 29.3 Late game

Approximate Day 16 onward:

- Advanced heroes.
- Combined armies.
- Heavy shooters.
- Possible Dragon recruitment.
- Fortified settlements.
- Decisive military engagements.
- Competition for artifact victory.

Not every campaign should reach late-game military tiers.

Early victories should remain possible.

---

# 30. Strategic playstyles

The game must support multiple viable strategies.

## 30.1 Aggressive conquest

Recruit additional Spearmen, conquer nearby hamlets and invest in military development.

Advantages:

- Early territorial expansion.
- Additional income.
- Greater construction capacity.
- Future recruitment centers.

Risks:

- Combat losses.
- Exposed capital.
- Delayed economic development.
- Vulnerability before the next replenishment.

## 30.2 Economic development

Construct Markets, Town Halls and City Halls.

Advantages:

- Increased future income.
- Larger garrisons.
- Greater long-term purchasing power.

Risks:

- Delayed military progression.
- Vulnerability during the investment payback period.
- Opponents may win through artifacts before investments pay off.

## 30.3 Exploration and artifact hunting

Recruit additional heroes and explore multiple regions.

Advantages:

- Treasure income.
- Hero development.
- Artifact victory progress.
- Improved map intelligence.

Risks:

- Independent heroes are vulnerable.
- Armies are dispersed.
- Recruitment centers may be far away.

## 30.4 Defensive development

Maintain substantial garrisons and construct City Walls.

Advantages:

- Strong settlement protection.
- Reduced risk of early conquest.

Risks:

- Reduced offensive and exploration capability.
- Opponents may pursue artifact victory.

## 30.5 Mobile warfare

Specialize in cavalry and flying creatures.

Advantages:

- Rapid territorial movement.
- Fast reinforcement collection.
- Ability to exploit undefended settlements.
- Access to otherwise inaccessible terrain.

Risks:

- Higher recruitment costs.
- Limited production.
- Reduced ability to replace losses.

## 30.6 Hero stacking

Combine two or three heroes into a powerful army.

Advantages:

- Combined leadership.
- Complementary commander abilities.
- Additional personal combat strength.

Risks:

- Reduced exploration coverage.
- Shared experience.
- Large financial investment.
- Fewer independently operating armies.

Hero stacking should be useful but not overwhelmingly superior to distributed armies.

---

# 31. Balance requirements

## 31.1 Core balancing targets

- A level-1 hero should have approximately the individual combat strength of ten Spearmen.
- Heroes should not make ordinary troops obsolete.
- Spearmen should provide inexpensive frontline durability.
- Archers should provide strong attack but poor survivability.
- A fully reinforced starting hero should reliably conquer a standard early neutral hamlet.
- Garrison withdrawal should remain a legitimate strategic choice.
- Additional settlements should provide meaningful advantages without immediately deciding the campaign.
- A fully developed settlement should finance its own regular troop production.
- Gold should remain valuable throughout the campaign.
- Independent five-day production cycles should encourage planning without unnecessary waiting.
- Low-tier troops should remain useful throughout the campaign.
- Artifact victory should prevent indefinite defensive stalemates.

## 31.2 Initial combat validation

A simplified reference combat simulation was executed using:

- Current damage formula.
- Simultaneous combat rounds.
- Fixed casualty priority.
- Independent ±20% damage multipliers.
- Revised Spearman, Archer and hero statistics.
- No artifacts.
- No commander combat bonuses for the tested Ranger.

Five thousand trials were executed per tested configuration.

### Hero versus ten Spearmen

| Outcome | Observed percentage |
|---|---:|
| Hero victory | 54.66% |
| Spearman victory | 35.56% |
| Mutual destruction | 9.78% |

These results support the intended approximate strength of a level-1 hero.

### Starting army against neutral hamlets

Average surviving Spearmen:

| Neutral defenders | Starting 8 Spearmen + 8 Archers | Reinforced 20 Spearmen + 8 Archers |
|---|---:|---:|
| 20 Spearmen | 3.44 | 16.30 |
| 16 Spearmen + 2 Archers | 1.98 | 15.16 |
| 12 Spearmen + 4 Archers | 1.37 | 14.56 |
| 12 Spearmen + 2 Cavalry (before #819) | 2.54 | 15.52 |

A level-1 Ranger was included in all attacking armies.

All tested attacking configurations won all five thousand trials against each listed defender composition.

Nearly all starting Archers survived.

The simulation indicates that purchasing additional Spearmen substantially preserves frontline troops, even when conquest is possible without purchasing them.

These are isolated reference simulations, not production game-engine validation or complete campaign simulations.

## 31.3 Neutral hamlet difficulty

Neutral hamlet defenders should not be balanced exclusively by:

- Troop quantities.
- Leadership.
- Recruitment value.

Actual battle performance must be considered.

Early nearby hamlets should be reliably conquerable using the reinforced starting army.

It is acceptable for the unreinforced starting army to conquer some hamlets while suffering greater casualties.

More difficult neutral settlements may be introduced later, provided equivalent strategic opportunities exist for opposing factions.

Proposed initial test target:

- At least 95% conquest success with the baseline reinforced army.
- Meaningful surviving infantry.
- Comparable difficulty across equivalent starting regions.
- No requirement to withdraw the capital garrison.

## 31.4 Capital rush balancing

Test:

- Independent hero attacking ten defending Spearmen.
- Reinforced starting army attacking a defended capital.
- Maximum opening army attacking a defended capital.
- Independent hero attacking an undefended capital.
- Both players withdrawing their entire garrisons.
- First-player advantage during an early rush.

Prefer balancing map distance, terrain and available military strength rather than prohibiting aggressive strategies.

## 31.5 Weekly production recovery

Test whether five-day production creates excessive delays after major defeats.

Evaluate:

- Losing most troops on Day 2.
- Losing most troops immediately before replenishment.
- Recovering using newly completed military buildings.
- Recovering using stored recruitment reserves.
- Recovering through neutral recruitment locations.

Do not introduce emergency free reinforcements without evidence that they are necessary.

## 31.6 Production and economy relationship

Maintain the following relationship when modifying troop prices, production quantities or income:

Regular five-day troop recruitment cost should approximately equal the income of a fully developed settlement over five days.

Current target:

1,375 gold = 1,375 gold.

Adjust related parameters together rather than changing isolated values without reviewing the overall economic effect.

## 31.7 Territorial snowballing

Capturing additional settlements increases:

- Recurring faction income.
- Potential recruitment capacity.
- Potential construction throughput.
- Territorial presence.

Counterbalancing mechanics include:

- Basic faction income independent of settlement count.
- Undeveloped captured hamlets.
- One skipped income and production turn after capture.
- Construction costs.
- Limited heroes.
- Travel distance.
- Leadership restrictions.
- Recruitment reserve limits.
- Artifact victory.

Additional artificial catch-up mechanics should not be introduced before playtesting demonstrates a need.

## 31.8 Hero stacking balance

The revised hero combat statistics reduce the advantage of hero-only armies.

Additional counterbalances include:

- Increasing recruitment prices.
- Maximum three heroes per army.
- Faction-wide hero limits.
- Shared experience.
- Loss of exploration coverage.

Evaluate hero-only armies and mixed hero/troop armies before introducing further restrictions.

## 31.9 Higher-tier troop balance

The revised Spearman and Archer statistics may change the relative value of Cavalry, Eagles, Ballistas and Dragons.

Specifically evaluate:

- Archers versus advanced ranged troops.
- Spearman cost efficiency.
- Cavalry durability.
- Flying creature mobility premium.
- Dragon affordability and combat effectiveness.

Do not assume the exact economic budget proves that every troop type is individually balanced.

## 31.10 Guardian, movement and prediction balance

Run deterministic seeded combat batches against candidate neutral groups with the starting army, reinforced opening army and later army compositions. Measure win, defeat and mutual destruction rates, troop losses, hero survival, XP and gold earned. Ensure early exploration offers several achievable encounters and unguarded rewards; reinforcement should expand viable options. Do not rebalance existing troop statistics merely to fit an untested monster label.

Compare equivalent faction starts using terrain-adjusted travel, accessible rewards and guardian difficulty. Check that multi-tile settlements and guardian zones do not block essential routes or invalidate existing capital-rush and neutral-hamlet targets. Check prediction calibration across scouting tiers and measure mobile responsiveness. Tune proposed guardian counts, compositions and forecast thresholds only with evidence.

---

# 32. Implementation principles

Separate game rules from rendering and user interface.

Use data-driven configuration for:

- Maps.
- Civilizations.
- Factions.
- Troops.
- Hero classes.
- Hero attributes.
- Settlement definitions.
- Buildings.
- Construction durations.
- Production cycles.
- Initial production batches.
- Regular production batches.
- Reserve limits.
- Recruitment prices.
- Income.
- Combat.
- Artifacts.
- Exploration.
- Permanent object footprints and interaction points.
- Neutral group definitions, aggression zones and protected-object links.
- Scouting information tiers and prediction configuration.
- Tutorial scenario and scripted steps.
- Victory conditions.

Persistent game state must support save and resume.

Randomness must be deterministic.

## 32.1 Military building state

Each completed military building must maintain sufficient state to determine:

- Building definition.
- Settlement association.
- Completion day.
- Current available recruitment reserve.
- Production cycle duration.
- Days until next replenishment.
- Whether production is currently paused.

Production countdowns and recruitment reserves must persist through save and resume.

## 32.2 Shared recruitment rules

All recruitment entry points must use the same underlying gameplay operation.

This includes:

- Individual settlement recruitment.
- Kingdom Overview recruitment.
- Recruitment into visiting heroes.
- Recruitment into stationary garrisons.
- Neutral recruitment locations.

UI entry points must not implement independent economic or leadership calculations.

## 32.3 Engine and presentation contracts

Agent 2 owns deterministic gameplay state, movement/pathfinding, terrain and occupancy, encounters, combat and forecasts, scouting, economy, production, AI, action queue, persistence, scenario validation and headless tests. Agent 1 owns original artwork, Godot scenes and rendering, terrain and sprite presentation, camera, touch UX, menus, confirmation windows, animation, tutorial presentation, browser/visual acceptance and integration. Agent 2 works through the CLI and owns headless acceptance; do not assign image generation, graphical design, screenshot inspection or visual acceptance to Agent 2.

The engine exposes authoritative queries and commands for legal destinations, reachable tiles, route steps and stopping reasons, visible entity information, attack preview, interaction eligibility, combat results, settlement gates, action queue and tutorial step state. Presentation renders these results and sends validated commands; it must not implement a competing pathfinder, combat formula, visibility rule or eligibility calculation. Define shared contracts before parallel changes; use small independent PRs, explicit issue ownership, dependencies and integration tests. Coordinate shared files to avoid concurrent conflicting edits.

Persistent state includes object footprints/anchors, guardian troop counts and defeated state, protected links, object claims, army location/visiting state, knowledge, movement, queued actions as appropriate, tutorial state if supported and random state. Version saves and map fixtures; migrate or explicitly reject incompatible older saves without silently corrupting them. Preserve the deterministic outcome of committed commands. The tutorial and prediction use isolated state/randomness.

## 32.4 Art and presentation baseline

Target the original Heroes of Might and Magic (1995) level of visual quality: illustrated terrain with natural transitions, recognizable settlements and creatures, readable faction ownership, distinct rewards, hero portraits and a clear fantasy interface. Use original or appropriately licensed assets with recorded provenance; do not copy game sprites, screenshots, icons, layouts or copyrighted artwork. Prioritize clarity and coherent art direction over expensive effects.

Use layered rendering: base terrain, decorations, permanent objects, mobile entities, then interaction overlays. Logical tiles remain square even when perspective artwork extends across cells. Keep terrain readable at multiple zoom levels and distinguish ground passability, fog, danger and current-turn reach. A castle may change artwork as it develops without changing footprint. Support modest animation and mobile performance; no new tactical combat screen is required.

---

# 33. Required automated validation

## 33.1 Starting configuration

Verify:

- Starting capitals contain only Tavern and Barracks.
- Neutral hamlets contain no completed buildings.
- Starting heroes receive eight Spearmen and eight Archers.
- Starting capitals receive ten garrison Spearmen.
- Starting Barracks reserves contain twelve Spearmen.
- Purchasing all twelve Spearmen costs 120 gold.
- All three hero classes can command thirty Spearmen and eight Archers.
- The maximum opening army consumes forty-six leadership.
- Garrison withdrawal can legally reduce defending troops to zero.

## 33.2 Production

Verify:

- Each military building maintains an independent production countdown.
- Starting Barracks first replenish on Day 6.
- Newly completed buildings immediately receive one full production batch.
- Archery Range completion makes eight Archers available immediately.
- The next regular production event occurs five days after completion.
- Different completion days produce different replenishment days.
- Purchases do not reset production countdowns.
- Production does not exceed maximum reserve capacity.
- Full reserves do not generate hidden excess troops.
- Construction and production cannot award duplicate batches.
- Neutral recruitment locations advance only once per complete game day.

## 33.3 Recruitment and transfers

Verify:

- Unpurchased troops never participate in combat.
- Recruitment deducts the correct amount of gold.
- Recruitment cannot exceed available reserves.
- Recruitment cannot exceed available gold.
- Recruitment cannot exceed receiving capacity.
- Kingdom Overview recruitment follows ordinary recruitment rules.
- Remote recruitment into travelling heroes is prohibited.
- Troop transfers do not duplicate troops.
- Movement is not restored through troop transfers.
- Disbanding never produces gold, experience or replacement reserves.

## 33.4 Heroes

Verify:

- Hero limits cannot be exceeded.
- Immediate recruitment charges and creates exactly once, respects daily limits, placement and caps, and exposes the new hero immediately; legacy pending saves migrate idempotently under their original timing. Compare the full-movement baseline with seeded campaign simulations.
- An army cannot contain more than three heroes.
- Mobile player armies always contain heroes.
- Identical class abilities do not stack.
- Commander combat bonuses are applied according to their configured scope.
- Hero stacking does not duplicate troops or artifacts.
- Fallen hero markers are created exactly once per death.
- Resurrection preserves identity and progression.
- Resurrection does not restore lost artifacts.
- Resurrection respects movement restrictions.

## 33.5 Settlement conquest

Verify:

- Ownership changes immediately after successful conquest.
- Completed buildings are preserved.
- Original civilization is preserved.
- Recruitment reserves reset to zero.
- Exactly one income and production cycle is skipped.
- Production countdowns pause during occupation.
- Capture does not create an initial production batch.
- Repeated capture does not generate additional income.
- Pending construction and legacy pending hero recruitment are resolved correctly.

## 33.6 Economy

Verify:

- Base faction income is calculated correctly.
- Each operational hamlet contributes seventy-five gold.
- Building income bonuses are calculated correctly.
- A fully developed city generates 275 gold per day.
- The cost of regular five-day military production equals 1,375 gold under the baseline configuration.
- The basic faction income remains separate.
- Artifact transfers cannot duplicate income.
- Construction costs are deducted exactly once.

## 33.7 Save and resume

Verify:

- Production countdowns survive save and reload.
- Available troop quantities survive save and reload.
- Combat randomness cannot be rerolled.
- Tavern candidates cannot be rerolled.
- Level-up choices cannot be rerolled.
- Occupation state survives save and reload.
- Pending construction and legacy pending recruitment complete exactly once; new immediate recruitment and its daily limit survive save/reload without duplication.
- The uncovered Ancient Forge, its tile, relic ownership and the campaign outcome survive save and reload.

## 33.8 Campaign setup and Crown victory

- Standard and Large support manual and random civilization selection, distinct faction colors, mixed Human and AI controllers, and Easy, Normal and Hard per AI faction. Resolved choices survive save and reload.
- Hard AI starts with more gold than Normal and adopts a very aggressive strategy. Playtests measure the effect of its configurable advantages.
- Recovering the buried Crown Relic uncovers the forge on the excavation tile. Collection across multiple heroes, assembly away from the forge, and canceling the confirmation leave the campaign in progress.
- At the forge, a living hero carrying all required relics in equipment or backpack can confirm forging and win. Check this with three, five and seven required relics.

## 33.9 Multi-tile objects and movement

- All six standard castle cells have correct occupancy; five wall cells are blocked for ground and flying armies and the gate is the only legal entry.
- Friendly entry/exit, capacity, hostile capture, undefended capture and flight restrictions follow shared rules.
- Map load rejects overlaps, out-of-bounds footprints and inaccessible gates.
- Reachable-tile results agree with legal movement for every terrain, diagonal cost, road, flying army, occupancy and remaining allowance.
- Range refreshes after movement, combat, equipment, transfers and turn changes; no movement reset exploit.
- Multi-day routes stop at encounters and use authoritative movement costs; safe routes avoid known danger when available.
- Dimming, fog and route previews do not reveal hidden information. Compare states with identical player observations and different undiscovered blockers: previews remain identical until the difference is revealed.

## 33.10 Guardians and attack prediction

- Trigger hostile combat from all eight adjacent cells and direct attack; no trigger outside radius or for nonhostile encounters.
- Resolve overlapping zones deterministically, stop movement and prevent reward access until all required guardians are defeated.
- Test one guardian protecting multiple objects and multiple guardians protecting one object.
- Test ground and flying engagement over land, water and mountains, including stranded heroes and protected interaction.
- Exercise known and hidden guardian interception during wall flight, including overlapping zones, a surviving flyer
  returning to its reserved fallback, loss of the last flyer, and legal placement of fallen markers and artifacts.
  Verify movement is charged through interception, no fallback interaction repeats, and save/reload restores the
  resolved position or defeat with no army saved on a wall.
- Victory, defeat and mutual destruction preserve correct guardian state, surviving troops, rewards and victory checks.
- Save/reload preserves guardian state, links, claims and random state; no respawn or duplicate gold/XP.
- Confirmation cancellation has no side effects; known route danger is confirmed; unexpected and defensive encounters remain mandatory.
- Prediction respects scouting tiers, cannot leak hidden enemy state, never consumes actual RNG and does not mutate campaign state. Repeated preview/save/reload cannot change the actual battle result. With the same preview seed and player observations, changing an unknown defender, equipment or reward cannot change visible forecasts.
- AI uses the same legal actions, fog and encounter rules.

## 33.11 Action queue, mobile UX and tutorial

- Hero-first then actionable-city ordering, manual override, skipped city handling, Done/Wait, pending modal blocking and explicit End Turn.
- Camera selection, drag, pinch, route preview, touch targets and castle hit testing work on landscape phone, tablet and desktop.
- Range overlay and attack dialog display engine results correctly and remain readable at supported zoom levels.
- Guided tutorial uses a fixed scenario and real commands; every scripted step has an expected state transition and stable control target.
- Headless replay completes without user intervention; graphical replay demonstrates the same actions, including highlights, pointer and result.
- Restart, skip and exit do not alter normal campaigns or saves. Repeated Continue cannot execute a step twice.
- Validate the tutorial with repeatable browser profiles. Real iPhone/iPad testing is optional and non-blocking; record physical and emulated evidence separately.

---

# 34. Preliminary development roadmap

| Version | Scope |
|---|---|
| POC 0.1 | Square map, terrain, movement |
| POC 0.2 | Heroes, army management, automatic combat |
| POC 0.3 | Settlements, construction, recruitment, economy, production countdowns |
| POC 0.4 | Artifacts, exploration, progression, resurrection, victory |
| POC 0.5 | Complete Extra Small hot-seat campaign |
| POC 0.6 | Small map, neutral settlements, expanded Kingdom Overview |
| POC 0.7 | Procedural map generation |
| POC 0.8 | Computer-controlled opponents |
| Later | Larger campaigns and online multiplayer |

The basic centralized recruitment and settlement overview should be included with POC 0.3.

Advanced sorting, filters and notifications may be added incrementally.

AI uses the shared gameplay actions and rules. Standard and Large difficulty settings configure AI behavior and advantages as specified in section 4.4.

The current implementation uses Godot and GDScript; preserve the established repository delivery pipeline. Do not introduce a new engine or paid service without owner approval.

## 34.1 Historical TAD v0.6 roadmap

The following captures the previous baseline and does not override v0.7 priorities in Epic D #287. Outstanding compatible requirements remain tracked.

- P0. Movement correctness, multi-tile occupancy, continuous map, reachable shading, touch controls, and original
  terrain and castle artwork.
- P1. Guardians, attack confirmation and prediction, action queue, original monster and reward artwork, and settlement presentation.
- P2. Complete the Guided Tutorial and polish once the interface contracts stabilize.

Run independent engine and presentation work in parallel on shared contracts. The new roadmap builds on the original
POC milestones. TAD version numbers are independent of POC milestone numbers.

---

# 35. Deferred features

Do not implement initially:

- Multiple economic resources.
- Troop or hero upkeep.
- Diplomacy.
- Trading between factions.
- Free-form city construction.
- Construction queues.
- Advanced siege mechanics.
- Troop promotions.
- Additional hero classes.
- Remote resurrection.
- Population management.
- Automated city management.
- Complex quests.
- Individual creature combat abilities.
- Remote troop transportation.
- Global synchronized military production weeks.

Training Grounds and additional troop production upgrades may be considered after initial playtesting.

Any future production upgrade must be reviewed against the fully developed city income target.

---

# 36. Design decision register

## 36.1 Established gameplay decisions

| Mechanic | Decision |
|---|---|
| Starting capital buildings | Tavern and Barracks only |
| Neutral settlements | Undeveloped hamlets |
| Starting heroes | One |
| Starting mobile army | Eight Spearmen and eight Archers |
| Starting capital garrison | Ten Spearmen |
| Initial Barracks reserve | Twelve Spearmen |
| Initial recruitment | Entire available reserve can be purchased |
| Garrison withdrawal | Entire garrison can be withdrawn within leadership limits |
| Maximum opening army | Thirty Spearmen and eight Archers |
| Maximum opening leadership used | Forty-six |
| Mandatory minimum garrison | None |
| Mobile hero-less armies | Not allowed |
| Stationary hero-less garrisons | Allowed |
| Ordinary troop recruitment | Paid with gold |
| Production model | Independent cycles per military building |
| Production duration baseline | Five days |
| Production countdown | Visible to player |
| New military building | Full initial production batch |
| Centralized troop overview | Required |
| Base faction income | 125 gold/day |
| Base settlement income | 75 gold/day |
| Fully developed city economy | Own income covers regular troop production |
| Neutral hamlet defenders | Varied compositions of comparable difficulty |
| Early conquest | Possible with reinforced starting army |
| Capture occupation | Skip one income and production turn |
| Troop disbanding | Permanent, no refund |
| Archery Range prerequisite | Completed Barracks |
| Administrative development | Hamlet → Town → City |
| Tavern | Hero recruitment and additional garrison capacity |
| Maximum faction heroes | 3 / 4 / 6 / 8 by map size |
| Maximum heroes per army | Three |
| Additional hero recruitment prices | 500 / 1,000 / 1,500 / ... |
| Hero personal combat strength | Approximately ten Spearmen |
| Spearman combat role | Durable, low-attack frontline |
| Archer combat role | High attack, low defense and durability |
| Map geometry | Square tiles, eight directions, diagonal multiplier 1.5 |
| Standard castle | Fixed 3 × 2 footprint, designated entrance |
| Hostile neutral group | Stationary, one tile, one-tile aggression radius including diagonals |
| Guarded objects | Defeat all linked guardians before interaction |
| Attack UX | Confirm intentional hostile attacks and show scouting-dependent estimates |
| Reachable terrain | Slightly gray out terrain beyond current-turn range |
| Camera | Continuous map, drag pan and pinch zoom |
| Action navigation | Heroes first, then actionable cities, explicit End Turn |
| Guided tutorial | Predefined scenario, Continue-driven real actions with highlighted controls |
| Visual target | Original Heroes of Might and Magic (1995) quality using original assets |
| Agent ownership | Agent 1 graphics/UX; Agent 2 engine/rules/CLI validation |

## 36.2 Baseline balancing configuration

The following values are adopted as the working v0.3 configuration.

They remain adjustable through balance testing.

| Parameter | Baseline |
|---|---|
| Starting gold | 400 |
| Spearman attack / defense / HP | 1 / 8 / 10 |
| Archer attack / defense / HP | 4 / 1 / 8 |
| Hero attack / defense / HP | 10 / 10 / 55 |
| Regular military production | 16 / 8 / 4 / 2 / 1 |
| Military reserve maximum | Two production batches |
| Eagle recruitment price | 200 |
| Ballista recruitment price | 375 |
| Dragon production cycle | Ten days |
| Dragon maximum reserve | One |
| Maximum developed garrison | Eighty leadership, ninety in a starting capital |
| Fully developed city income | 275 gold/day |
| Full regular troop recruitment cost | 1,375 gold/five days |

## 36.3 Remaining provisional decisions

### 36.3.1 Approved working baselines

- Extra Small starts with the same hero class for both factions and a configurable first player. The shipped fixture uses a Warlord in each faction.
- Small starts with the four neutral-hamlet defender configurations in section 31.2. Use game-engine results to tune them if equivalent positions prove materially different.
- Simultaneous elimination ends in a draw under section 2.3. Grand Guardian casualty recovery follows section 10.2.
- Standard and Large faction setup and AI difficulty follow section 4.4. Victory of the Crown requires assembly and confirmation at the Ancient Forge under section 2.2.

### 36.3.2 Decisions still provisional

- Exact starting hero assignment policy for later scenarios.
- AI difficulty tuning, including Hard starting gold and the type and size of additional Hard advantages.
- Evaluate the provisional bonuses for the additional Standard and Large Crown Relics in section 22.1 using automated simulations; optional human calibration is tracked separately.
- Exact Tavern candidate selection and refresh rules.
- Replacement hero recruitment cost.
- Hero recruitment cancellation consequences.
- Resurrection prices.
- Commander combat bonuses applying only to ordinary troops.
- Hero class starting attributes and progression.
- Exact maximum leadership growth.
- Numerical building costs and construction durations.
- Building prerequisites beyond the confirmed Barracks requirement.
- Exact garrison capacity bonuses.
- City Walls defense bonus.
- Two-batch reserve accumulation limit.
- Preservation and pause of production countdowns after conquest.
- Construction and recruitment restrictions during occupation.
- Battle gold rewards.
- Experience thresholds and experience rewards.
- Treasure chest rewards.
- Artifact income bonuses.
- Basic faction income eligibility when no operational settlement remains.
- Detailed movement accounting during troop transfers.
- Neutral hamlet defender configurations.
- Higher-tier troop combat statistics.
- Campaign duration targets.
- Guardian placement counts, composition and difficulty; no respawn is the initial design baseline.
- Gate orientation and exact entry/exit movement accounting, preserving existing anti-exploit rules.
- Scouting tier thresholds, probability/casualty ranges, difficulty labels and simulation budget.
- Camera zoom limits, overlay opacity, action queue eligibility details and tutorial pacing.
- Proposed 5–8 minute tutorial duration and implementation sequencing.

These are working defaults, not immutable gameplay requirements.

---

# 37. Extra Small acceptance and campaign progression

The original Extra Small fixture remains a complete playable campaign with two human-controlled factions. Its engineering acceptance uses automated checks and the [Extra Small POC plan](extra-small-poc.md). Human sessions, subjective approval, physical-device testing and human balance calibration are optional, non-blocking follow-ups in [Product Acceptance #227](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/227). Never represent emulation as physical testing.

The approved TAD v0.8 remains the game-design source of truth until this v0.9 proposal is approved. On approval, the gameplay rules in this document continue unchanged except where v0.9 explicitly says otherwise; v0.9 presentation provisions in [the adventure interface design](tad-v09-adventure-interface.md) become the consolidated player-experience baseline. Preserve completed engine work and historical evidence while migrating unfinished compatible work. Online multiplayer remains deferred in #149.

Use this fixture to validate the following parts of the game loop:

- Movement and exploration.
- Automatic combat.
- Hero development.
- Settlement development.
- Independent military production cycles.
- Paid recruitment.
- Army and garrison management.
- Centralized kingdom management.
- Economic specialization.
- Artifacts.
- Military and artifact victory.

The subsequent Small map validates neutral settlement conquest and territorial economic expansion. Optional computer opponents and the practice tutorial have separate checks (§4.1). The forward movement, visual, guardian and tutorial work is in §34.1.

The primary objective is to create a game that is simple to understand, difficult to master and encourages players to take just one more turn.

---

# 38. Guided Tutorial

**Superseded in part by [TAD v0.15 §6](tad-v15-platforms-and-worlds.md):** the lesson has eleven steps instead of the chapters of 38.3, is played with the real controls or with Next alone, and explains the Crown victory instead of playing it.

Provide a separate Guided Tutorial accessible from the main menu at any time. The player only needs to press Continue. Preserve the existing player-driven tutorial and its acceptance criteria unless the owner separately decides otherwise.

## 38.1 Deterministic scenario

Use a small handcrafted scenario with predefined map, faction, hero, army, city, monster, chest, obelisk, artifact, buildings, gold, movement and scripted opponent actions. Fix the seed and choose legal actions and scenario composition so expected outcomes are repeatable and the tutorial hero survives required demonstrations. Do not alter combat formulas or create a separate tutorial gameplay implementation. Use an isolated campaign and random stream. Normal campaign saves, achievements and progress are unaffected.

## 38.2 Continue-driven presentation

Each step has a stable identifier, short explanation, camera target, actual control or map target, scripted gameplay command or presentation action, expected result and completion condition.

On Continue, move the camera to the relevant target, highlight the actual control or tile, show an animated pointer/touch indicator, visibly activate the real control and execute its normal command. Show the resulting state and a short explanation, then wait for the next Continue. Camera-only demonstrations use actual pan/zoom behavior. When demonstrating a modal, visibly select its scripted choice. Prevent duplicate execution while a step is running. Do not replace live gameplay with screenshots, videos or simulated button labels.

Provide progress, Restart, Skip Tutorial and Exit. A Previous control is optional and must restore an exact checkpoint rather than reverse arbitrary game actions. Target duration 5–8 minutes, subject to usability testing.

## 38.3 Tutorial chapters

| Chapter | Demonstration |
|---|---|
| 1. Your kingdom | Starting castle, hero, faction and gold |
| 2. Hero selection | Select hero; observe current-turn range shading |
| 3. Navigation | Pan, pinch zoom, destination preview, confirm movement |
| 4. Exploration | Collect an unguarded chest and choose gold or XP |
| 5. Scouting | Inspect a visible neutral guardian and its aggression zone |
| 6. Combat | Review attack forecast, confirm, resolve automatic combat and inspect casualties |
| 7. Hero progression | XP and a predefined legal level-up choice |
| 8. Settlement development | Enter a castle through its gate and construct an Archery Range |
| 9. Recruitment | Advance the required turns, recruit troops and transfer within capacity |
| 10. Turn management | Army and City navigation, Done/Skip and explicit End Turn |
| 11. Artifacts | Collect and equip an artifact; visit an obelisk |
| 12. Victory | Demonstrate Victory of Steel and demonstrate Victory of the Crown through relic assembly and explicit confirmation at the Ancient Forge |

Use scenario setup or deterministic legal intermediate actions to keep demonstrations short. If a chapter requires a second hero, completed building or specific reward, configure the scenario or execute valid setup commands; never silently violate normal gameplay rules. All demonstrated outcomes must match the TAD.

## 38.4 Shared implementation and regression test

Agent 2 defines the scenario, action sequence, stable command identifiers, expected state transitions and headless replay tests. Agent 1 implements the tutorial overlay, camera choreography, control highlighting, pointer animation, Continue and result presentation using the same scenario and command interface.

The complete scripted tutorial must pass headlessly without graphical dependencies, validating expected state transitions and demonstrations of both victory conditions with legal deterministic branches or resets where necessary. Graphical tests execute the same scenario and sequence and verify camera behavior, pointer animation, displayed results, and that each highlighted control exists and triggers the expected command. Record mobile visual evidence and validate readability and touch behavior. A first-time player should be able to finish the tutorial and begin playing independently in approximately ten minutes without a manual.

## 38.5 Player-driven Practice Campaign

Keep the predefined beginner Practice Campaign distinct from the Continue-driven Guided Tutorial. Players make their own decisions in Practice; both modes use real commands, deterministic scenarios and the ordinary rules and interfaces. Tutorial state must not affect ordinary campaign saves.

# 39. Mobile player experience and settlement management

Use shared responsive components and safe-area geometry in portrait and landscape. Legend, settlement, kingdom, hero and cinematic combat screens fill the available phone safe area; results use nearly all of it. Attack confirmation keeps essential known information and actions visible without scrolling at supported minimum viewports; secondary details may expand or scroll. Simple confirmations may be smaller. Keep primary actions visible and target approximately 44 CSS points, adapting to available space and accessibility needs.

Settlement management visually separates garrison, the visiting shared army, unpurchased reserves, construction and Tavern. Graphical troop slots show portraits and quantities. Support drag-and-drop and an accessible select-source/tap-destination equivalent, including partial quantities. Show leadership, garrison capacity, prices and reasons for invalid moves. Transfers are atomic, legal, conserve troops and never reset movement; disbanding is a separate explicitly confirmed command. Up to three hero tabs display portraits, attributes, artifacts and bonuses while referencing the one actual army, never duplicated inventories.

Use original illustrated building cards to distinguish constructed, available, in-progress and locked buildings. Show purpose, cost, duration, production, economic effects and prerequisites. A city panorama is a later enhancement, not a dependency for functional management. Investigate the reported Orc-city distortion against actual footprint, anchor, scaling, aspect and perspective; keep engine gates and footprint and fog-safe partial visibility intact. Target Heroes of Might and Magic I (1995) as the minimum artistic reference and Heroes II (1996) as aspirational, using classic games for quality and interaction only, with original or appropriately licensed assets and provenance.

# 40. v0.7 validation and interface contracts

Agent 1 owns presentation, mobile interaction, artwork, browser evidence and deployment. Agent 2 owns deterministic rules, recruitment, authoritative combat-event contracts, state, save migration, seeded balance and headless validation; Agent 2 has no graphical acceptance duties. Integrate already implemented persistent attack orders and knowledge-safe protected-reward queries; do not duplicate them. Exchange stable identifiers, knowledge-filtered views, validated commands and immutable event data across the boundary. Test indistinguishable visible states against varying hidden state to detect information leakage. Preserve mandatory surprise and guardian encounters.

Extend existing Godot and Playwright infrastructure, rather than creating a parallel harness. A deterministic practice regression exercises Legend; Human and Orc settlements; hostile attack confirmation/cancel and distant inspection; Wolf Riders, Spearmen and Archers recruitment; selection after recruitment; Roadwatch cinematic battle, casualties and log, selection and settlement; troop transfer and construction; Kingdom Overview; and immediate Ranger Lisa recruitment and capital selection. Cover iPhone-sized WebKit portrait and landscape, iPad, Android Chromium and desktop Chromium, capture screenshots, console errors and the exact deployed commit. Resolve any fixture mismatch through legal deterministic setup, not special tutorial gameplay. Emulation is not physical testing; optional human acceptance remains non-blocking in #227.

# 41. Unified hero, army and settlement management (v0.8)

These owner-approved rules extend the earlier sections. The [implementation design](tad-v08-management.md) specifies authoritative operations, migration, edge cases, interfaces, acceptance and delivery slices. Existing automatic combat, factions, gold economy, hero progression, production, Crown victory and movement fatigue remain in force.

## 41.1 Army identity and management

A mobile army contains one to three living heroes and may have no ordinary troops. One hero displays its name; a combined army displays `Army N`, with the lowest available positive N unique among the faction's currently combined armies. The two-hero remainder of a three-hero split retains the combined name whichever side departs; adding a third hero retains it. A combined name disappears when no combined group remains. Persistent IDs remain independent of display names and follow existing merge and split lifecycles. See the linked design for collisions, death, resurrection, orders and save migration. Custom names are deferred.

Each army has one authoritative total of troops, the sum of what each hero leads (section 9.9, #888), and one authoritative military strength indicator, distinct from leadership, count, movement and outcome prediction. Use the existing combat power formula with the documented display scale and information restrictions. Army Management shows name, strength, leadership used/capacity, exact movement remaining/maximum, scouting, commander bonuses and troops. Selectable hero portraits show name, class, title, level/XP, personal attack/defense/HP, leadership, abilities, equipped artifacts, backpack and pending level choices. Hero selection never duplicates troops. Offer contextual Merge, Split and Exchange with explanations when disabled, and previous/next army without closing. Open this same screen from map, sidebar, Kingdom Overview, settlement and applicable exchange screens.

## 41.2 Meetings, exchanges and splits

Ordinary selection never implicitly merges. Explicit Meet approaches a legal adjacent tile, then opens the two-sided interface when successful. Exchange troops or artifacts without extra movement, including when exhausted, subject to ownership, capacity, locality, artifact and fatigue rules. Merge is separate and preserves movement fatigue. Cancel keeps the armies independent and retains movement already spent. Direct hero transfers between existing armies are unsupported; membership changes through Merge and Split only, also when they are called Join and Part (#888). Merging needs no shared capacity, because every hero keeps their own troops and limit.

Split into two nonempty hero groups at a time. For three heroes select one or two departing heroes. Departing heroes take their own troops along (#888); the lanes that open afterwards allow every adjustment. Preview strength, capacity, movement and composition, then choose an affordable legal departure tile and confirm atomically. Preserve origins, artifacts, individual progression, flight legality and fatigue. If no legal distribution or departure exists, explain and disable confirmation. Separating three individual heroes requires two legal operations.

### Shared tiles (owner decision, #599)

- A player's army may end a move on a tile held by another of that player's armies. It may not pass through one. Computer opponents do not move onto their own armies.
- The interface offers Merge only when another of the player's armies stands on the selected army's tile. It offers Split only when the selected army has two or more heroes.
- Merging on a shared tile costs no movement. The result keeps the greater movement fatigue of the two armies.
- Splitting leaves both armies on the same tile, equally tired. It costs no movement, so an exhausted army can split.
- The strongest army on a shared tile defends it. One attack is one battle. While another defending army remains, the attacker spends the step, stays outside and captures nothing. An army still on the tile picks up artifacts that fallen heroes leave there.
- The engine keeps merge and split between adjacent tiles, which charge the normal step. Computer opponents use them.

The reusable two-sided interface also manages garrison/visiting army transfers. Display applicable portraits, troops, strength, leadership and movement on each side. Support tap, optional drag, partial and maximum legal quantities, preview, validation, Cancel and Confirm. Troop exchange, artifact exchange, merge, split and recruitment are separate atomic operations. Never automatically redistribute or destroy troops to make an artifact change legal.

## 41.3 Leadership artifacts

Retain the artifact catalog and Helm of Sovereignty leadership bonus. Before removing, replacing or transferring equipped artifacts, validate effective leadership of each affected army. Reject any voluntary capacity reduction that leaves it over capacity, while preserving the existing involuntary-overflow rules and legal actions that reduce overflow. Explain the shortfall and link directly to troop management. For example, an army using 36 of 40 capacity with a +10 Helm must first free 6 when removal would leave capacity 30. The exact prescribed message and auto-equipment comparison are in the linked design. No leadership artifact migration is introduced.

## 41.4 Navigation and movement display

A persistent compact sidebar switches between Armies and Cities, one entry per mobile army and owned city. Tap selects and centers; Manage opens management. Previous/Next traverse all owned entities; Next Available Army requires a legal movement action and Next Actionable City uses unsuppressed legal opportunities. Preserve selected army when exhausted and restore selection, map zoom, camera and applicable tab after ordinary actions or modal closure. Mandatory decisions remain reachable independently.

One segmented ring surrounds each army portrait or portrait group. Use absolute remaining movement: green above 6, yellow above 2 through 6, red above 0 through 2, gray at zero. Positive fractional movement must remain visible. Segments diminish with consumption, without portrait numerals; exact values appear in management. Selection highlighting is visually distinct.

## 41.5 Settlements and opportunities

All owned capitals and captured or neutral settlements use one management model with Garrison/Visiting Army, Recruitment, Construction and Tavern tabs and the existing valid six-cell 3 × 2 or rotated 2 × 3 footprint and gate. Show income, defense, capacity, production countdowns and opportunities. Unpurchased reserves, actual garrison and visiting army are distinct. Remote owned-garrison recruitment follows occupation, capacity and affordability rules and never teleports troops. Local garrison/visitor transfer uses the shared interface. Preserve the current tab when navigating settlements.

Recruit All identifies its destination, previews quantities, cost and resulting capacity and proposes a deterministic legal allocation when resources are insufficient. Explain exclusions and permit adjustments before confirmation. The technical default is highest tier first with stable tie-breaking, not a new gameplay rule.

Use contextual icons for affordable recruitment/construction/Tavern, newly replenished reserves, construction completion, advisory empty or insufficient garrison and visiting army. Distinguish actionable and informational states. Done/Skip dismisses ordinary opportunities for the turn; genuinely new events can reappear under the linked policy. End Turn warns once about unused optional actions and permits confirmation, while preserving mandatory decisions.

## 41.6 Delivery and acceptance

Agent 1 owns presentation, mobile UX and browser acceptance; Agent 2 owns authoritative engine, persistence and deterministic tests. Implement independently deliverable slices against the shared explicit-ID contracts and fixtures. Validate naming, conservation, fatigue, terrain, meetings, artifacts, strength, fog, persistence, selection, recruitment and warnings as specified in the [implementation design](tad-v08-management.md). Automated browser profiles are engineering evidence; physical-device testing is valuable and non-blocking. No graphical or gameplay implementation is authorized by this design draft.

**End of TAD v0.8**

## 42. TAD v0.13 — The Raven Crown (approved, implementation follows v0.12)

Approved by the owner with default decisions D1 to D10. See [docs/tad-v13-raven-crown.md](tad-v13-raven-crown.md) (epic #541): illustrated theme, exact movement frame, 3x3 settlement art, fixed selection ribbon with six troop slots and vertical Heroes and Cities carousels. It changes presentation only and starts after v0.12 ships.

## Public kingdom intelligence (#753, #754)

All seats may know every kingdom's identity, exact controlled city count (including occupied cities), living hero count (including each merged hero), how many Crown relics it carries and obelisks it has found, and whether it has fallen. No total identifies a position or army. After casualty recovery, the first loss of both totals records the day and, when attributable, the opposing kingdom. Mutual destruction names no victor. Earlier saves without a known date show only fallen status. Public proclamations persist independently of private battle playback.

## Daily receipts (#752)

Treasury itemizes the actual credit, including the stipend only when settlement income is positive, equipped income sources by bearer and any rounding or difficulty adjustment. Journal names are frozen at payment. Cities lists completed buildings only.

### Tip of the day (#889)

Each daily report shows one short tip, after urgent news, battles and heroes and before the treasury. Day 1 has no news, so a new campaign opens with its tip alone. The day and the map decide the tip: five opening tips in order, then the general ones in turn. Tips name only what the map has and read their numbers from the rules. They are presentation: not in saves, not in the Journal, and unknown to computer players. Hide tips on the card, or Tips in Settings, turns them off on this device; day 1 then opens on the map. The tutorials show none.

### Rumors (#899)

Before the tip, the daily report tells what changed in the other kingdoms since the player ended their last turn: Crown relics, cities, heroes and obelisks gained or lost, such as "The Blue Kingdom has taken its third city." Rumors compare only the public totals of the World screen, so they give no position, army or treasury. The totals are remembered in the save for each human player when their turn ends; older saves have their first rumors a day later. A day without changes has no rumors, and a fallen kingdom is proclaimed instead. They are not in the Journal, and unknown to computer players. Hide rumors on the card, or Rumors in Settings, turns them off on this device, independently of the tips. The tutorials show none.

## Roadside Watchtowers (#755)

New campaigns outside the tutorial place towers on spurs off frontier roads. Islands have short causeways, mountain pockets a single opening. Only flying armies, and armies with a Master of the Wild (section 10.3), can enter across the surrounding barrier. Both variants have the same rules. Older saves retain their original maps and their empty towers.

In a new campaign a neutral guard holds every tower (#775): Spearmen, or Spearmen with 2, 4 or 6 Archers, filling 20 leadership. The seed sets one guard for the whole map, so no seat has an easier tower. A guarded tower is entered only by winning an ordinary battle, which is rewarded like any neutral fight. Surviving guards stay with their losses and never recover; a beaten guard never returns. The guard watches for no kingdom and sends no reports.

A first visit per kingdom surveys terrain in a square of radius 4 on Extra Small or 7 elsewhere. This does not grant persistent vision or discover buried relics. While an army stands on a tower it sees 2 squares farther than its own scouting range (#775). A visiting hero may transfer multiple stacks up to 20 leadership or post a single Dragon. Local transfers preserve origin, fatigue and leadership. The transfer screen opens when a hero arrives, by walking or by winning the tower, once per visit. The last withdrawal returns a tower to neutral. A staffed watch grants radius 3 sight until withdrawn, defeated or eliminated. No income, production, interception zone, survival or victory credit.

Road transit generates a private dated report per observed hostile army between the owner's turns. Only the last observed square, direction when both steps were seen, kingdom and rough force description survive. Mixed troops have no single type. Reports survive losing the tower. A tower grants +1 flat defense to a defending field army or garrison, adding 0.05 to the durability factor without siege bonuses or permanent Army Power. Visiting armies defend first. A surviving garrison requires an explicit separate attack. Fights against a kingdom's garrison award no gold or XP. A victor must leave troops to maintain the watch.

Computer players may survey nearby empty towers and post spare infantry. Hard can assign a second soldier from a larger stack and assault a nearby favorable watch or neutral guard after higher-value emergency orders. Other difficulties can bypass an enemy watch. All decisions use ordinary commands and observed intelligence.

## v0.16 campaign saves (#830)

This device has one autosave and three manual slots, shared by all campaigns. Starting a new campaign creates its first autosave. End Turn stores the incoming human turn after the computer seats have played, or the final campaign outcome. In Hot Seat, commit before showing the next human's private handoff. A canceled or blocked End Turn never advances the autosave, and an autosave never writes to a slot. Tutorials stay isolated. The single save of earlier versions is Slot 1.

Saving asks for a slot, and a filled slot asks before it is replaced. A new campaign starts without a question and takes over the autosave; the slots stay as they are (owner, 2026-12-30, #920). Loading a save offers no slots: when progress would be lost, it asks once whether to go on, yes or no (owner, 2026-12-29, #910).

Continue Game and Load Campaign always list the autosave and the three slots, with the campaign identity, map, week, day, active kingdom and time of each, or that it is empty or cannot be read. Shared games always resume behind the handoff curtain. Preserve the pending report until acknowledged. Ask before restoring over unsaved progress. Confirm web persistence against the browser's committed copy. A damaged slot may recover its previous verified generation. Keep earlier compatible campaigns available.
