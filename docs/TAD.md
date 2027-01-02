# Warlords of the Last Crown: game design (TAD)

This is the only governing design document. It states the rules **as the game plays them today** (version 1.0.5). Mythology belongs to [LORE.md](LORE.md), screens' wording and art to [PRESENTATION.md](PRESENTATION.md), and engineering contracts to the documents listed in chapter 42. Earlier versions are kept as history in [archive](archive/README.md) and govern nothing.

- **How to change it.** Change the rule here in the same pull request as the game. An owner decision carries its date and issue number. State the rule itself, not what it replaced.
- **Numbers.** Where a table repeats a number of the engine, the engine's constant and this table must agree. Balance numbers stay configurable and change only with evidence or an owner decision.
- **Short name:** WTLC. **Tagline:** Many kingdoms. One throne.

---

# 1. Game vision

A turn-based fantasy strategy game in the spirit of Warlords, King's Bounty and Heroes of Might and Magic. Rival kingdoms explore a world, develop cities, lead heroes and armies, find artifacts, and win by arms or by reforging the Crown. It should be simple to understand and difficult to master, without needless micromanagement.

## 1.1 Design principles

- All combat is automatic. Heroes develop; ordinary troops do not.
- Gold is the only economic resource.
- Heroes are commanders and explorers, not overwhelming fighters.
- Exploration stays relevant throughout the campaign, and players regularly get meaningful rewards.
- Several strategies are viable, and every significant investment has an opportunity cost.
- Rules are transparent and predictable: movement limits, dangers and consequences can be understood before a player commits.
- People and computers use the same rules and actions. Difficulty changes a computer's behavior and the advantages of section 4.4, nothing else.
- Reusable, configurable mechanics come before exceptions. City management stays simple and repeated actions few.
- Art is original or properly licensed, with recorded provenance. Older games are references for clarity and atmosphere only.

## 1.2 Economic principles

- Cities finance ordinary armies; the basic kingdom income helps with heroes and the rest.
- Leadership decides how much military power can be deployed, production how fast losses are replaced.
- The income of a fully developed city about equals the cost of all its regular troops (chapter 19).

---

# 2. Victory

Two victories stand open to every kingdom at the same time. The interface always shows the progress toward both.

## 2.1 Victory of Steel

Eliminate every rival. A kingdom is eliminated when it has neither a city nor a living hero. A kingdom without heroes but with a city can build a Tavern and hire again. Fallen heroes do not keep a kingdom alive.

## 2.2 Victory of the Crown

**Every map but Extra Small.** One living hero must carry every Crown Relic the map requires, worn or in the backpack, and stand on the **Ancient Forge**, the square where the buried relic was dug up. There the player chooses Forge the Lost Crown and confirms; the campaign ends at once. Finding, trading or gathering the relics does not end it.

**Extra Small (#615, #693, #789).** A kingdom forges the Crown when its living heroes *together* hold the Helm of Sovereignty, the Sword of Dominion and the Ring of Abundance, worn or in backpacks, wherever they stand.

- Once the relics are together the player is asked, and only a yes begins the forging. After Not Now the campaign goes on, and Forge Crown stays available while the relics are held.
- **Forging takes a day.** It begins on the kingdom's own turn and wins when its next turn begins, so every rival has one full turn to answer. Losing a relic stops it; it must then be begun again.
- Meanwhile every other kingdom sees the heroes who hold the relics, its day report opens with the warning, and a computer rival treats those heroes as an urgent target under its usual attack rules. A forging in progress is saved.
- A computer kingdom begins as soon as it is its turn and it holds all relics.
- The Crown goes before Steel: a kingdom that holds every relic when its last rival falls wins the Crown, also after an earlier Not Now.

Crown Relics cannot be destroyed or sold.

## 2.3 Draw

If one action eliminates every remaining kingdom, the campaign ends in a draw.

---

# 3. Kingdoms

Every kingdom is Human (#585). Kingdoms are told apart by color, never by people: the name is the color ("Blue Kingdom"), the first city is its capital ("Blue Capital"), and banners carry the color. The colors in seat order are Blue, Orange, Green, Purple, Yellow and Rose.

All kingdoms have the same troops, buildings, prices and heroes. There is no morale, research, diplomacy or trade between kingdoms. A captured city keeps its look.

Campaigns saved with the retired Orc kingdoms, heroes, cities or troops are refused without changing the save or the running game (#869).

---

# 4. Maps and campaign setup

| | Extra Small | Small | Standard | Large | Classic |
|---|---:|---:|---:|---:|---:|
| Squares | 24 × 24 | 40 × 40 | 64 × 64 | 96 × 96 | 80 × 120 |
| Kingdoms | 2 | 2 | 4 | 6 | 6 |
| Neutral cities | 0 | 4 | 12 | 24 | 42 |
| Crown Relics, one of them buried | 3 | 3 | 5 | 7 | 7 |
| Lesser artifacts | 6 | 12 | 20 | 28 | 24 |
| Obelisks | 4 | 4 | 4 | 4 | 4 |
| Treasure chests | 10 | 16 | 20 | 24 | 24 |
| Ancient Tomes | 6 | 8 | 12 | 12 | 12 |
| Places that improve heroes | 4 | 10 | 20 | 30 | 30 |
| Gold piles for each kingdom | 0 | 6 | 18 | 24 | 15 |
| Heroes for each kingdom | 3 | 4 | 6 | 8 | 8 |
| Heroes in one army | 3 | 3 | 3 | 3 | 3 |
| Target length | 15–30 min | 45–90 min | 2–3 h | 3–4 h | 3–4 h |

Extra Small and Classic are drawn by hand and the same in every campaign. Small, Standard and Large are generated, so every campaign gets a new one. A hand-drawn Small map also exists for old saves and tests; New Campaign does not offer it.

## 4.1 New Campaign

One screen (#609, #920): the map, then every kingdom of that map with its color and who plays it.

- **Players.** A tap on a kingdom names the next player: Human, AI Easy, AI Normal, AI Hard. "Humans" has a minus and a plus and seats that many people, the first in their own kingdom and the others spread evenly round the map. "All AI" sets every computer kingdom at once. At least one kingdom must be Human.
- **Defaults** are Blue as Human against Normal. Start Campaign remembers the choices; Back discards them.
- **Order.** Kingdoms move in the order of the list, Blue first.
- **Map choice.** It shows the number of warlords (every kingdom) and neutral cities, then the size. The info button previews where each kingdom starts and the neutral cities; hand-drawn maps also show their land, a generated one does not. The previewed map is the one the campaign uses. When two or more people play, a map with another number of kingdoms spreads them again, as many as it has room for.
- **What the AI levels do** stands below the kingdoms with their effect on the score; an info button explains all levels.
- Starting asks nothing. It replaces the autosave and never touches a slot.
- Every new campaign opens with the story (section 37.2) and then the first turn.

**Hot Seat (#807, #920).** Two or more Human kingdoms share one device. The campaign opens on the pass screen, and each turn between the players ends on it; nothing private shows before the next player is ready. When only one person is left, they play on without pass screens. Shared campaigns have no score and no place in the Hall of Fame.

## 4.2 Rules for every map

- Every city has one gate that faces the road network. Ground routes connect the gates, every site and the burial square. No essential goal is out of reach.
- Every kingdom has the same kinds of sites at comparable distances, measured by travel cost. On generated maps they are the same in every kingdom's part, except that the kind of camp differs on Standard and Large, and that on Large the two middle kingdoms have no obelisk and one lesser artifact fewer in their part.
- Every kingdom has a neutral city within two movement points of its capital's gate, except on Extra Small, which has none. The reinforced starting army can take it on the first day. No rival capital can be reached on the first day.
- There are unguarded rewards near every start; stronger guards stand farther out. No hero starts beside a hostile army. A chest that only names a distant guard is not placed near a starting capital.
- **Open roads (#864).** Heroes with a small army or none can use the roads: no road that joins cities, crossings or open places runs beside hostile guards, nor does the road to a watchtower. On Extra Small and Small no guarded site has a road beside it. On Standard and Large a side road may end at the guarded site it leads to. Armies that only make an offer may stand by a road.
- **Dragon Lairs (#864)** stand on hills at the foot of mountains, never in woods or open plains, at least nine squares from every capital.
- **Open lanes (#909).** On every map but Extra Small, at least 30% of every connected area of 16 or more squares of forest, hills, swamp and snow is grass: lanes to the sites inside, then to the squares farthest from open ground. A lane never hints at the buried relic. The squares around a Dragon Lair stay as they are.
- A saved campaign keeps the map it was started on; nothing regenerates or changes its land.

## 4.3 Extra Small

The shortest map and the default. No neutral cities, ten neutral armies, one Eagle Nest and one Dragon Lair. Each guard of its two visible Crown Relics is 10 Spearmen and 8 Archers. The small chest next to each capital has no guard and opens for the first hero to arrive. Its forging rule is in section 2.2. A typical campaign takes 12 to 20 days, an extended one 20 to 30.

## 4.4 Computer rivals

All levels use the same scouting, estimates, commands and battle rules as a player. They know nothing a player in their place would not know, and keep no memory outside the campaign.

| Level | Behavior | Advantages |
| --- | --- | --- |
| Easy | Explores and visits neutral sites, leaves treasure chests alone, takes gold only by chance and sends nobody far. Takes undefended rival cities and favorable field fights within three squares of an own city. It does not attack a rival's defended city. | None |
| Normal | Takes favorable fights and safe towns. From day 9 established armies scout distant land. | None |
| Hard | Goes for visible rivals, takes even fights as well as favorable ones, and follows the campaign plan below on every map but Extra Small. | 1,500 more starting gold, 12 more Spearmen in the opening army, 24 Spearmen, 36 Archers and 10 Cavalry more in the capital with room for them (#961), and more income from cities: 25% on Extra Small, 75% elsewhere (#730), rounded down |

**Neutral cities (#806)** follow the strongest rival when the campaign is created. Normal adds 8 Spearmen and 4 Archers to each and 16 capacity to every city; Hard adds 20 Spearmen, 8 Archers and 36 capacity. The capacity is added to section 15.1, also after capture.

**Common behavior of Normal and Hard**

- On day one, outside Extra Small, Normal takes a free artifact within reach when no neutral city is in sight; for three days it prefers neutral cities to obelisks. Easy accepts only free offers of neutral armies.
- They make for places, tomes, chests and artifacts they have scouted. An open gold pile within 3 squares of the way is picked up; a guarded one only when the estimate is Favorable.
- They keep 200 gold when they accept a neutral offer. At the hero limit they may spend surplus on garrisons. Easy and Normal like an early Market when safe.
- On larger maps scouting forces need troops worth 16 leadership on Normal, 20 on Hard. A threat at home or a clear chance calls them back. Forces worth 40 may revisit a rival gate they once saw and judge it again on arrival.
- Outside Extra Small fresh armies equip at once, and depleted ones go back to a gate with recruits and may wait there below 16 leadership while no rival is within three squares. Under threat an army at a gate takes over fresh armies beside it and stays.
- A kingdom without a Tavern in any city builds one once it has 800 gold and room for another hero. This holds for every level.
- On day one Hard, on every map but Extra Small, and Normal, when it knows a hostile army, may build an Archery Range and wait for its Archers instead of marching. On Extra Small Normal gives this up only for a goal its hero sees; what only its city sees can wait a day (#922).
- On every map but Extra Small, Hard builds Stables, then City Walls, in an unattended capital and keeps troops worth 24 leadership there after day one (#809). It sends distant expeditions from day 3, returns to an own city that would fill at least a fifth of an army's leadership, and hires no further hero at an unattended, quiet capital until troops worth 16 leadership stand there beyond the 24.
- On Extra Small Hard holds its capital first (#957). Once the Archery Range stands it pays for troops and City Walls before it hires a second hero. From day 4 it wants troops worth 40 leadership at the capital: an army returns while they are missing, and while no rival is in sight within 10 squares of it one that is large enough leaves them there and goes out with at least 45.
- Of several armies at that capital the one with the lowest leadership limit, then the fewest troops, stays (#901). It recruits there, takes what the garrison has beyond the 40, and attacks only a clearly weaker army beside the gate when it can step back the same day. From day 11 it goes out too, if it has troops worth 45, the guard is complete without it and no rival is in sight within 10 squares. While a rival forges the Crown none of this holds and every army is free to stop it.
- From day 4 an army of Hard on Extra Small with troops worth less than 24 goes to a city for more. One that carries a Crown Relic takes no even fight, unless a rival is forging the Crown. A hero who leads less than 70% of the limit takes troop attack or defense before leadership at a new level; on larger maps heroes learn leadership first (#961).
- Watchtowers are in chapter 25.

**The Hard campaign plan (2026-12-29, #908).** On every map but Extra Small, Hard gathers strength before it marches. Threats and clear chances come first; then:

1. Armies collect the unguarded artifacts, tomes, chests, gold, obelisks and places they know within 18 squares of an own city (24 for helpers), cheapest first, beat guards where the estimate is Favorable, and explore the land around their cities.
2. The hero with the highest leadership limit is the champion. Tomes are left to it, it takes experience from chests up to level 8 while at least half its limit is filled, and other heroes join its army while it has room for their troops.
3. Neutral cities near home are taken as soon as the estimate allows. Every city builds and recruits, and armies return for recruits.
4. An army marches with troops worth 60 leadership plus 2 for every day, or 90% of its hero's limit; not only the champion's (#959). It then leaves finds, guards and neutral cities alone unless they lie close: a way counts three times as long as before. It goes to the nearest rival city it has seen, or explores toward the far corners to find one. While it knows a rival city it goes back for recruits that add at least a third to it, a quarter once it is out of sight of the gate. Within 8 squares of a city that is too strong, with no weaker one in sight, it joins an army within 8 squares that has at least as many troops and room for its heroes; otherwise it waits for recruits. The others keep gathering or wait in a city.

**One kingdom against one (#961).** On every map but Extra Small, when the campaign has two kingdoms, Hard builds for war: Barracks, Archery Range, Stables, City Walls and Aerie before Market, Town Hall, Siege Workshop and City Hall.

It also attacks with one army (#965). While it is within 10 squares of an own city and ready to march, the champion's army meets each other army within 20 squares that would add at least a quarter to its troops and that it has room for, unless a rival city it knows is nearer. Until day 14 the champion leaves at once with troops worth 110 leadership: it passes neutral cities, guards and recruits, and goes back for recruits only from a gate that is too strong. Chests, tomes and artifacts within 8 squares of an army count far from home too, and an army ready to march still takes those that cost it less than about half a day.

New Campaign names the advantage of Hard rivals in numbers under the players, and so does its explanation of the levels.

`tests/hard_rival_benchmark.gd` measures the plan. Hard should be very difficult for a person; automated simulations tune it.

## 4.5 Guards

On every map the visible Crown Relics, the places that hire out troops and the Dragon Lairs have guards, and so does a third of the gold piles. Chests, obelisks, lesser artifacts, tomes and places that improve heroes have none of their own; on Extra Small the Academy and the Ranger's Lodge lie within reach of a relic's guards. The buried relic is never guarded. Neutral armies stand in the way without guarding anything.

The engine can also let one group guard several sites, or several groups one site. Today's maps do not use this; older saves may. The rules of guards are in section 24.4.

## 4.6 Classic map

Classic (2026-12-30, #917) is a fixed, hand-drawn map in the manner of the old warlord games: a tall continent with six kingdoms, 42 named neutral cities and uneven land. It is an original work. It must not reproduce the layout, place names, art or text of any published game, and its description must not refer to one.

- Coast, terrain, roads, cities, sites and grass lanes are the same in every campaign. The place of the buried relic (one of six), the gold piles and the extra chests and tomes change with the seed.
- Three kingdoms lie in the west and three in the east. The land is not mirrored, so kingdoms are not equally placed.
- Rival behavior, income and score are those of Large.

---

# 5. Time

One round of all kingdoms is one day, and the first is Day 1. Every kingdom has one turn a day. Income, movement and construction advance at the start of its own turn (chapter 28). A week is five days, which is the length of a production cycle, not an event for all: every military building counts its own days (chapter 16).

---

# 6. Movement

## 6.1 Squares

The map is made of squares, and armies move in eight directions. A straight step costs the terrain's cost, a diagonal step one and a half times that. An army on foot cannot move diagonally between two impassable neighbors. Those on foot enter and leave the road to a watchtower only along its line, never diagonally or from the side. The steps in and out of a gate do not count as blocked by its walls. Movement is stored in quarter points and always shown as remaining / maximum, with decimals.

Armies of one kingdom may share a square (section 33.5). Armies of different kingdoms never do.

## 6.2 Terrain

| Terrain | On foot | Flying |
|---|---:|---:|
| Grassland | 1 | 1 |
| Road, bridge, road to a watchtower | 0.5 | 1 |
| Forest, hills, snow | 2 | 1 |
| Swamp | 3 | 1 |
| Mountains, water | impassable | 1 |

What looks like grass costs one point; hills have their own ground (#859).

## 6.3 Pace

| Troop | Movement points |
|---|---:|
| Spearmen, Archers | 8 |
| Cavalry | 16 |
| Giant Eagles, Dragons | 20 |
| Ballista Squads | 6 |
| Hero without troops | 12 |

The slowest troop sets the pace of the army; heroes never slow it. Movement bonuses of several heroes do not add up: only the best counts.

## 6.4 Flying

An army flies when it has troops and all of them fly. It crosses mountains, water and rough ground at one point a square and may stop there, where nobody on foot can attack it. City walls stop it: it enters by the gate. It cannot take a guarded reward without beating the guards.

If the last flyer dies above mountains or water, the heroes there are lost; their artifacts and the marks of the fallen stay on the square. No transfer, split or disbanding may leave anyone stranded. A Master of the Wild (section 10.3) takes any army across.

## 6.5 Tiredness

During transfers, heroes and each troop type keep their own remaining movement. Only stacks of the same type share the lower remaining amount when combined. The army can travel only as far as its most limited member. Returning a stack preserves its remaining movement.

- Heroes retain their individual fatigue when joining or parting. Troops of the same type share fatigue within the army. A departing group pays for any step it takes.
- A garrison keeps one state for each kind of troop (#888). When fresh and tired troops of one kind come together there, all are as tired as the tired ones until the next day.
- The game asks before a transfer that costs any troops movement. Troop portraits show remaining MP in individual lanes. Tap twice for details. The Recruit tab says so before payment when recruits join a tired stack (#896).
- The one exception is a level-up that raises the army's allowance: the added points can be used the same day (chapter 10).

## 6.6 Who can travel

Every army on the map is led by at least one living hero. Heroes may travel alone. Garrisons, tower guards and neutral armies stay where they are.

## 6.7 Routes and encounters

- Routes, ranges and commands follow the same calculation. A route may take several days; the player goes on with it each day. It is recalculated when conditions change.
- A route avoids the reach of enemies the player knows, when another way exists. Otherwise it shows the danger, and the player decides before the fight begins (section 12.6). It never betrays land, armies or sites the player has not seen.
- Every step is checked for encounters. Movement stops at the first one, which is resolved before anything else. An unseen enemy that detects the army forces the battle.
- A refused order costs nothing and says why. Movement once spent is not refunded.

---

# 7. The map and what is seen

## 7.1 Sight

A square is unexplored, explored but out of sight, or in sight. Explored land shows what was last seen there. An army sees as far as its best scouting hero (chapter 9). A tower adds to it (chapter 25).

**Cities (#922).** A city with at least one troop in it, in its garrison or with an army of its owner at the gate, shows its owner every square within 3 squares of any of its walls, diagonals included. An empty city shows only its gate, and a neutral city gives nobody sight. The sight ends when the last troop leaves or the city is lost; the land stays explored.

## 7.2 Neutral and rival armies

A neutral army is drawn as a figure of its highest-ranking living troop: Dragons, Ballista Squad, Giant Eagles, Cavalry, Archers, Spearmen, in that order. One Dragon with 30 Spearmen shows a Dragon. This deliberately tells the leading troop, never the numbers (#613). Neutral armies stand on a gray stone base and carry no banner. Kingdom armies are mounted heroes in their color.

## 7.3 City names

Every city whose gate the kingdom has explored, own, rival or neutral, shows its name centered below its walls, dimmed under fog (#928). The name says nothing about the owner. It lies on the ground: sites, heroes, routes and forecasts are drawn over it, and a tap acts on the square beneath. The letters grow with the zoom, from 11 to 16 CSS pixels on a phone and from about 13 to 20 on a tablet or computer. All names are hidden when a square is smaller than about 24 CSS pixels on a phone, 30 on larger screens.

How the map is used is in chapter 31.

---

# 8. Troops

## 8.1 Statistics

| Troop | Attack | Defense | Health | Move | Leadership | Gold |
|---|---:|---:|---:|---:|---:|---:|
| Spearmen | 1 | 8 | 10 | 8 | 1 | 10 |
| Archers | 4 | 1 | 8 | 8 | 2 | 25 |
| Cavalry | 9 | 5 | 15 | 16 | 3 | 60 |
| Giant Eagles | 12 | 6 | 20 | 20, flying | 4 | 200 |
| Ballista Squads | 26 | 12 | 60 | 6 | 12 | 375 |
| Dragons | 145 | 30 | 320 | 20, flying | 70 | 1,000 |
| Dragons that guard a Lair | 100 | 20 | 250 | – | – | – |

Dragons that guard a Lair are weaker than Dragons in an army (#883). A recruited Dragon has the full values. Army Power and forecasts use the same values.

A troop takes as much room in a garrison as it takes leadership.

## 8.2 Roles

- **Spearmen** are the cheap, durable front line and stay useful throughout.
- **Archers** strike hard for their price and fall quickly once the front line is gone.
- **Cavalry** is fast and balanced.
- **Giant Eagles** offer mobility, not more attack for the gold.
- **Ballista Squads** strike powerfully from behind the others, slowly and at a high leadership cost.
- **Dragons** are rare, durable and fast. They are hired only at a Dragon Lair. A field Dragon takes 70 leadership, so a starting hero must grow first.

## 8.3 What troops do not do

Ordinary troops gain no experience, are not promoted, need no upkeep, have no special abilities and recover full health after a battle they survive. There are no critical hits, dodges, ammunition, troop matchup bonuses or manual combat orders.

---

# 9. Heroes

A hero is one lasting person: name, portrait, class, level, experience, abilities, artifacts, backpack and history. Heroes cannot be dismissed and never change class. A hero is active or fallen.

## 9.1 Values

| | Warlord | Warden | Ranger |
|---|---:|---:|---:|
| Personal attack / defense / health | 10 / 10 / 55 | 10 / 10 / 55 | 10 / 10 / 55 |
| Movement alone | 12 | 12 | 13 |
| Leadership | 60 | 60 | 50 |
| Troop attack | +10% | – | – |
| Troop defense | – | +10% | – |
| Movement bonus | – | – | +1 |
| Scouting | 3 | 3 | 4 |

A new hero fights about as well as ten Spearmen. Personal attack, defense and health do not grow with levels, artifacts, buildings or places.

**Bonuses for troops** never change the hero's own fighting. Of several heroes in one army only the best bonus of each kind counts, but every living hero fights.

## 9.2 Hiring

Heroes are hired in a city with a Tavern that is not occupied.

- All Taverns of a kingdom offer the same two candidates. They change every three days. A hired hero leaves the offer, and the other stays until the next change; neither hiring nor loading rerolls them. Heroes the kingdom already has, active or fallen, are never offered. The first offers show the two classes the starting hero does not have; later ones may repeat.
- One hire a day for each kingdom. The first hero hired beside the starting one costs 500 gold, and each further one 250 more: 500, 750, 1,000, 1,250 and so on (#966). Only active heroes count, so the price falls again when one is lost. A kingdom without a hero pays 500.
- The hero stands in the city at once, at level 1, without troops or artifacts, with full movement, or as tired as the army they join. There must be room at the gate and a free place under the limit of chapter 4.

Every kingdom starts with one Warlord, free of charge.

## 9.3 Leadership

Leadership limits the troops of a hero. It grows by levels, ranks, artifacts and the Warrior's Academy.

**Each hero leads their own troops within their own leadership**, also in an army with others (#888). Heroes do not lend each other leadership. The army's total is only a sum for display.

An army that comes to exceed its limit, for example from an old save, keeps its troops and only cannot receive more. No order may create such an army.

## 9.4 Armies of several heroes

Up to three heroes travel and fight as one army. Its troops are the sum of what they lead. A hero who leaves takes their own troops along. Losses are taken from the heroes in proportion to what each led of that kind, and the troops of a fallen hero pass to the survivors. Experience is shared.

An army with one hero carries that hero's name. A combined army is called "Army N", with the lowest free number of its kingdom; it keeps the number while at least two heroes remain. No custom names.

## 9.5 Hero limit

The number of active heroes is limited by the map (chapter 4), not by the number of cities. Fallen heroes do not count.

## 9.10 What scouting tells

The best scouting value in the army decides how much is known about an enemy.

| Scouting | Tier | Troops | Heroes | Estimates |
|---|---|---|---|---|
| 2 or less, or the enemy lies outside this army's own range | Poor | Total, in bands of 20 | How many | Likely, uncertain, unlikely; no winner is named |
| 3 | Basic | Each kind, in bands of 5 | How many | Broad percentages and losses |
| 4 | Good | Each kind, in bands of 3 | Classes | Narrower, losses by troop |
| 5 or more | Excellent | Exact | Class, level and trained bonuses | Finest, losses by troop |

An enemy hero's artifacts and unpublished values are never told. Nothing on the screen, in a forecast, a route, a refusal or an error may reveal more than this. The same visible situation always gives the same answer.

---

# 10. Levels and ranks

The highest level is 20. Level L needs 35 × L × (L − 1) experience in all (#892).

| Level | 2 | 3 | 4 | 5 | 10 | 15 | 20 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Experience | 70 | 210 | 420 | 700 | 3,150 | 7,350 | 13,300 |

At each level the player chooses one of three different improvements out of these five; the class makes its own more likely, and the offer is saved:

+5 percentage points troop attack · +5 percentage points troop defense · +20 leadership · +1 movement · +1 scouting

The choice works at once. An improvement or rank that raises the army's movement allowance adds the points the same day, so an army with 0 left has 1 after +1; it adds nothing below the army's best bonus. Several levels are chosen one after another. A waiting choice never blocks play and is kept over turns and saves; until then the current values count.

At levels 5, 10, 15 and 20 a hero gains a rank. Heroes seldom pass level 15 in an ordinary campaign. The bonuses of all earned ranks add up.

## 10.1 Warlord

| Level | Rank | Gives |
|---:|---|---|
| 5 | Captain | +15% leadership, +10% troop attack |
| 10 | General | +15% troop attack, +25% more against cities |
| 15 | Field Marshal | +40% leadership, +20% troop attack, +10% troop defense |
| 20 | Supreme Commander | First strike, +30% troop attack, +15% troop defense, +30% leadership |

**First strike:** in the first round of every battle the enemy deals no damage, in attack and in defense. When both sides have a Supreme Commander, neither strikes first. Forecasts include it; Army Power does not.

## 10.2 Warden

| Level | Rank | Gives |
|---:|---|---|
| 5 | Guardian | +15% troop defense, +10% leadership |
| 10 | Sentinel | +30% troop defense in cities; 20% of the troops lost in a victory return |
| 15 | Protector | +40% leadership, +25% troop defense, +10% troop attack |
| 20 | Grand Guardian | Another 30% of the lost troops return, +30% troop defense, +15% troop attack, +30% leadership |

After a victory in which such a Warden survives, the winner's troop losses are counted together in casualty order: at 20% every fifth returns, at 50% every second. Of several such Wardens the best counts, once.

## 10.3 Ranger

| Level | Rank | Gives |
|---:|---|---|
| 5 | Pathfinder | Forest costs no more than grass, +1 movement |
| 10 | Trailblazer | Hills, snow and swamp cost no more than grass |
| 15 | Explorer | +5 movement, +2 scouting |
| 20 | Master of the Wild | The whole army crosses mountains and water, +3 movement, +25% leadership |

An army with a Master of the Wild may step onto, stop on and fight over mountains and water with any troops, at the cost of grassland. Those on foot cannot attack it there. Roads, walls and watchtower approaches keep their rules. The Ranger cannot leave the others there: a split, merge, exchange or disbanding that would strand walking troops is refused. If the Ranger falls in a fight there, the other heroes are lost like those of a flying army that loses its flyers.

---

# 11. Death and return

Heroes fight until their health is gone; there is no retreat. A fallen hero leaves a mark on the square, frees the place under the hero limit and loses their artifacts by section 22.3.

**Bringing a hero back.** A living hero of the same kingdom goes to the mark. It costs 500 gold plus 50 for each level of the fallen hero, needs a free hero place, a place in the army there and no enemy on the square. Over mountains or water only a flying army or a Master of the Wild can do it.

The hero returns at once with full health, level, improvements, abilities, visited places and history, but without troops or lost artifacts. The army that brings them back has no movement left that day.

---

# 12. Battle

Battles are automatic and fought in rounds.

1. Both sides add up the attack of their living troops, raised by the bonus, and the attack of their living heroes.
2. Each side's sum is multiplied by its own luck, between 0.8 and 1.2.
3. Both sums strike at the same time: whoever falls in a round still strikes in it. First strike (section 10.1) is the exception.
4. Damage goes to the first group in the order below; what is left over goes on to the next.
5. The rounds go on until one side or both have nobody left.

## 12.1 Damage

Damage taken = damage dealt ÷ (1 + defense ÷ 20). The defense of troops is raised by the bonus; City Walls and towers then add their fixed points. Wounds last through the battle. Survivors recover fully afterwards.

## 12.2 Who falls first

Spearmen, Archers, Cavalry, Giant Eagles, Dragons, Ballista Squads, then heroes, the weakest first: lower defense, then lower attack, then the older one.

## 12.3 Chance

Luck is the only chance. The outcome cannot be rerolled by saving, looking at forecasts, canceling or changing the playback.

## 12.5 Showing a battle

In chapter 34.

## 12.6 Forecasts and confirming an attack

With an army selected, a tap on an enemy, or on a square next to a known enemy, shows a forecast before anything can start (#503, #562). It covers neutral and rival armies, guarded sites and defended cities.

| Forecast | Color | Estimated chance to win |
|---|---|---|
| Decisive Victory | dark green | 95% or more |
| Likely Victory | light green | 75% or more |
| Close Battle | yellow | 45% or more |
| Likely Defeat | orange | 20% or more |
| Crushing Defeat | red | less |
| Unknown | gray | poor scouting, an enemy only remembered, or no estimate |

- **On the map** a badge with crossed swords and the words stands beside the target, which is outlined in the same color. Crossed swords also mark the square of the route where a battle would begin; the route ends there. No bars and no percentages appear on the map or in the question before an attack.
- **The second tap attacks** when the forecast is a victory or a close battle and contact is possible today. A likely or crushing defeat needs a separate "Attack Anyway". An unknown enemy, an approach of several days, several guards one after another, a step chosen with the dial and a city that must first be reached all ask before the battle. The same holds for walking into a guard's reach.
- An army willing to join shows its forecast too; the second tap opens its offer, which also has Attack once in reach. Merely walking past such an army shows none.
- **An order against a distant enemy** may last several days and is saved. It never ends a turn. It pauses for a new yes when the target, forecast, own army or route changes noticeably.
- The forecast comes from 200 simulated battles with the real rules, using only what the player may know, and never touches the campaign or its luck. Changing the army calculates it anew.
- Surprise battles and defense ask nothing and cannot be left.

---

# 13. Rewards of a battle

**Gold.** A fifth of the price of the troops the loser lost, rounded down, and 50 for each fallen enemy hero. A garrison that wins earns it for its kingdom too. Treasures are separate, and disbanding gives nothing.

**Experience.** 10 for each point of leadership of the defeated troops, and 100 plus 25 per level for each enemy hero:

| Spearmen | Archers | Cavalry | Giant Eagles | Ballista Squads | Dragons |
|---:|---:|---:|---:|---:|---:|
| 10 | 20 | 30 | 40 | 120 | 700 |

It is shared equally among the winning heroes who survive. Fallen heroes and garrisons without a hero get none.

---

# 14. Cities

## 14.1 Village, town, city

A settlement without a Town Hall is a village (hamlet), with a Town Hall a town, with a City Hall a city. Being a capital is independent of this. In this document "city" means any settlement unless the difference matters.

## 14.2 The starting capital

It has a Tavern and Barracks and nothing else, a garrison of 10 Spearmen, and 12 Spearmen ready to be recruited. The starting army is 8 Spearmen and 8 Archers. Its garrison room is 40, so the whole starting army fits (#918). More Archers need an Archery Range.

## 14.3 Neutral cities

They have no buildings, recruits or production. Their guards differ in kind but are comparable in difficulty; the basic ones fill 20 leadership:

20 Spearmen · 16 Spearmen and 2 Archers · 12 Spearmen and 4 Archers · 18 Spearmen and 1 Archer

Stronger rivals add to them (section 4.4). The hero with 20 Spearmen and 8 Archers should win against a basic one in at least 95% of cases without touching the capital's garrison.

## 14.4 Buildings

| Building | Gold | Days | Needs | Gives |
|---|---:|---:|---|---|
| Barracks | 150 | 1 | – | Spearmen |
| Archery Range | 200 | 1 | Barracks | Archers |
| Stables | 350 | 2 | Archery Range | Cavalry |
| Aerie | 650 | 4 | Stables | Giant Eagles |
| Siege Workshop | 900 | 4 | Stables, Town Hall | Ballista Squads |
| Tavern | 400 | 2 | – | Heroes, +10 garrison room |
| Market | 250 | 2 | – | +50 gold a day |
| Town Hall | 450 | 3 | – | +75 gold a day, +10 garrison room; +100 experience for each hero once |
| City Hall | 600 | 3 | Town Hall | Another +75 gold a day and +20 room; another +100 experience for each hero once |
| City Walls | 450 | 2 | – | +20 garrison room; in defense +5 defense for everyone, +30% troop attack and +30% troop defense (chapter 18) |

City Hall takes the place of the Town Hall.

**Experience from halls (2026-12-30, #933; 2027-01-02, #966).** A finished Town Hall gives each hero of the city's own kingdom 100 experience on arriving at the gate, once per city for life, also after death and return. A City Hall gives another 100 in the same way. It includes the Town Hall, so a hero who has had neither there gets 200 at once. Every hero of the army who has not had it there gets the full amount, without a question, and a card names the city, the bonus and the heroes. Heroes standing at the gate when the hall is finished get it then. A captured hall pays its new owner at once, besides the experience for the capture, but no hero twice for the same city. A hero hired in the city gets nothing at hiring, only on a later arrival. The same holds for computer rivals. Halls in older saves pay on the next arrival, but a hero who has already had the experience of a City Hall there gets nothing more.

## 14.5 Building

One project at a time in each city, and no queue; different cities build at the same time. The gold is paid at the start. A building of two days begun on Day 3 stands at the start of Day 5 and works at once; a military building brings its first full batch. A city can be told to build from anywhere. There is no demolition, upkeep or speeding up.

## 14.6 Specializing

Players need not build everything everywhere. A city can serve income, infantry, cavalry, flyers, defense or heroes; all feed the same treasury.

## 14.7 Walls and gate

Every settlement fills 3 × 3 squares with one gate in the middle of a side. The other eight squares stop everybody, flyers included. An army enters and leaves by the three squares outside the gate, diagonals included. A route ends in a gate; it is no way through. Only an army on the gate visits the city. Every visible part of a city stands for the whole city when tapped.

---

# 15. Garrisons

## 15.1 Room

| Part | Room |
|---|---:|
| Any settlement | 20 |
| Tavern | +10 |
| Town Hall, or City Hall instead | +10, or +30 |
| City Walls | +20 |
| Starting capital | +10 |
| Neutral cities and capitals against Normal / Hard rivals (section 4.4) | +16 / +36 |

So a fully built city holds 80, a starting capital 90 (216 for a Hard rival, whose extra room in 4.4 stays with the city), before the last line.

## 15.2 Garrison and visitors

The garrison and the visiting army are separate. Up to three heroes can visit as one army; several armies may share the gate. Troops move freely between garrison and visitor within leadership, room and section 6.5. Everyone in the city defends it. No garrison is required: a player may leave a city empty, and is warned.

How troops are moved is in chapters 32 and 33.

## 15.3 Disbanding

Troops can be disbanded on the hero screen: a question with the number, then a confirmation. They are gone for good, without gold, experience or recruits in return. The game never disbands troops by itself.

---

# 16. Recruiting

## 16.1 Recruits

Military buildings bring recruits, who wait in the city until they are paid for. Waiting recruits do not fight, take no room and lead to no cost.

| Troop | Building | Gold each | A batch | Every | At most waiting |
|---|---|---:|---:|---:|---:|
| Spearmen | Barracks | 10 | 16 | 5 days | 32 |
| Archers | Archery Range | 25 | 8 | 5 days | 16 |
| Cavalry | Stables | 60 | 4 | 5 days | 8 |
| Giant Eagles | Aerie | 200 | 2 | 5 days | 4 |
| Ballista Squads | Siege Workshop | 375 | 1 | 5 days | 2 |
| Dragons | Dragon Lair only | 1,000 | 1 | 10 days | 1 |

## 16.2 Cycles

Each building counts for itself. A finished building brings one full batch at once and the next five days later. Buying does not change the count, and a full store does not stop it; what does not fit is lost. The starting Barracks begin with 12 Spearmen and bring the next batch on Day 6, then every five days.

## 16.3 One purchase for hero and garrison (#694)

In a city, **recruits join the visiting hero first, up to the leadership limit, and the rest join the garrison.** It is one purchase; there is no destination to choose.

- The hero takes the strongest troops first: Ballista, Eagles, Cavalry, Archers, Spearmen. Only whole troops join; smaller ones may fill what a larger one leaves. When gold is short, the hero is filled first.
- A side that is full, or over its limit, gets nothing; the other still does. Without a hero in the city everything joins the garrison.
- With several armies in the city the selected one is served, or else the first. In a merged army each hero receives within their own leadership.
- Everything is bought or nothing. The price and the split are checked again when the order is given.
- Recruits never travel: a city supplies only who stands in it. A garrison can be recruited from anywhere.

---

# 17. The start

400 gold, one hero with 8 Spearmen and 8 Archers, a capital as in section 14.2, and 200 gold a day from Day 2. Hard rivals start with more (section 4.4).

On the first day a player can buy all 12 Spearmen for 120 gold and take the 10 of the garrison along:

| | Spearmen | Archers | Left in the city | Leadership |
|---|---:|---:|---:|---:|
| Starting army | 8 | 8 | 10 | 24 |
| With all recruits | 20 | 8 | 10 | 36 |
| With the garrison | 18 | 8 | 0 | 34 |
| With both | 30 | 8 | 0 | 46 |

Every class can lead all four. Emptying the capital is a legal, risky choice.

---

# 18. Defense and conquest

A battle for a city is an ordinary battle at its gate.

**City Walls (2026-12-30, #926)** help everyone who defends the city, garrison and visiting army alike: **+5 defense** for every defender, heroes included, and **+30 percentage points of troop attack and +30 of troop defense** for the troops.

- The percentages add to the leading hero's bonuses: a hero with +20% attack gives +50% behind walls. A garrison without a hero has them too.
- A hero's personal attack and defense get no percentage. The fixed +5 is not multiplied.
- They count only when the city is attacked, never when an army attacks from it.
- Battle, forecast and settlement defense strength use the same values, and the report names them with the City Walls. Walls in older saves have the bonus; older reports show what they recorded.

Walls do not strike and have no health of their own.

When all defenders have fallen and an attacking hero lives, the city changes hands at once. An undefended city falls without a battle. If both sides fall, it stays with its owner. With several defending armies each attack fights one; nothing is captured while another stands.

## 18.1 What a capture does

Finished buildings and the city's look stay. A building in progress is lost, the recruits waiting there are gone, and the defeated garrison is removed. The treasury of the former owner is not touched.

## 18.2 Occupation

A captured city skips one turn of income and production: captured on Day 3, nothing on Day 4, normal again on Day 5. Until then it can be entered, garrisoned and defended, but not used to recruit, hire or build, and the interface says when that resumes. Nothing is paid later. Another capture starts the time again.

## 18.3 Production after a capture

The count of each military building stands still during the occupation and then goes on. A Barracks with two days left on Day 3 has two on Day 4, one on Day 5 and brings 16 Spearmen on Day 6. A capture never brings a first batch.

---

# 19. Economy

There is no upkeep and no tax. Gold belongs to the kingdom.

| Source | Gold a day |
|---|---:|
| Kingdom, while at least one city pays | 125 |
| Each city that is not occupied | 75 |
| Market | +50 |
| Town Hall / City Hall instead | +75 / +150 |
| Merchant Ring, worn | +25 |
| Ring of Abundance, worn | +50 |

Income is paid once, at the start of the kingdom's turn. A kingdom without a paying city keeps its gold and still gets what artifacts, exploration and battles bring.

**A fully developed city pays for its own troops:** 275 a day is 1,375 in five days, and a batch of every troop costs 160 + 200 + 240 + 400 + 375 = 1,375. When a price, a batch or an income changes, keep this balance. Dragons are outside it.

| City | Gold in 5 days | Its troops cost | Left |
|---|---:|---:|---:|
| Village | 375 | 0 | 375 |
| Village with Barracks and Range | 375 | 360 | 15 |
| City with Market, no military | 1,375 | 0 | 1,375 |
| The same with Barracks, Range and Stables | 1,375 | 600 | 775 |
| Everything built | 1,375 | 1,375 | 0 |

A Market has paid for itself 6 days after it was ordered, a Town Hall after 8, a City Hall after 10.

---

# 20. Production and leadership

A cycle of a fully developed city brings troops worth 64 leadership (16 + 16 + 12 + 8 + 12): more than a new hero can lead, less than the city can hold. This is intended. Players grow leadership, hire heroes, keep several armies and choose their troops. Limits do not rise merely because more troops are waiting.

---

# 21. Neutral places that hire out troops

| Place | Troops for hire | Guards |
|---|---|---|
| Mercenary Camp, Forest Encampment | Spearmen, Archers, Cavalry | 36 Spearmen, 18 Archers, 9 Cavalry (99 leadership) |
| Eagle Nest, Eagle Roost | Giant Eagles | 16 Giant Eagles |
| Dragon Lair | One Dragon | 3 Dragons with the values of a Lair guard (section 8.1) |

- These places belong to nobody. Once the guards are beaten, the place is open to every kingdom for good. Guards who fall do not come back: after a lost attack the next army meets only the survivors, at full health. Guards never surrender or join.
- Prices, batches and limits are those of chapter 16. All kingdoms share the recruits. The count goes on once a day, not once for each kingdom.
- Only a hero who stands there can recruit, within their leadership; there is no garrison. After winning such a place the offer to recruit opens at once.
- **The camp guards of 1.0.0 (2026-12-30, #930)** are half as many again as before. With Spearmen, Archers and Cavalry it takes about 105 to 110 leadership to win; one Dragon or 25 Giant Eagles win about nine times out of ten. What is for hire did not change. Existing saves keep their guards.

**Armies that offer to join** do so free or for the price of their troops, if the hero can lead them. They do not attack. The player may accept, leave them or attack them.

---

# 22. Artifacts

Seven slots: weapon, shield, helmet, armor, boots, ring, amulet. Everything else is carried in a backpack without limit. Only worn artifacts work. No artifact changes a hero's personal attack, defense or health (#539).

## 22.1 The artifacts

| Crown Relic | Slot | Worn |
|---|---|---|
| Helm of Sovereignty | Helmet | +10 leadership |
| Sword of Dominion | Weapon | +20% troop attack |
| Ring of Abundance | Ring | +50 gold a day |
| Shield of Eternity | Shield | +15% troop defense |
| Armor of the Immortal | Armor | +10% troop defense |
| Boots of the Windwalker | Boots | +2 movement |
| Amulet of the Ancients | Amulet | +2 scouting |

| Lesser artifact | Slot | Worn |
|---|---|---|
| Iron Helm | Helmet | +3% troop defense |
| Steel Blade | Weapon | +5% troop attack |
| Guard Shield | Shield | +5% troop defense |
| Marching Boots | Boots | +1 movement |
| Scout Amulet | Amulet | +1 scouting |
| Merchant Ring | Ring | +25 gold a day |

Extra Small and Small use the Helm, Sword and Ring; Standard adds the Shield of Eternity and the Boots of the Windwalker, Large and Classic all seven.

## 22.2 Finding and wearing

A hero who reaches an artifact is asked to take it. It is put on by itself when its slot is free, or when it is at least as good in everything and better in something than the one worn, which then goes to the backpack; otherwise it goes to the backpack. Rarity does not count. Artifacts won in battle go to the backpack without changing what is worn.

## 22.3 Exchange and loss

- Heroes of one army, or of two armies in contact, exchange artifacts without gold or movement.
- **Leadership comes first.** An artifact stays where it is when taking it away would leave the troops without a leader; the refusal says how much leadership must be freed. Troops are never moved or lost for it.
- Artifacts never vanish. When a hero falls, the winner's heroes get them: the first surviving hero, in the backpack. Automatic pickup stops at 12 backpack items; the rest lies on the winner's square and can be collected by hand, without a limit. Without a winning hero they lie on the square of the battle. An own army still on a shared square picks up what its fallen companions leave.
- What lies above water or mountains needs a flying army or a Master of the Wild.

---

# 23. Obelisks and the buried relic

One Crown Relic of every map is buried under open ground, without a mark.

- **Four obelisks** stand on every map. Each one a kingdom visits shows part of the way; all four show the square. The knowledge belongs to the kingdom and outlives its heroes. Should an obelisk have guards, it counts only after they are beaten.
- A visited obelisk is gray with a green tick, in sight and under fog; an unvisited one is in full color in sight and plain gray under fog. Each kingdom sees only its own visits. The player never reads the word "fragment" (2026-12-30, #929).
- **Burial Site (#883, #897).** Once the square is known and until the relic is dug up, a button, a tap on any visited obelisk and the Crown Relics window fly the map there. The site has a mark of its own, also in undiscovered land. It uncovers nothing. A second tap on the same obelisk, or the first when an own army stands there, acts on the obelisk as usual.
- **Digging** needs an army that has not moved that day, on ground that can be walked. It takes the whole day; at the start of the next turn the relic is found or nothing is. Anyone may dig anywhere, also without the obelisks. If the digging hero falls first, the relic stays buried. A hero who reaches the known square too late in the day is asked whether to stop there.
- On every map but Extra Small the find uncovers the **Ancient Forge** on that square. It stays there for good and serves any kingdom that meets section 2.2.

---

# 24. Exploration

## 24.1 Treasure chests

The hero chooses gold for the kingdom or experience.

| Chest | Gold | Experience | On Extra Small |
|---|---:|---:|---:|
| Small | 150 | 100 | 4 |
| Medium | 250 | 200 | 5 |
| Large | 350 | 300 | 1 |

Other maps have only medium chests. A chest that others guard, which only older saves have, stays locked while they live and says who guards it and where.

## 24.2 Places that improve heroes

| Place | Gives, once to each hero |
|---|---|
| Warrior's Academy | +10 leadership |
| Ranger's Lodge | +1 scouting |
| Fountain of Endurance | +5 percentage points troop defense |
| Library | 200 experience |
| Raven Shrine | 100 experience |

- Whoever arrives benefits at once and without a question: every hero of the army who has not been there (#892). A card names the place, the bonus and the heroes. A hero who joins an army already standing there uses Visit. Death and return do not renew a visit.
- Extra Small has one of each but the Shrine. On the other maps every kingdom has all five, two and the Shrine near home and two farther out.
- The values of Academy and Shrine are those of 1.0.0 (2026-12-30, #931); a campaign saved earlier keeps the values it was started with.

## 24.3 Experience from discoveries

| | Experience |
|---|---:|
| First visit of a kingdom to an obelisk | 100 |
| First recovery of a Crown Relic by a kingdom | 300 |
| First capture of a city by a kingdom | 200 |
| Each later capture by the same kingdom, also of an empty city (#827) | 25 |
| Library / Raven Shrine | 200 / 100 |
| Ancient Tome, each hero of the army | 200 |
| Town Hall of the own kingdom, each hero once per city | 100 |
| City Hall of the own kingdom, each hero once per city | another 100 |

An army shares an experience reward equally, unless it is given to each hero. No reward for a kingdom's first time can be earned twice.

## 24.4 Hostile armies and guards

**Reach.** A hostile neutral army, or an army of another kingdom (#832), attacks whoever comes onto one of the eight squares around it, at once and also when it was out of sight. The moving army is the attacker.

- Those on foot cannot strike flyers above land they cannot enter; an all-flying army can.
- An army in a city, and troops in a watchtower without a hero, have no reach. An army that only makes an offer does not attack.
- A hostile neutral army strikes whoever arrives beside it, also when an army advances after a battle, takes a city or accepts an offer.
- An army of another kingdom strikes only at a deliberate step, a step onto an own gate included. Recruiting, exchanging, merging, splitting, capturing a city and advancing after a battle do not wake it. Two armies already side by side fight only when one attacks or steps onto a square beside the other. Stepping out of every reach is free.
- Where several reach the square, they fight one after another in a fixed order, one battle for each occupied square; the strongest army on a shared square defends. The winner of a step stays on the square stepped onto. Nothing else happens on that step before all battles are over.
- Computer players accept such a battle only at odds at which they would attack.

**Guards** protect the sites of section 4.5. A site gives nothing before all its guards are beaten, also to flyers. Whoever beats them, the site is then open to everyone, and an unclaimed reward waits for any hero.

Neutral armies stay where they are, never grow and never come back. Those who win keep their losses and recover their health. If both sides fall, the guards are gone and nobody earns the battle's reward.

## 24.6 Gold piles

Small piles of gold lie away from the roads on every map but Extra Small, for heroes with a small army (#745).

| Pile | Share | Gold, in steps of 10 | Guards |
|---|---:|---:|---|
| Open | two in three | 50 to 150 | None |
| Guarded | one in three | 120 to 200 | 5 Spearmen, 3 Archers, 8 Spearmen, or 5 Spearmen and 2 Archers, equally often |

- A hero who enters the square takes the gold at once, without a window; a short note shows the amount. The pile is then gone.
- Guards strike whoever comes beside the pile, so the gold comes with the next step.
- The guards are measured for a new hero: 6 Spearmen and 2 Archers beat every group.
- Every kingdom has the same piles, amounts and guards at the same places of its part. Classic is not mirrored: its 90 piles are spread over the whole map, 15 for each kingdom on average. Piles lie at least 3 squares from any other site, guarded ones 4, never on a road, and guards never reach a road or the burial square. Where a full map has no such place, a guarded pile lies open.

## 24.7 Ancient Tomes

The first army to walk onto a tome reads it at once: every hero of that army gains 200 experience, and the tome is gone (#892). Tomes have no guards. Like the chests added with them they lie off the roads, at least two squares from anything else, in the same places of every kingdom's part, on Classic spread over the whole map.

---

# 25. Watchtowers

Towers stand on short side roads off the frontier roads: on islands with a causeway or in a mountain pocket with one opening (#755). Only flyers and a Master of the Wild come in across the barrier. Campaigns from before the towers have none.

- **Neutral guard (#775).** In a new campaign a guard worth 20 leadership holds every tower: Spearmen, alone or with 2, 4 or 6 Archers, the same in all towers of a map. It is beaten in an ordinary battle with an ordinary reward, keeps its losses, never comes back and watches for nobody.
- **First visit.** A kingdom's first visit surveys the land in a square of radius 4 on Extra Small, 7 elsewhere. That gives no lasting sight and finds no buried relic. An army on a tower sees 2 squares farther than its own scouting.
- **Posting troops.** A visiting hero can post troops worth up to 20 leadership, or one Dragon. The screen opens when a hero arrives, once per visit. Taking the last troops away makes the tower neutral again. Origin, tiredness and leadership follow the usual rules.
- **The watch.** A staffed tower sees radius 3. An enemy army that comes within 3 squares, on the road or off it, leaves a private, dated report: the last square seen, the direction, the kingdom and roughly how strong, with the kind of troop only when there is just one. Reports stay when the tower is lost.
- **Defense.** A tower gives +1 defense to whoever defends it, without City Walls' percentages and without a place in Army Power. A visiting army defends first; the garrison then needs a separate attack. Fights against a kingdom's tower garrison give no gold and no experience. The winner must leave troops to keep the watch.
- A tower gives no income, production, reach or survival, and counts for no victory.
- **Computer players** may survey nearby empty towers and post spare infantry. Hard may post a second soldier and attack a nearby tower when the odds are favorable and nothing more urgent waits.

---

# 26. What a kingdom learns

## 26.1 Public knowledge (#753, #754)

Everyone may know of every kingdom: its name, number of cities and living heroes, how many Crown Relics it carries and obelisks it has visited, and whether it has fallen, on which day and to whom. No total tells a place or an army. When kingdoms fall together, no victor is named.

## 26.2 Kingdom Report (#561)

The report opens at the start of the player's turn and answers: what happened since I last played? A heading without news is left out.

1. **Rumors and the tip of the day** (below).
2. **Battles** since the last report, from the player's side, with day and opponent. A captured or lost city is named. A battle in the open is told by its direction from the nearest city within 10 squares, otherwise "in the field".
3. **Heroes** who fell and heroes who can level up.
4. **Treasury:** now, before and the difference, with the income of each city and artifact and other income and expenses.
5. **Cities:** income, finished buildings, new troops, hired heroes, occupation, and the building in progress with its day, or "Ready to build". Cities with news come first.

Every value comes from the engine. A card with an arrow leads to its city, hero or place. Continue is always on the screen. The report is saved with the game, and in Hot Seat only its own player sees it.

**Tip of the day (#889).** One short tip after the urgent news. Day 1 has no news and opens with its tip alone. The day and the map decide the tip; it names only what the map has. **Rumors (#899)** tell what changed in the other kingdoms' public totals since the player's last turn, for example "The Blue Kingdom has taken its third city." A quiet day has none. Both can be switched off, on their card or in Settings, independently and for this device. They are in no Journal, the tutorials show none, and computer players know nothing of them.

## 26.3 Journal and history

The Journal keeps the reports of the campaign by day. Each hero keeps a history: hiring, battles won, enemy heroes and Dragons defeated, cities captured, artifacts found, obelisks visited, ranks, death, return and the final victory. History gives no bonus.

---

# 27. Score and Hall of Fame

A campaign won by its one human player has a score (#802). Nothing a player can collect counts, so waiting never pays.

| Map | For the map | For speed | For few defeats |
|---|---:|---|---|
| Extra Small | 1,000 | 20 for each day before Day 30, at most 500 | 250, less 50 for each lost battle |
| Small | 2,000 | 40 before Day 40, at most 1,000 | 500, less 50 |
| Standard | 4,000 | 50 before Day 55, at most 2,000 | 1,000, less 100 |
| Large, Classic | 8,000 | 50 before Day 100, at most 4,000 | 2,000, less 100 |

The sum counts ×1 against Easy, ×1.5 against Normal and ×2.5 against Hard. Rivals of different strength count as their average, rounded down (#920).

Titles: Squire, Knight from 2,000, Baron from 4,000, Duke from 8,000, Regent from 14,000, Sovereign from 24,000.

The Hall of Fame keeps the ten best victories of each map on this device (#803), with the facts behind each score. Shared campaigns are not in it.

---

# 28. The turn

At the start of a kingdom's turn, in this order: the day counts on; occupation is checked; buildings are finished; income is paid; military buildings count and bring recruits; movement is restored; digging ends; Tavern offers change when due; a Crown whose forging began on the last turn is won, if the relics are still held; then the player acts. A building finished today brings its first batch and does not count down on the same day. On Day 1 gold, heroes, troops and recruits are there already, and nothing more is paid or produced.

Places that hire out troops count once a day. Victories and draws are checked after every action and at these events.

## 28.6 What still wants attention

The game keeps a list of the turn: armies that can still do something useful, then cities where something useful and affordable can be done. It serves Next Hero and Next City, the marks on the lists and the question at the end of the turn.

- Done or Skip puts an entry aside for the turn; something really new brings it back.
- Selection never jumps by itself. A hero without movement stays selected.
- **End Turn is always the player's decision.** With useful actions left the game says exactly which, once, and offers to go there, keep playing or end the turn. Advice never blocks, and a city whose only project is under way is not unfinished. A waiting level choice does not stop the turn; an open question or battle does.

---

# 29. Balance

These are goals to test against, not further rules.

- A new hero fights about like ten Spearmen; heroes do not make troops obsolete; no army of heroes alone is a dominant plan.
- The hero with 20 Spearmen and 8 Archers takes a basic neutral city in at least 95% of cases and keeps useful infantry.
- Attacking a capital early is prevented by distance and defenders, not by a ban.
- More cities help without deciding the campaign at once. The kingdom income, the skipped turn after a capture, building costs, hero limits, distance, leadership and the Crown hold it in check.
- Low troops stay useful late in the campaign. A kingdom can recover after a heavy defeat through new batches, new buildings and neutral places; there are no free emergency troops.
- The Crown keeps defensive stalemates from lasting forever. Computer rivals do take walled cities.
- Early land offers several fights a small army can win, and unguarded rewards. Compare starts by travel cost, not by distance.
- Conquest, building up, exploring, defending, fast armies and stacked heroes should all be viable, each with its price.
- About days 1–5 bring scouting, first recruits and first cities; days 6–15 more heroes, Cavalry and flyers; from day 16 ranks, Ballistas, Dragons and decisive battles. Not every campaign gets that far.

Balance is judged by seeded simulations over every map and level. People's playtests inform it but do not block a release.

---

# 30. Platforms and layout

| Device | Standard |
| --- | --- |
| iPhone in portrait, 375 × 667 to 430 × 932 | Primary design reference |
| iPad in portrait and landscape | Fully playable |
| Desktop Chrome from 1280 × 720 | Fully playable with a mouse |
| Android Chrome in portrait | Tested for compatibility |
| A phone held sideways | Not supported in the browser: a notice asks the player to turn it |

**One interface.** There are no separate versions. A screen sizes things in points and arranges itself by the room it has, never by device or browser.

1. **Canvas.** Up to 480 points on the shorter side the logical canvas is 640 wide; on larger screens it grows with the screen at 4/3 logical pixels per point (`UiStyle.canvas_size`). Text and controls keep the size they have on a phone.
2. **Panels.** The map uses the whole screen. Every other screen is a column of at most 645 × 1080 points in the middle (`UiStyle.panel_margin`); a window hardly wider than that is filled.
3. **Squares.** The normal zoom shows a square at about 48 to 60 points. A small map on a wide screen is drawn larger to fill it.

**Input.** Touch and mouse do the same: tap or click, drag to move the map, pinch or wheel to zoom at the pointer, drag or wheel to scroll. Controls are at least 44 × 44 points on every platform, inside the safe areas. Nothing needs hovering or a keyboard; Escape and Tab are an addition. Turning the device keeps campaign, screen and selection.

**Look (#837).** Night blue and gold, from `RealmUi`; the [style bible](design/v0.13/style-bible.md) has the palette. A screen has at most one filled gold button, its main action. Color is never the only sign: every state also has a shape, a word or a number. Text is live, never part of a picture.

**Motion** is short, plays once, moves nothing out of its place and answers taps from the first frame. The Animations setting (System, On, Off) and the system's reduced-motion preference switch it off at once. Nothing is drawn while nothing changes. The one scene of several seconds is the [winning scene](PRESENTATION.md#winning-scenes) (#962), which a tap ends.

---

# 31. The adventure map

## 31.1 Around the map

- **Top:** menu, gold, day and End Turn. Below it the **ribbon** of the selected hero or city. Its height never changes, so selecting never moves the map.
- The ribbon shows the hero's portrait, exact movement, Army Power where there is room, and six places in the order Spearmen, Archers, Cavalry, Giant Eagles, Ballista Squads, Dragons. A tap on troops opens their card with their pace and the slowest troop. For a city it shows name, state, income and garrison.
- **Lower left:** the lists of **Heroes** and **Cities**, with every one the player owns. One tap selects and shows, a second within 450 ms opens. They scroll on their own, never move the map, and shrink to a chip while they would cover a route or a battle mark.
- **Lower right:** the movement dial, closed at first and never needed, and above it the place buttons (section 31.5).
- On maps larger than Extra Small, **Map** shows the whole land, with cities as squares and heroes as discs in their color. A tap goes there and gives no order. There is no permanent small map.

## 31.2 Tapping and moving

- Tap a hero to select it. Tap a destination to see the route, tap it again to go. Another destination replaces the first. Panning and zooming never give an order.
- The route shows its dots, today's part and later days apart by shape, and the marks where each day ends. Land that cannot be reached today is slightly dim. Boots or wings mark the goal, crossed swords a battle.
- The view never leaves the map, and the player can zoom out until all of it is visible. Choosing a hero or a city brings it into view.
- A gain shows a short card or note. Several gains of one step share a card, "Experience gained". Such news waits until the map is free, and comes before a level question.

## 31.3 What leads where

| Input | Result |
| --- | --- |
| Tap an own hero; no other hero selected, or none that can walk there | Selects it |
| Tap an own hero; another hero selected that can walk there | Shows the way |
| Tap a wall or the empty gate of an own city; no hero selected | Selects the city |
| Tap an own city; a hero elsewhere selected that can walk there | Shows the way |
| Second tap on an own city after more than 450 ms, way shown | Moves the hero; at another hero the exchange opens |
| Second tap on another hero outside a city, way shown | Moves the hero; the exchange opens |
| **Hold an own city for half a second**, any square, finger or left mouse button (#932) | City Management, City tab, whoever is selected. No order is given |
| **Double tap an own city**, any square; another hero can set out today (#932) | Moves that hero to the gate; at another hero the exchange opens |
| **Double tap an own city**; nobody to send | City Management, City tab, also with a hero in the gate |
| Double tap the selected hero outside a city | Hero screen |
| **Hold an enemy hero in sight for half a second**, finger or left mouse button (#969) | The battle estimate (section 31.4). No order is given |
| Hold any other square | A note about it (section 31.4) |
| Portrait in the ribbon, one hero; double tap in the Heroes list | Hero screen |
| Portrait in the ribbon, several heroes | Next hero of the army; the name row or Details opens the hero screen |
| Double tap in the Cities list; Enter City | City Management, City tab |
| Build / Recruit / Tavern for an own city, from anywhere | That tab or page of City Management |
| Recruit at a neutral place | Neutral recruitment |
| Previous, Next, or a city on the large world map | That city, same tab |
| Back in a city | Where the player came from: map, hero screen or Kingdom Report |
| Menu button | The menu; Resume, Escape or a tap outside closes it |

Two taps within 450 ms count together on any squares of the same city, also when the first moves the view. On a slow screen, where one frame can last longer than that, a tap at most two frames after the first counts too, on the map and in the lists.

## 31.4 Holding a square (#875)

A finger, or the left mouse button, held still for half a second opens a note near the square: the terrain and the cost of a step onto it for the selected army; a city, tower or known site; what a place gives and whether the selected heroes have used it; and Army Power as far as scouting tells. An unexplored square says only that, one out of sight says Last seen. Lifting, moving or adding a finger closes the note and does nothing else. Own cities open instead.

**An enemy hero (#969)** opens the battle estimate instead: the window of an attack with its forecast, both sides and expected losses, but without Attack. It compares the selected army or, with nothing selected, the active one, as a tap does, from any distance and whatever movement is left. It gives the forecast a tap on that hero would give and tells no more than section 9.10 allows. A hero in a city or watchtower is estimated with its defenses. Close leads back to the map; selection and a shown route stay. A player without an army gets the note.

## 31.5 Place buttons (#682)

What a hero can do where it stands is offered by buttons beside the dial, on every map.

| Place | Buttons |
| --- | --- |
| Own city | Enter City; Recruit, when troops are waiting and the city is not occupied |
| Watchtower the hero stands on | Watchtower |
| Dragon Lair, eagle place, camp | Recruit Dragons, Recruit Eagles, Recruit |
| Treasure chest | Open Chest |
| Known burial square, when the hero can dig today | Excavate |
| Ancient Forge with a hero who can forge; Extra Small with all relics | Forge Crown |
| Anywhere, also without a hero, once every obelisk is visited and until the relic is dug up | Burial Site |
| Mark of a fallen hero of the own kingdom | Resurrect, also when it is not possible now: the window says why (#955) |
| Another own hero in contact | Meet Hero |
| Shared square, or something on the ground | Merge; the button to collect it |

All that apply are shown, in this order, and are right at once after every change. They do not depend on the dial, cover neither its directions nor the selected hero's square while there is another place, and move beside the dial on low screens. A command leaves the menu when a place button does the same in every case.

**Recruit in a full city (#936).** A city is full when troops are waiting and not one of them fits, neither in the garrison nor with an own army in the city. Room counts for each kind of troop. Lack of gold does not count, and an occupied city is not called full. Recruit is then gray in all four places: this button and the one on the kingdom's city card say "Recruit · Full", the Recruit tab and the count in the Cities list keep their number, and a screen reader hears "Garrison full". The gray is solid and differs from a button that is off, for it still opens the Recruit tab. The open tab stays gold. Neutral recruitment and the Recruit filter of the Kingdom screen do not change.

## 31.6 The movement frame

The frame around a hero's portrait shows movement as an absolute length: one point is a twelfth of the way round, clockwise from the top middle. Up to 3 points it is red, up to 6 yellow, up to 12 green; beyond that a purple second pass adds a twelfth for each point, full at 24. Nothing left draws nothing. The exact number always stands beside it, and a screen reader hears it.

The selected hero stands in a gold ring with a pointer above the banner, or below where that would hide something (#833).

## 31.7 Marks

A city carries at most one alert, the first that applies: under attack, building finished, ready to build, building in progress with the days left. A visiting army has its own mark. Opening the city clears finished work. In the list, a strip below the picture holds the days left and the waiting troops. A hero with a waiting level carries a purple arrow.

---

# 32. City Management

One screen for every own city (#595, #685). It covers the whole panel. It never computes a rule of its own.

## 32.1 Layout

1. **Header:** Back, Previous and Next city, name, tier and place in the list ("City · 2/5"), gold and income.
2. **Construction:** what is being built, with progress, days left and the finishing day; or that nothing is, how many buildings can be started, and Choose. An occupied city says when work resumes.
3. **Tabs:** City, Build with the number that can be started, Recruit with the number of waiting troops. The Tavern is a page reached from its building.

Nothing needed for a decision or a purchase falls below the fold at 390 × 664.

**City.** A painted city that grows with its buildings, one plot for each. A tap on a military building opens Recruit, on the Tavern its page, on any other its details. Hiring a hero closes the Tavern page and shows the City tab with the new hero; the other candidate is not offered there again that day (#968).

**Build.** One card for each building: built, available, in progress, locked or short of gold, each told by words, icon and frame. A tap opens the details with benefit, requirements, cost, days and production. Only the Build button there spends gold.

**Recruit.** One row for each troop with waiting number, price, what one takes, production and the next batch, and minus, plus, Max. Two boxes show what the hero and the garrison get and their room (section 16.3). **Select all** fills in everything possible and spends nothing. One button names number and price. If the new troops make the hero slower, the screen says so before payment.

## 32.2 The lanes (#888)

Below the City and Recruit tabs stand two lanes: the chosen visiting hero above, the garrison below. Each has seven places, the hero or the castle and six troops, and names power and leadership or room. Tabs choose the hero; All shows everybody, only to look at.

- Tap troops, then a place in the other lane, or drag them. A free place, the hero or the castle, and troops of the same kind take them; troops of another kind change places when both sides have room. Chosen troops stay chosen when another hero's tab opens.
- Hold troops, then choose the place, to decide how many go. When not all fit, the same question opens at the most that do. A swap that does not fit moves nothing and says why.
- Two taps on troops show their details. Two taps on the hero, or Manage, open **Armies here**: two lanes with every hero in reach and the garrison, and Split evenly, Split by leadership, All to either side, Fast troops to one side and Swap everything, each showing its result first. Heroes join and part there, and artifacts change hands below. The same screen serves heroes who meet on the map.
- A line always names what can be done or what just happened.

## 32.3 From city to city (#686)

Previous and Next follow the order of the Cities list and go round. The tab stays; a city without a Tavern shows its City tab instead. Everything chosen or open for the former city is cleared, and an order always goes to the city on the screen.

## 32.4 World map in the city (#687)

A small picture of the known world shows where the city lies, with a gold mark, and the player's other cities. It tells nothing the player does not know. A tap, or a tap on the city's name, opens it large; there another own city can be chosen.

## 32.5 Kingdom screen

It lists all cities and heroes: recruits and next batches, garrison and room, income, building and occupation; heroes with place, movement, leadership and waiting levels; fallen heroes with their price. Building can be ordered from there. Recruit All on a city's card fills the visiting hero first, then the garrison, shows the price and the gold left, and says how many of the ready troops it buys (#887). The filters All, Recruit, Build and Both show how many cities they match.

---

# 33. Heroes, exchange and garrison

## 33.1 Army Power (#646, #651)

**Army Power** tells how much an army deals while absorbing hits: the geometric mean of its attack and its effective health, health times the durability of chapter 12, rounded once. The best commander's bonuses, ranks and artifacts count, and each hero fights personally. Walls, bonuses for sieges, terrain and luck do not count. Twice the same troops have twice the power. The forecast, not Army Power, answers "can I win?".

The hero screen shows the number, which opens to its parts. An enemy shows it only as far as scouting tells, as a number, a range or nothing. The strength of a city's defense is a separate number that includes walls and siege bonuses.

## 33.2 Hero screen (#659, #813, #839)

In this order: the hero with class, level, health, experience and next rank; attack, defense, leadership used and available, scouting, movement bonus; movement in its parts, with the slowest troops marked; the army with its Army Power; the seven slots; the backpack; one line about what is chosen. Army, slots and backpack fit on the screen together from 375 × 667.

- Abilities and bonuses open from the portrait. Level Up stands beside it while a choice waits.
- Merge, Split army, Open City and Done stand together at the bottom, as far as they apply. Forge the Lost Crown stands here when the hero can forge.
- With two or more heroes, arrows beside the name or a sideways swipe go through all heroes of the kingdom (#887).
- A tap on troops shows their values and Disband.

## 33.3 Moving things: one rule for every screen

Players see both sides as pictures. There are no lists of names, squares or quantities.

1. Drag a picture to the other side; the places that take it are marked. Or tap it, then a marked place.
2. A drop works at once. There is no Confirm. Dragging back returns it, except movement a tired stack has cost. The receiving side therefore shows beforehand what movement it would have left, if that is less.
3. A stack moves whole. If not all fit, as many as fit move, and a line says how many stayed and why. **Divide** makes the next move ask how many, starting at half. In the lanes of section 32.2, holding does.
4. An artifact dropped on its slot is worn, on the backpack or a portrait it is carried.
5. A refusal says why in one line, and nothing moves.

## 33.4 Exchange (#660, #661)

Send a hero to another own hero with the usual two taps: when it arrives, the exchange opens, after any battle or question. Heroes on one square or side by side open it with **Meet Hero**, without spending movement. Side by side it is offered only when each could step onto the other's square.

Two equal halves show portrait, name, leadership, movement, six troops, seven slots and the backpack. An army with several heroes has a portrait for each. Troops and artifacts cost no movement to exchange. Between city and hero the garrison is the other half, with room instead of slots; without a visiting hero nothing can be moved.

## 33.5 Sharing a square, merging and splitting (#599, #888)

- An army may end its move on the square of another own army, not pass through it. Computer players do not do this; they merge and split between neighboring squares and pay the normal step.
- **Merge** is offered on a shared square, if the army would have at most three heroes. It costs no movement; tiredness follows section 6.5. Every hero keeps their own troops and limit.
- **Split** is offered to an army with two or three heroes. The player chooses who leaves; they take their own troops, and the exchange opens to adjust them. Both stay on the square, and it costs no movement.
- Merging and splitting are also called Join and Part.
- The strongest army defends a shared square. One attack is one battle; while another defender stands, the attacker has spent the step, stays outside and captures nothing.

---

# 34. The battle on the screen

- Playback is cinematic, normal, fast or instant, chosen before the attack and remembered. It shows what the engine has decided and never changes it. Skip and Replay change nothing either. Reduced motion shows round by round.
- **Rounds (#650).** The attacker stands on the left. Each round shows the bonus for attack and defense, with City Walls ("walls +5") and tower ("tower +1") named; luck as a percentage from −20% to +20%; damage dealt; troops lost and left. "Show sources" names the hero behind each bonus and its parts. Previous and Next look at any round.
- **Result.** Outcome, a captured city, losses and survivors of both sides, gold, experience for each hero, fallen heroes, found artifacts and movement left. It must be acknowledged. A value an older report lacks says "not recorded".

---

# 35. Windows and menu

## 35.1 Blocking windows (#688, #689)

A window the player must answer or close, such as the menu, a question, a sheet or an enlarged picture, follows one rule (`blocking_window.gd`):

1. Only the window gets input: touch, mouse, wheel, keys and screen reader. The game behind it is dimmed.
2. A gesture belongs to where it began. The one that closes a window never reaches the game.
3. Closing changes nothing: view, selection, route and campaign stay, and focus returns.
4. It fits what is visible, also as browser controls come and go. Title and way out are always visible; the rest scrolls up and down.
5. Escape gives the harmless answer. A tap outside closes a window that only shows or offers something, never a question that needs a decision.

Hints, notes and the tutorial card do not block. The card of the tutorial stays usable below a window. A rival's turn cannot be left early.

## 35.2 The menu

The menu opens at its button and holds everything needed while playing: Resume in its header, then Save Campaign, Load Campaign, Settings and Game Guide, then World, places, orders, the Journal and Main Menu. On seeded maps it names the seed. A command closes it, and the way back leads to the map.

---

# 36. Lists that must stay complete

Every screen that lists troops uses the order Spearmen, Archers, Cavalry, Giant Eagles, Ballista Squads, Dragons. Whatever a hero can do somewhere has a button, and standing on a site always says something: what it offers, who guards it or why it gives nothing.

---

# 37. Start screens, story and tutorial

## 37.1 Start screens (#609, #787)

Continue Campaign (only with a save), New Campaign, How to Play and Settings on the title. Settings holds Animations, Sound, Music, Tips, Rumors, Story, the Hall of Fame and About with version and build. How to Play has the Guided Tutorial, the Game Guide, whose numbers come from the engine, and The Legend. Other setups for tests and old saves have no entry.

## 37.2 The story

Every new campaign opens with six paintings and their captions (#898, #923); loaded saves and the tutorials do not. In Hot Seat it plays once, before the first player's turn.

- The pictures turn by themselves after 5 seconds, or the time to read the caption, and the last waits for Begin Campaign (2026-12-30, #927). Next and a tap on the painting turn at once. They wait while the app is away or a screen reader is known to be on.
- **Skip** asks in a window whether the story shall open the next campaign too. Settings has the same choice. It is a preference of this device, on by default; saves hold nothing about it. The Legend can always replay the story.
- The campaign does not change while it is open. Texts, controls and motion are in [PRESENTATION.md](PRESENTATION.md#illustrated-introduction).

## 37.3 Guided Tutorial (#644, #741, #897, #955)

The lesson is an ordinary campaign of its own, shown and played with the real controls.

- **Two ways at every step:** Next shows the next tap and does it with the real control, or the player taps it. Next alone finishes the lesson.
- Twenty-two steps in ten chapters: exploring, battle, a fallen hero, allies, your city, heroes together, places of power, artifacts, a rival castle, the Last Crown. The Crown is forged at the Ancient Forge as on the larger maps; the last card says how Extra Small differs.
- **A fallen hero:** three Dragons guard the lesson's Lair. Mara attacks first, always falls and takes one or two with her. The player's hero beats the survivors, hires a Dragon and brings Mara back at her mark. A player who takes the Lair without her loses nothing: the card then says that nobody fell. An Eagle Nest and a Mercenary Camp, already without guards, show hiring. Later Rowan joins them, and the card says what adds up and that of each kind only the best bonus counts (section 9.1).
- The card says which step this is, what to tap and why, and always has Exit. Leaving keeps the progress; Restart is offered on return.
- A step ends when the campaign has reached its result, however the player got there. Nobody gets stuck: if the hero has fallen or a tap has had no effect three times, the lesson goes back to where the step began, and further back if that fails too.
- Its only exception to the rules is a rival who does nothing on its turn. It never touches other campaigns, and its story, tips and rumors are off.

---

# 38. Saves (#830, #910, #920)

- A device has one autosave and three slots, shared by all campaigns. A new campaign starts the autosave; it never writes to a slot.
- End Turn saves the next person's turn after the computers have played, or the final outcome. In Hot Seat that happens before the pass screen. An End Turn that is canceled or refused saves nothing.
- Saving asks for a slot, and asks again before it replaces a filled one. Loading asks once, yes or no, when progress would be lost. Leaving with unsaved progress asks first. A failed save is told and can be repeated.
- The lists show for every save its campaign, map, week (of five days, chapter 5), day, kingdom and time, or that it is empty or cannot be read. A damaged slot may return to its last good version.
- A shared campaign always resumes behind the pass screen. A report not yet read stays.
- The one save of versions before the slots is in Slot 1.
- **Older saves** go on under today's rules on the map they were started on. What they keep from their time, such as guards, chests, towers and the values of places, is said with the rule. The one exception is in chapter 3.
- Outcomes, offers, level choices and luck are saved and cannot be rerolled.

---

# 39. Tests and evidence

| When | What runs |
| --- | --- |
| Every pull request | Engine tests; the fast iPhone tests |
| Pull requests that change the interface | Also the extended iPhone tests and one campaign opening on iPad and desktop |
| Nightly and on request | Everything, also Android Chrome, the large desktop and the largest map |
| Before a release, started by hand | The full tier and the iPhone acceptance suite |

No test is repeated to make it pass, and none is weakened to pass. Every rule has an automated test, with older saves where they matter. Browser runs are emulated and called so. Checks on physical devices belong to the owner (#227), are recorded only when done and block no release.

---

# 40. Not planned

More resources, upkeep, diplomacy, trade between kingdoms, free city building, building queues, siege engines as units of their own, promotions of troops, more hero classes, resurrection from afar, population, automatic city management, quests, abilities of single creatures, moving troops from afar, and production by a common calendar. Online play is deferred (#149).

---

# 41. Owner decisions

The rule stands in the section; this list says when and where it was decided.

| Date | Issue | Decision | Section |
| --- | --- | --- | --- |
| 2026-12-21 | #539 | Artifacts improve troops, not the hero | 22 |
| 2026-12-22 | #562 | One-word forecast; the second tap attacks | 12.6 |
| 2026-12-22 | #585 | Rival Human kingdoms | 3 |
| 2026-12-22 | #599 | Own armies share a square | 33.5 |
| 2026-12-22 | #609, #787 | Start screens | 4.1, 37.1 |
| 2026-12-22 | #613 | Neutral armies show their leading troop | 7.2 |
| 2026-12-22 | #615, #693, #789 | The Crown on Extra Small, forged in a day | 2.2 |
| 2026-12-23 | #641, #642 | Platforms and worlds | 4, 30 |
| 2026-12-23 | #646, #651 | Army Power | 33.1 |
| 2026-12-23 | #658–#661 | Moving things by picture | 33.3, 33.4 |
| 2026-12-23 | #682, #685–#689 | Place buttons, one city screen, one rule for windows | 31.5, 32, 35 |
| 2026-12-23 | #694, #695 | One purchase, the hero first | 16.3 |
| 2026-12-24 | #745 | Gold piles | 24.6 |
| 2026-12-25 | #807 | Hot Seat | 4.1 |
| – | #644, #741, #897 | Guided Tutorial | 37.3 |
| – | #730, #806, #809 | Advantages of Hard, neutral cities by level | 4.4 |
| – | #755, #775 | Watchtowers and their guard | 25 |
| – | #802, #803 | Score and Hall of Fame | 27 |
| – | #819 | Troop values; full use of leadership | 8.1 |
| – | #832 | Rival armies have a reach | 24.4 |
| – | #835, #883 | Guards of lairs and nests; weaker Lair guards | 8.1, 21 |
| – | #864, #865, #909 | Open roads, tower roads, open lanes | 4.2, 6.2 |
| – | #869 | Saves with Orcs are refused | 3 |
| – | #887, #888, #896 | Each hero leads their own troops; lanes; tired recruits | 9.3, 32.2, 6.5 |
| 2026-12-29 | #889, #899 | Tip of the day, rumors | 26.2 |
| 2026-12-29 | #892 | Ranks, experience, chests, tomes, places help the army | 10, 24 |
| 2026-12-29 | #901, #908 | Hard rival at home and its campaign plan | 4.4 |
| 2026-12-29 | #910 | Loading asks once | 38 |
| 2026-12-30 | #917 | Classic map | 4.6 |
| 2026-12-30 | #918 | A starting capital holds 40 | 14.2, 15.1 |
| 2026-12-30 | #920 | New Campaign: any number of people, a level for each rival | 4.1 |
| 2026-12-30 | #922 | Cities with troops see | 7.1 |
| 2026-12-30 | #898, #923, #927 | The story before every campaign, by itself, and off if wanted | 37.2 |
| 2026-12-30 | #926 | City Walls | 18 |
| 2026-12-30 | #928 | City names | 7.3 |
| 2026-12-30 | #929 | Obelisks | 23 |
| 2026-12-30 | #930 | Guards of the camps | 21 |
| 2026-12-30 | #931 | Academy +10, Shrine 100 | 24.2 |
| 2026-12-30 | #932 | Hold and double tap on a city | 31.3 |
| 2026-12-30 | #933 | City Hall experience | 14.4 |
| 2026-12-30 | #934 | One design document | – |
| 2026-12-30 | #936 | Recruit in a full city | 31.5 |
| 2027-01-01 | #957 | Hard holds its capital on Extra Small | 4.4 |
| 2027-01-02 | #959 | On larger maps every strong army of Hard marches | 4.4 |
| 2027-01-02 | #961 | A bigger, visible head start for Hard; against one kingdom it builds for war | 4.4 |
| 2027-01-02 | #965 | Against one kingdom Hard joins its armies for an early attack and takes chests near its way | 4.4 |
| 2027-01-02 | #966 | Hero prices rise by 250; Town Hall and City Hall give 100 experience each | 9.2, 14.4 |
| 2027-01-02 | #969 | Hold an enemy hero for the battle estimate | 31.3, 31.4 |

**Still open for tuning,** without a decision to change them: scouting tiers and forecast limits, the levels of the computer rivals, the numbers of guards, target lengths, prices of return.

---

# 42. Engineering documents

These hold the contracts between engine and interface. They follow the rules above.

| Topic | Document |
| --- | --- |
| State, reports, conventions for every command | [architecture.md](architecture.md) |
| Movement plans / guards / gates and roads | [movement-plans.md](movement-plans.md), [guardian-encounters.md](guardian-encounters.md), [settlement-gates.md](settlement-gates.md) |
| Forecasts and orders to attack / battle events | [combat-predictions.md](combat-predictions.md), [battle-events.md](battle-events.md) |
| Merge and split / exchange / recruiting / Tavern | [v08-army-merge-split-contracts.md](v08-army-merge-split-contracts.md), [exchange-contracts.md](exchange-contracts.md), [recruit-split-contract.md](recruit-split-contract.md), [tavern-recruitment.md](tavern-recruitment.md) |
| Turn list / towers / forge / tutorial | [action-queue.md](action-queue.md), [watchtowers.md](watchtowers.md), [forge-exploration.md](forge-exploration.md), [guided-tutorial.md](guided-tutorial.md) |
| Maps | `scripts/core/*_scenario.gd` |
| Building, testing, releasing | [development.md](development.md), [ci-validation-performance.md](ci-validation-performance.md), [deployment.md](deployment.md) |
| Art and its record | [style bible](design/v0.13/style-bible.md), [art hand-off](design/v0.13/art-handoff.md) |
