# Warlords of the Last Crown
## TAD v0.6 — Consolidated Game Design Document

- **Status:** Working game design
- **Short name:** WTLC
- **Tagline:** Many kingdoms. One throne.
- **Genre:** Turn-based fantasy strategy
- **Target platforms:** iPhone, iPad, desktop
- **Initial implementation:** Two-player local hot-seat multiplayer
- **Supersedes:** TAD v0.5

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
| v0.6 | Adds scouting-based attack predictions, authoritative reachability visualization and a Continue-only Guided Tutorial with shared regression validation; existing gameplay decisions carry forward. |

---

# 1. Game vision

Warlords of the Last Crown is a turn-based fantasy strategy game inspired by:

- Warlords and Warlords II.
- King's Bounty.
- Heroes of Might and Magic.

Players control competing kingdoms, explore the world, develop settlements, recruit heroes and armies, discover artifacts and compete for military or artifact victory.

The game should provide strategic depth without unnecessary micromanagement and remain realistic for an individual developer to implement.

See [LORE.md](LORE.md) for the official legend and mythology, and [PRESENTATION.md](PRESENTATION.md) for the planned screens and player-facing copy.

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

Pending recruitment at a captured settlement is canceled.

Fallen heroes do not prevent faction elimination.

## 2.2 Victory of the Crown (ultimate artifact victory)

One living hero must carry every Crown Relic required by the scenario. Relics in that hero's equipment and backpack count. Ultimate artifacts cannot be destroyed or sold.

The carrying hero must stand on the **Ancient Forge**, the exact tile where the buried Crown Relic was excavated. On that tile, selecting any required Crown Relic carried by that hero offers **Forge the Lost Crown**. Confirming the action awards Victory of the Crown and ends the campaign immediately. Finding, recovering, trading or assembling the relics leaves the campaign in progress until that confirmation.

The interface continuously displays victory progress.

Example:

- Crown Relics: 2 / 3.
- Enemy kingdoms remaining: 1.

The **Awakening of the Crown** is the narrative conclusion shown after artifact victory is awarded. See [The Last Crown](LORE.md#the-last-crown) for the mythology and [Artifact victory](PRESENTATION.md#artifact-victory) for the screen. Victory ends the campaign immediately under the rules above.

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
| Treasure map fragments | 4 | 4 | 4 | 4 |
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
- Eight treasure chests.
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
Section 38 specifies the separate Continue-only Guided Tutorial for later delivery.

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

These targets require hot-seat playtesting.

## 4.4 Standard and Large campaign setup

Before starting the campaign, the person setting it up chooses their faction slot and configures each slot, including rival factions:

- Select a distinct faction color.
- Select Human, Orc or Random for civilization. Resolve Random when the campaign starts. Multiple factions can use the same civilization independently.
- Select a Human or AI controller.
- For an AI controller, select Easy, Normal or Hard.

Save the resolved factions, colors, controllers and AI difficulty with the campaign. All AI levels use the same scouting and battle rules.

| AI difficulty | Provisional behavior | Starting advantages and income |
| --- | --- | --- |
| Easy | Prioritizes exploration and neutral sites. Attacks undefended rival settlements and takes favorable field fights within three tiles of an owned settlement. | Baseline resources and income |
| Normal | Takes favorable fights and pursues visible rivals with the baseline strategy. | Baseline resources and income |
| Hard | Prioritizes visible rivals and takes even as well as favorable fights. | 600 extra starting gold, 12 extra Spearmen in the opening army, and 25% bonus settlement-based income rounded down |

Tune the provisional values through playtests so Hard offers a very difficult campaign for a human player.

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

Each mobile army occupies one tile.

Movement is allowed in eight directions.

- Horizontal or vertical movement: 1 movement point.
- Diagonal movement: 1.5 movement points.
- Terrain modifies the movement cost.
- Ground armies cannot move diagonally between two impassable neighboring tiles.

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

Exact edge-case handling remains subject to implementation design.

## 6.6 Mobile armies

Every player-controlled mobile army must contain at least one living hero.

Heroes may travel without ordinary troops.

Ordinary troops cannot independently travel across the world map.

Stationary neutral armies and city garrisons are exempt.

---

# 7. Movement interface and fog of war

Support:

- Destination-based pathfinding.
- Eight-direction movement dial.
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

Effective scouting uses the existing highest applicable scouting attribute of the attacking army's heroes, including applicable bonuses. Scouting radius continues to determine terrain visibility. Configurable Poor, Basic, Good and Excellent information levels map effective scouting to progressively greater permitted information. Numerical thresholds are provisional and require validation; do not change existing attributes or stacking rules.

Poor uses qualitative strength and broad outcome ranges; Basic provides more informative qualitative assessments and narrower ranges. Good may reveal permitted troop categories and estimated quantities, with casualty estimates by troop type. Excellent provides the most detailed permitted troop information and the narrowest estimates, including casualties by type. Exact disclosure, range widths and prediction accuracy are provisional and must be validated. No level exposes information outside its visibility and disclosure policy, including hidden heroes, equipment, troops or rewards.

## 7.1 Reachable terrain and routes

While a hero-led army is selected, render currently reachable terrain at normal brightness and slightly gray terrain beyond its remaining movement range. Visually distinguish this overlay from fog of war and impassable terrain without disclosing unexplored content. Remove it on deselection. Agent 2 supplies authoritative reachable tiles and routes; Agent 1 renders them. Engine pathfinding must account for remaining movement, terrain and diagonal costs, roads, flying, permanent object footprints and hostile encounters. Encounters terminate or constrain movement according to existing rules; do not imply tiles beyond a known encounter stop are reachable this turn.

Allow destinations beyond this turn's range and show multi-day routes and expected end-of-day positions, clearly conditional on known information and unchanged circumstances. Refresh after movement, combat, transfers, equipment changes and other relevant state changes. Preserve map panning and pinch-to-zoom. Base previews on the acting faction’s known map and encounters. Check authoritative game state at each actual movement step. Hidden obstacles or enemies must not affect the preview until revealed.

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

| Unit | Attack | Defense | HP | Move | Leadership | Gold |
|---|---:|---:|---:|---:|---:|---:|
| Spearman | 1 | 8 | 10 | 8 | 1 | 10 |
| Archer | 4 | 1 | 8 | 8 | 2 | 25 |
| Cavalry | 6 | 5 | 15 | 16 | 4 | 60 |
| Eagle | 8 | 6 | 20 | 20 | 6 | 200 |
| Ballista | 20 | 12 | 40 | 6 | 12 | 375 |
| Dragon | 30 | 25 | 100 | 20 | 20 | 1,000 |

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

Effective scouting also determines attack-preview information levels as specified in section 7, without changing the established highest-applicable stacking rule.

## 9.3 Commander versus personal combat bonuses

Proposed v0.3 balancing rule:

- Army attack bonuses apply only to ordinary troops.
- Army defense bonuses apply only to ordinary troops.
- Commander bonuses do not automatically improve personal hero combat statistics.
- Explicit personal combat bonuses may be provided by certain artifacts.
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

Recruitment completes at the beginning of the following faction turn.

New heroes receive full movement when recruitment completes.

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

If the recruitment settlement is captured before completion, cancel recruitment without refund and release the pending hero slot.

The replacement price and cancellation policy remain provisional.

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

Existing troops are not automatically destroyed if involuntary changes reduce leadership capacity.

An overcapacity army cannot recruit or receive additional troops.

Players cannot intentionally create overcapacity armies through recruitment, transfers or separation.

## 9.9 Hero stacking

A combined army can contain a maximum of three heroes.

Ordinary troops form a shared army pool.

| Attribute | Combination |
|---|---|
| Leadership | Sum |
| Army attack bonus | Highest applicable |
| Army defense bonus | Highest applicable |
| Movement bonus | Highest applicable |
| Scouting | Highest applicable |
| Personal combat | Every living hero |
| Identical class abilities | Do not stack |
| Complementary class abilities | May combine |

Heroes retain their individual equipment, experience, class and attributes.

When separating heroes, players redistribute ordinary troops while respecting leadership, terrain, occupancy and movement restrictions.

---

# 10. Hero progression

Maximum hero level: 20.

Cumulative XP required for level L:

XP = 50 × L × (L − 1)

| Level | Required XP |
|---:|---:|
| 1 | 0 |
| 2 | 100 |
| 3 | 300 |
| 4 | 600 |
| 5 | 1,000 |
| 10 | 4,500 |
| 15 | 10,500 |
| 20 | 19,000 |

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

Base personal attack, defense and HP do not automatically increase with levels.

## 10.1 Warlord milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Warlord | Starting class |
| 5 | Captain | +15% leadership |
| 10 | General | +15% army attack |
| 15 | Field Marshal | +25% army attack against settlements |
| 20 | Supreme Commander | +30% additional leadership |

## 10.2 Warden milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Warden | Starting class |
| 5 | Guardian | +15% army defense |
| 10 | Sentinel | +15% leadership |
| 15 | Protector | +30% army defense in settlements |
| 20 | Grand Guardian | Saves one ordinary troop per five lost in a victorious battle |

After a victory, if a Grand Guardian survives in the winning force, count the winning side's ordinary troop losses together in the normal casualty order. Save every fifth casualty. If several Grand Guardians survive, apply the recovery once.

## 10.3 Ranger milestones

| Level | Title | Ability |
|---:|---|---|
| 1 | Ranger | Starting class |
| 5 | Pathfinder | No forest movement penalty |
| 10 | Explorer | +2 scouting and +1 movement |
| 15 | Trailblazer | No hills, snow or swamp movement penalties |
| 20 | Master of the Wild | +3 additional movement |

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

Resurrection on mountains or water requires a valid flying army.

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

## 12.5 Attack confirmation and prediction

Selecting a known hostile player army, neutral army, guardian or hostile settlement opens an attack confirmation before a voluntary attack. Show friendly composition, information permitted by scouting, estimated victory likelihood, casualties and hero survival likelihood, and protected rewards when known and applicable. Warn before a plotted route reaches a known guarded location or another existing encounter stop. If movement reveals a previously unknown blocker, stop and offer the normal legal actions for that encounter. Canceling confirmation consumes no movement and changes no game state. Opponent-initiated battles resolve without this confirmation.

Generate estimates with isolated simulations using the existing combat engine, starting provisionally at approximately 200 simulations subject to performance validation. Simulations use independent randomness and isolated state: they never mutate campaign state, advance campaign randomness or disclose hidden information. In particular, use plausible inputs consistent with permitted observations rather than leaking actual hidden compositions through estimates. Estimates are probabilistic, never guarantees; display uncertainty appropriate to scouting level. Refresh or invalidate the confirmation and prediction when relevant circumstances change before combat, and revalidate the command against current authoritative state. Preserve the save/reload determinism of actual combat.

## 12.6 Combat presentation

Display:

- Opposing armies.
- Troop quantities.
- Casualties.
- Damage inflicted.
- Hero survival.
- Remaining army strength.
- Current exposed troop tier.

Support cinematic, normal, fast and instant combat playback.

Provide an estimated difficulty assessment based on available scouting information.

Random combat outcomes must remain deterministic across save and reload.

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
| Cavalry | 40 |
| Eagle | 60 |
| Ballista | 120 |
| Dragon | 200 |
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

The starting capital has a garrison capacity of 30 leadership points.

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
| 12 Spearmen + 2 Cavalry | 20 |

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
| Market | 400 | 2 | None | +50 income/day |
| Town Hall | 600 | 3 | None | +75 income/day, +10 garrison |
| City Hall | 800 | 3 | Town Hall | +75 additional income/day, +20 additional garrison |
| City Walls | 450 | 2 | None | +20 garrison, +5 effective defense |

The Archery Range requires an existing completed Barracks.

City Hall replaces Town Hall and satisfies Town Hall prerequisites.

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

Maximum ordinary garrison capacity: 80.

| Development | Capacity |
|---|---:|
| Undeveloped hamlet | 20 |
| Starting capital | 30 |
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
- Transfer troops among friendly heroes.

Transfers are free but must respect leadership, garrison and movement restrictions.

Players are responsible for defending their settlements.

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

No separate siege combat engine.

City Walls add +5 to effective defense of all defending combatants.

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
| Pending hero recruitment | Canceled |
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
| Market | 400 | 50 | 8 |
| Town Hall | 600 | 75 | 8 |
| City Hall upgrade | 800 | 75 | 11 |

Construction time extends the actual investment payback period.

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
| Cavalry | 4 | 16 |
| Eagles | 2 | 12 |
| Ballistas | 1 | 12 |
| **Total** | **31** | **72** |

Compare available army capacities:

| Military container | Leadership |
|---|---:|
| Starting Ranger | 50 |
| Starting Warlord | 60 |
| Starting Warden | 60 |
| Fully developed city garrison | 80 |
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

Guardians must be defeated before recruitment becomes available.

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
- Ultimate artifacts, collectively called **Crown Relics**. See the [named relics](LORE.md#crown-relics) for their narrative identities.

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
| Armor of the Immortal | Armor | +4 personal hero defense |
| Boots of the Windwalker | Boots | +2 movement points |
| Amulet of the Ancients | Amulet | +2 scouting range |

## 22.2 Automatic equipment

Automatically equip an artifact when:

- Its corresponding slot is empty.
- An ultimate artifact replaces a lesser artifact.

Move replaced artifacts to the backpack.

Do not automatically replace lesser artifacts with other lesser artifacts or ultimate artifacts with lesser artifacts.

Manual equipment changes are permitted outside combat.

## 22.3 Artifact transfers and preservation

Friendly stacked heroes can exchange artifacts without gold or movement cost.

Artifacts never permanently disappear from the campaign.

When heroes die:

- Victorious friendly heroes recover their artifacts.
- Victorious enemy heroes recover their artifacts.
- If no eligible victorious hero exists, artifacts remain in a bag on the battle tile.

Artifact bags and fallen hero markers are independent.

Resurrection does not restore lost artifacts.

Artifacts stranded above water or mountains require a valid flying army for recovery.

---

# 23. Buried ultimate artifact

Each map contains exactly one buried ultimate artifact.

The artifact is buried at the Ancient Forge, on an accessible terrain tile without a visible forge marker before successful excavation.

Four discovery locations reveal treasure map fragments.

Knowledge is shared across the faction and survives hero death.

Collecting all fragments reveals the exact excavation location.

A hero may attempt excavation without all fragments.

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
- Three medium chests.
- One large chest.

Total potential gold: 1,700.

## 24.2 Permanent improvement locations

Examples:

- Warrior's Academy.
- Fortress of Knowledge.
- Ancient Monument.
- Ranger's Lodge.
- Fountain of Endurance.
- Library.

Each hero can benefit from a particular permanent improvement location only once.

Eligibility uses persistent hero identity.

Death and resurrection do not reset eligibility.

## 24.3 Exploration experience

| Achievement | XP |
|---|---:|
| First discovery of a treasure map fragment by faction | 100 |
| First recovery of a particular ultimate artifact by faction | 300 |
| First capture of a particular settlement by faction | 200 |
| Library visit | 200 |

One-time faction rewards cannot be repeated through city exchanges, artifact transfers or revisiting locations.

Combined armies share XP unless a reward specifically targets an individual hero.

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
- Hero recruitment completed.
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

Players should be able to manage recruitment and transfers from a compact interface.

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
- Treasure map fragments discovered.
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
5. Complete pending hero recruitment.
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
| 12 Spearmen + 2 Cavalry | 2.54 | 15.52 |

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
- Victory conditions.

Persistent game state must support save and resume.

Randomness must be deterministic.

Agent 2 owns authoritative rules, reachability, prediction and headless scenario execution. Agent 1 owns Godot presentation and interface validation. Share gameplay commands and scenario data across both; do not implement parallel tutorial rules or a second combat engine.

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
- Pending construction and hero recruitment are resolved correctly.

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
- Pending construction and recruitment complete exactly once.
- The uncovered Ancient Forge, its tile, relic ownership and the campaign outcome survive save and reload.

## 33.8 Campaign setup and Crown victory

- Standard and Large support manual and random civilization selection, distinct faction colors, mixed Human and AI controllers, and Easy, Normal and Hard per AI faction. Resolved choices survive save and reload.
- Hard AI starts with more gold than Normal and adopts a very aggressive strategy. Playtests measure the effect of its configurable advantages.
- Recovering the buried Crown Relic uncovers the forge on the excavation tile. Collection across multiple heroes, assembly away from the forge, and canceling the confirmation leave the campaign in progress.
- At the forge, a living hero carrying all required relics in equipment or backpack can confirm forging and win. Check this with three, five and seven required relics.

---

## 33.9 Prediction, reachability and tutorial regression

- Verify predictions use isolated combat simulations, independent randomness and permitted knowledge; repeated previews and cancellation leave serialized state, movement and subsequent actual combat unchanged. Test every scouting level, hidden-information boundaries, changed circumstances and performance on target devices.
- Compare reachable tiles and routes with authoritative pathfinding across terrain, diagonals, roads, flying, footprints and encounters; test invalidation, fog privacy and multi-day stops.
- Execute the complete shared tutorial scenario and action sequence headlessly through real commands, asserting each expected state transition and both applicable victory-condition demonstrations. Exercise the same data through Godot and verify camera positioning, highlights, pointer animation, displayed results, Continue gating and mobile usability. Browser emulation and physical iPhone/iPad validation are separate evidence.
- Verify restart, skip and exit, deterministic replay and isolation from normal campaign saves.
- Compare two states with identical player observations. Changing an undiscovered blocker must leave route and reachability previews unchanged. With the same preview random seed, changing an unknown defender, equipment or reward must leave the visible attack confirmation unchanged. Actual actions still use authoritative state, and previews may change once the player learns the difference.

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

TAD v0.6 delivery follows separately owned, independently testable issues: engine reachability and prediction precede their Godot interfaces; the shared tutorial scenario and headless runner precede its Godot guided presentation and end-to-end validation. Existing tutorial playtest work remains tracked separately. TAD version numbers are independent of POC milestone numbers.

The basic centralized recruitment and settlement overview should be included with POC 0.3.

Advanced sorting, filters and notifications may be added incrementally.

AI uses the shared gameplay actions and rules. Standard and Large difficulty settings configure AI behavior and advantages as specified in section 4.4.

Do not select the final technology stack until separately requested.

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
| Attack previews | Known voluntary attacks require scouting-limited confirmation. Opponent-initiated battles resolve directly |
| Reachability | Engine-authoritative movement overlay and conditional multi-day routes |
| Guided Tutorial | Separate deterministic Continue-only mode using actual commands and shared scenario data |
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
| Maximum developed garrison | Eighty leadership |
| Fully developed city income | 275 gold/day |
| Full regular troop recruitment cost | 1,375 gold/five days |

## 36.3 Remaining provisional decisions

### 36.3.1 Approved working baselines

- Extra Small starts with the same hero class for both factions and a configurable first player. The shipped fixture uses a Warlord in each faction.
- Small starts with the four neutral-hamlet defender configurations in section 31.2. Use game-engine results to tune them if equivalent positions prove materially different.
- Simultaneous elimination ends in a draw under section 2.3. Grand Guardian casualty recovery follows section 10.2.
- Standard and Large faction setup and AI difficulty follow section 4.4. Victory of the Crown requires assembly and confirmation at the Ancient Forge under section 2.2.

### 36.3.2 Decisions still provisional

- Scouting-level numerical thresholds and disclosure details, prediction range widths and accuracy, and approximately 200 simulation runs are provisional; validate privacy, usefulness and target-device performance.
- Guided Tutorial pacing and the 5–8 minute target are provisional pending observed first-time players and physical-device validation.
- Exact starting hero assignment policy for later scenarios.
- AI difficulty tuning, including Hard starting gold and the type and size of additional Hard advantages.
- Playtest the provisional bonuses for the additional Standard and Large Crown Relics in section 22.1.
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

These are working defaults, not immutable gameplay requirements.

---

# 37. Extra Small acceptance and campaign progression

The original delivery gate is one complete playable Extra Small campaign with two human-controlled factions. Its milestone and hands-on acceptance remain in the [Extra Small POC plan](extra-small-poc.md).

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

The subsequent Small map validates neutral settlement conquest and territorial economic expansion. Optional computer opponents and the practice tutorial have separate checks (§4.1).

The primary objective is to create a game that is simple to understand, difficult to master and encourages players to take just one more turn.

# 38. Guided Tutorial

Provide a separate Guided Tutorial mode from the main menu. It uses a handcrafted deterministic scenario with predefined terrain, heroes, armies, cities, buildings, monsters, rewards and scripted actions. Normal campaign saves and state remain isolated. Restart, skip and exit are supported. This new Continue-only demonstration is distinct from the existing player-driven tutorial; retain that tutorial and its existing acceptance unless the owner separately decides otherwise.

The player only needs to press Continue. For each step, position the camera on the relevant object; highlight the relevant button, tile or control; show an animated pointer or touch indicator; execute the action automatically through the real gameplay command; show the result and a short explanation; then wait for Continue. Demonstrate panning and zooming through the real interface. Automatically choose any required confirmations or decisions as scripted actions, without requiring other player input. Skip and exit are explicit optional controls.

The shared data-driven sequence demonstrates hero selection, movement range, destination pathfinding, camera panning and zooming, treasure collection, neutral monsters and warnings at known guarded encounters, scouting and attack confirmation, automatic combat and casualties, experience and progression, settlement development, recruitment and transfer, automatic navigation between available heroes and cities, ending a faction turn, artifacts, Obelisks, Crown Relics and both victory conditions. Illustrate victory requirements using actual engine state and commands, with deterministic scenario branches or resets if necessary; do not weaken victory rules.

Target 5–8 minutes, provisionally, and validate with first-time players. Agent 2 executes this same scenario and action sequence headlessly and asserts state transitions; Agent 1 executes it through the real Godot interface and validates camera, controls, highlights, animation, results and mobile usability. The tutorial is neither video nor screenshots and introduces no separate gameplay implementation.

**End of TAD v0.6**
