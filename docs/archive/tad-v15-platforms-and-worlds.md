# TAD v0.15 — Platforms and Worlds

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Owner goal of 2026-12-23, epic #641. This amendment takes precedence over v0.14 and earlier versions only where it says so. Everything else stays in force, including the v0.14 rules for rival Human kingdoms.

## 1. Scope and owners

| Area | Agent | Issues |
| --- | --- | --- |
| Rules, computer opponent, map generator, Army Power calculation, headless simulations | A2 | #646, #647, #694 |
| Hero, army and battle presentation | A3.1 | #650, #651, #652, #654, #655, #658 (engine query), #659, #660, #661, #685, #686, #687, #695 |
| Platforms, map view, tutorial, browser tests, this document, integration and release | A3.2 | #642, #643, #644, #645, #682, #688, #689 |

Out of scope: online multiplayer (#149), new civilizations, store releases.

## 2. Platforms

This section replaces "iPhone portrait only" in v0.10 §1 and wherever later versions repeat it.

| Device | Standard |
| --- | --- |
| iPhone in portrait, 375x667 to 430x932 | Primary design reference |
| iPad in portrait and landscape | Fully playable |
| Desktop Chrome, from 1280x720 | Fully playable with a mouse |
| Android Chrome in portrait | Tested for compatibility |
| Any phone held sideways | Not supported: a notice asks the player to turn it |

**One interface.** There are no separate versions for a platform. Three shared rules adapt the same screens:

1. **Canvas.** Up to 480 points on the shorter side, the logical canvas is 640 wide, as before. On a larger screen it grows with the screen, at 4/3 logical pixels per point. Text and controls keep the size they have on a phone and the extra room shows more of the game. The rule is `UiStyle.canvas_size`.
2. **Panels.** The map uses the whole screen. Every other screen is a column of at most 860x1440 logical pixels (645x1080 points) in the middle, over the quiet landscape. A window that is hardly wider than the column, such as a phone or a narrow split view, is filled from top to bottom. The rule is `UiStyle.panel_margin`, applied once in `main.gd`.
3. **Map squares.** The normal zoom shows a square at the size it has on a phone, about 48 to 60 points. A small map on a wide screen is drawn larger so that it fills the width.

A screen sizes things in points (`ui_unit`, `CityUi.unit`) and chooses between a narrow and a wide arrangement by the room it has, never by the device or the browser.

**Input.** Touch and mouse do the same things: tap or click, drag to move the map, pinch or wheel to zoom at the pointer, drag or wheel to scroll a list. Every control is at least 44x44 points on every platform. Nothing needs hovering or a keyboard.

**Turning the device** keeps the campaign, the open screen and the selection.

## 3. Maps

| Size | Squares | Kingdoms |
| --- | --- | --- |
| Extra Small | 24x24 | 2 |
| Small | 40x40 | 2 |
| Standard | 64x64 | 4 |
| Large | 96x96 | 6 |
| Classic (0.27.0) | 80x120 | 6 |

**Choosing a map.** New Campaign offers all of them. Extra Small and [Classic](tad-v07-consolidated.md#46-classic-map) are drawn by hand and stay the same. The others are generated, so every campaign gets a new one. Each kingdom is played by a person or by a computer of its own difficulty (`tad-v13-raven-crown.md`, New Campaign).

**View.** Every size follows the same rules: choosing a hero or city brings it into view, the view never leaves the map, and the player can zoom out until the whole map is visible. Settlements, gates, roads, rivers, bridges, neutral armies, artifacts and terrain look the same on every size.

**Finding the way.** Maps larger than Extra Small have one more button, Map. It shows the whole map, where known cities are squares and visible heroes are discs in the color of their kingdom. A tap there goes to that place and gives no order; the button leads back to the hero. The selection stays. The lists of heroes and cities remain the main way to go somewhere. There is no permanent small map.

**Places (#682).** What a hero can do where it stands has a button beside the movement dial on every size (§9.6). A hero who reaches the dig site too late in the day is asked whether to stop there. After winning a recruitment site the offer to recruit opens at once.

**Speed.** Moving the map must stay fluent on the largest one. Drawing cost depends on what is on screen, not on the size of the map. Nothing is drawn while nothing changes, which saves battery.

**Campaign maps (#647).** Use `GameState.new(first_player, match_seed, scenario_id)`. Extra Small (`extra_small`) and the authored Small (`small`) have fixed geography. Generated Small (`seeded_small`) mirrors its two starts. Standard (`standard`) and Large (`large`) use seeded terrain in four and six regions respectively. Browser fixtures use seat 1 and seed 42, with seed 17 for a second generated layout. Keep the scenario ID alongside the seed.

- Every settlement occupies nine cells with one gate facing the road network. Ground routes around walls connect the gates, all sites and the dig tile. A crossing is road terrain between opposite water cells. Bridges cost road movement and require no special command. The display checks only known neighbors.
- Each campaign has the required surface relics, a separate burial tile, enough fragments and a neutral Dragon Lair. Each generated start has a hamlet within two movement points. Extra Small checks possession of the relics. Other sizes require forging.
- **Open roads (0.17.9, owner, #864).** Heroes with a small army or none can use the roads without stepping aside. Guards attack on the eight squares around them, so no road that joins castles, villages, crossings or open places runs there, and neither does the road to a watchtower. On Extra Small and generated Small no guarded site has a road beside it at all. On Standard and Large a side road may end at the guarded site it leads to. Bands that only make an offer do not attack and may stand by a road. The authored Small map (`small`), which New Campaign does not offer, keeps its old layout.
- **Dragon Lairs (0.17.9, owner, #864).** A lair stands on hills at the foot of mountains, never in woods or on open plains, and at least nine squares from every capital. `lair_mountains.gd` raises the mountains after the roads and only where every place stays within reach. On generated Small the other half gets the same hills, so both kingdoms have equally long ways.
- **Watchtower roads (0.17.9, owner, #865).** The road to a watchtower costs a road's movement. This follows from the tower's position, so it holds in older saves too.
- **Open lanes (0.25.0, owner, #909).** On generated Small, Standard, Large and Classic, at least 30% of every connected area of 16 or more squares of forest, hills, swamp and snow becomes grass: lanes to the sites inside, then to the squares farthest from open ground. `open_lanes.gd` lays them last (on Classic before the gold and the extra treasures, `TAD.md` §4.6), so nothing else on the map moves, and mirrors them so that every kingdom has the same. The squares around a Dragon Lair stay as they are. A lane never hints at the buried relic.
- New snapshots record `generator_version` (8 since 0.25.0). Missing metadata means version 0. The saved terrain, locations, settlements and burial tile remain authoritative. Loading never regenerates geography from a seed. Increment the generator version when changing layout generation.

**Loot and excavation (#664).** On every size, battle spoils enter the backpack without changing equipment. Automatic pickup stops at 12 backpack items. The player can collect the remainder explicitly. If a second defender holds the square, overflow stays on the winner’s square. A player-controlled hero pauses at a revealed dig site. On Extra Small a player who holds all relics is asked before the Crown is forged (#693, `docs/TAD.md` §2.2).

## 4. Army Power

**Army Power (#646)** is the geometric mean of opening attack and effective health, rounded once to the nearest integer. Effective health sums each combatant's HP times its battle durability factor. This estimates how much damage a force deals while absorbing incoming hits. Doubling an identical troop force doubles its unrounded power. Each hero fights personally. For each troop bonus only the strongest commander applies, including class, learned bonuses, rank and equipped artifacts. Experience counts through its actual combat benefits only. Walls, siege bonuses, terrain and luck are excluded. The colored battle forecast answers "can I win?" because opponents, casualty order, fortifications and rolls matter. There are no relative strength bars.

- `GameState.army_power(player, army_id)` and `garrison_power(player, gate)` read the active player's army or stationed troops alone. Missing or unauthorized queries return `{}`. Results have integer `total`, floating-point `attack` and `durability`, `by_troop` keyed by type (count, attack, durability), and `heroes` (hero_id, attack, defense, hp, durability). Sum attack and durability separately. The contributions already include bonuses. `attack_detail` and `defense_detail` explain troop_bonus and optional commander using the [battle fields](../battle-events.md).
- `known_army_power(player, tile)` returns `{low, high, exact, remembered: false}` for a visible hero-free opponent with known troop types. Endpoints use only the disclosed count bands. Otherwise return `{}`, including remembered sites and forces with heroes whose equipment scouting never reveals.
- All three queries return fresh data without advancing randomness. No score is saved.
- This replaces the previous field strength scale. `army_strength` returns the same total at scale 1 for management and transfer receipts. `settlement_defense_strength` remains a separate situational rating of the defending force with walls and siege bonuses on its historical scale.

## 5. Battle and hero presentation

### Battle rounds (#650)

The battle screen shows each round as the engine recorded it. The attacker is on the left and the defender on the right:

1. **Attack bonus** and **Defense bonus:** the bonus applied to the troops in that round. City Walls are named separately, because they also add a fixed amount of defense for everyone behind them. A watchtower's fixed defense is named as the tower's. Since 1.0.0 the bonus of the troops behind City Walls includes the walls' 30% (TAD §14.4).
2. **Luck:** the round's random factor as a signed percentage, from −20% to +20%. Positive is green, negative red, zero brown.
3. **Damage dealt:** the health the other side lost.
4. **Troops lost** and **Troops left**, with heroes named separately.

"Show sources" names the hero who leads each bonus and what it consists of (class, level-ups, rank, artifacts, siege rank), what each hero strikes for, the walls, and the losses by troop.

Previous and Next step through the rounds and pause playback. Skip goes to the result. Replay, 2x and the four speeds stay as they were. After the last round the result and rewards come first, with the last round below them. Looking back never fights again and never changes the result. A value that an older report lacks says "not recorded".

### Showing Army Power (#651)

The hero screen shows one prominent number that opens to troops, heroes, abilities and artifacts. The hero ribbon shows the number where there is room. An enemy or neutral army shows power only as far as scouting allows, as a number or a range, and nothing when it is unknown: in the hint after the first tap, in the attack question beside the player's own power, and in a neutral offer.

### Moving troops and artifacts: rules for every screen

Owner decision of 2026-12-23. Moving things between heroes works as it does in Heroes of Might and Magic: the player sees both sides as pictures and drags from one to the other. This replaces the transfer controls of TAD §39 and §41.2 (approach list, quantities per row, Confirm and Cancel), v0.10 §7 ("tap-based controls are mandatory; drag-and-drop may only supplement"), v0.12 §4.2 and v0.13 §7 where they differ. The engine's rules on leadership, garrison capacity, terrain, contact, movement and Crown relics do not change.

1. **No lists.** No dropdown, list of names, list of squares or quantity row appears when troops or artifacts move. Heroes, troops and artifacts are always pictures.
2. **Drag is the main way.** Pick up a picture and drop it on the other side. While it is held, the places that accept it are marked. Dropped anywhere else, it returns to where it was.
3. **Two taps do the same.** Tap a picture, then tap a marked place. This is for players who cannot drag; it uses the same pictures and adds no buttons.
4. **A drop takes effect at once.** There is no Confirm. Dragging back returns the troops or the artifact, but not movement that a tired stack has cost the receiving army. So while a stack is held or chosen, the receiving side shows the movement it would have left, if that is less than now.
5. **A stack moves whole.** If not all of it fits, as many as fit move, and the message line says how many stayed and why.
6. **Part of a stack.** One button, "Divide", applies to the next stack moved: the drop then asks how many, with a single slider that starts at half. The movement shown under rule 4 follows the slider. Cancel there moves nothing. The button switches itself off afterwards.
7. **Artifacts.** Dropped on its own slot, an artifact is worn, and the one it replaces goes into that hero's backpack. Dropped on the backpack or on a hero's portrait, it goes into that backpack.
8. **A refusal says why** in one line on the same screen, for example how much leadership has to be freed, and nothing moves.

### Hero screen (#659)

**The army is visible as soon as the screen opens**, on every supported screen from 375x667, in the field and in a city. The order is: hero (portrait, name, class, level, health, experience, next rank), the five values (attack, defense, leadership used and available, scouting and the hero's movement bonus, #813), movement, **army**, equipment, backpack, and one line about the chosen item or stack. The army row has six places; its heading shows the number of troops and Army Power (#651). The backpack is one row, with an arrow when there are more artifacts than fit. Level Up stands by the portrait while a choice is waiting. Army, equipment and backpack fit on the screen together without scrolling. Abilities and the whole-army bonuses open from the portrait. Of the movement bonuses in one army only the best counts.

**Movement in parts (#839).** The hero alone (12 plus the personal bonus), the slowest troops, the army (their pace plus the best hero bonus, with the hero who gives it; equal bonuses are named together and count once), and what can still be spent today. Every slowest troop is marked in the army row with amber and the word "Slowest". On a short screen with several heroes, the next rank and the hero's solo pace open from the portrait.

**Actions (#839).** Merge, Split army, Open City and Done stand together in the bottom row, as far as they apply. The row does not scroll.

Artifacts are worn, taken off and handed to another hero of the same army on this screen, by the rules above; the other heroes of the army are portraits that accept a drop. The separate Artifacts screen, the Artifacts button and the "Give to" buttons are removed. "Forge the Lost Crown" moves here and appears only when the hero can forge it. It still asks for confirmation, because it ends the campaign. The help texts that say "Open Artifacts" point to the hero screen instead.

Tapping a stack shows its values and Disband. Disband asks how many with the same slider and still needs a confirmation, because it is permanent. The quantity, To Ally, Meet / Exchange, To Army and To Garrison controls are removed. In a city the hero screen shows only the hero's army; the garrison, recruits, buildings and Tavern are on the city screen, which one button, Open City, opens; the city's header then says Hero and leads back. Merge stays one button.

**Split army** asks only which heroes leave, by tapping their portraits. The troops are divided in fair shares, as the engine suggests today, and the exchange screen opens with the two new armies, so the player adjusts by dragging. The quantity rows are removed. If the troops cannot be divided legally, the choice of heroes stays open, says why, and nothing changes.

### Exchange screen (#660)

**Opening it.** Select a hero and send it to another of your heroes on the map, with the same two taps as any other move. When it arrives on that square, the exchange opens. Battles, rewards and site questions come first; the exchange opens when they are closed. If the hero stops on the way, for example because it runs out of movement, nothing opens.

Heroes who already share a square, or stand on neighboring squares in contact, open it with "Meet Hero", without spending movement, as the rules allow today. On neighboring squares it is offered only when each army could step onto the other's square, so that everything can also be dragged back. The button stands next to any other action of the square, and on the city screen when two or more armies are there. The player never sees a list of meeting squares.

**Layout.** One screen with two equal halves: one above the other in a narrow panel, side by side in a wide one. Each half shows, always in this order:

1. the hero's portrait, name, leadership used and available, and movement left;
2. six troop places;
3. seven equipment slots;
4. the backpack in one row, with an arrow when there are more artifacts than fit.

Below them are one message line, Divide and Done. Everything fits at 375x667 without scrolling, so a picture lifts as soon as the finger moves; there is no need to hold it first.

An army with several heroes has one shared set of troops and a portrait for each hero. Tapping a portrait shows that hero's equipment and backpack. If more than two armies can take part, their portraits stand in the title row, which scrolls sideways if needed; tapping one brings that army into the second half.

Merge is not part of the exchange. It keeps its own button.

### Garrison (#661)

A city uses the same screen and the same rules, with the garrison in the other half. The garrison has six troop places and its capacity, and no equipment or backpack. It replaces the "Move troops" sheet and its Cancel and Move buttons. With several armies in the city, their portraits stand in the title row, and tapping one makes it the visiting half. Without a visiting hero the garrison can be looked at, but nothing can be moved.

### Engine (#658)

The screens calculate no limits. For two armies in contact the engine answers, for one kind of troop, how many can move, what limits the number, and, for any chosen number, what movement the receiving army would have left. It answers the same for an army and a garrison. Asking never changes the campaign.

## 6. Tutorial

The Guided Tutorial and How to Play teach the game as it is now: Human kingdoms, moving and selecting, building and recruiting, Army Power, battle forecasts and what changes a battle, artifacts, hero levels and troop transfers.

**The lesson is shown and played with the real controls (#644).** Until v0.14 one tap on the highlighted square, or Show me, carried out a whole step, so the lesson never showed how to move, open a city or attack.

- **Two ways, at every step (owner decision, December 2026).** Next shows the next tap: an arrow and a ring point at the control, a mark shows the tap, and the control does what it always does. The player can tap it instead. Next alone finishes the lesson.
- Eighteen steps in nine chapters: exploring (a chest), battle (a patrol, a level-up), allies (a band that joins, a Mercenary Camp, a Dragon Lair), your city (going home, building, ending the turn, recruiting), two heroes (giving troops to the second hero), places of power (every place that improves a hero), artifacts (the Sword), a rival castle, and the Last Crown (the Ring, all four obelisks, digging up the last relic, forging). The owner asked for the allies and the places in December 2026, so that the lesson gives an overview of the game (#741).
- **The Crown is forged in the lesson (#897).** The card names what it takes when it matters: visit all obelisks to learn where the last relic is buried, tap Burial Site to see it (in the lesson it lies in undiscovered land) and go closer, carry every Crown Relic on one hero, stay on the spot overnight to dig, and forge on the Ancient Forge there. A rival hero far from the lesson's way keeps the campaign going after the castle has fallen, so that the forging wins it. The lesson has the Ancient Forge of the larger maps; its last card says how Extra Small differs.
- The card says which step of how many this is, what to tap and why. It stands below every screen, and Exit is always on it. Leaving keeps the progress; after coming back the card also offers Restart.
- The instruction and the ring follow the player into the city, battle and hero screens. On a screen that has no part in the step, they show the way back.
- A step ends when the campaign has reached its result, however the player got there. The lesson does not check taps.
- Nobody gets stuck. If the hero has fallen, or the same tap has had no effect three times, Next goes back to the campaign as it was when the step began. If that step fails again, it goes back one step further each time, and the card offers Restart.
- The lesson uses ordinary game commands. Its only exception is a rival who does nothing on its turn.
- The words fit touch and mouse.
- The Game Guide takes its numbers from the engine and explains what the lesson leaves out.

## 7. Tests and evidence

| When | What runs |
| --- | --- |
| Every pull request | Engine tests; the fast iPhone tests |
| Pull requests that change the interface | Also the extended iPhone tests, and one campaign opening on iPad (portrait, landscape) and desktop |
| Nightly and on request | All of it, plus the large desktop, Android Chrome and a campaign on the Large map on every profile and an iPhone |
| Before a release, started by hand | The iPhone acceptance suite |

No test is repeated to make it pass. Engine simulations belong to the engine tests and are not repeated in browsers.

Reports say "emulated" for every browser profile. Tests on physical devices are the owner's, are listed separately and are marked as passed only when someone performed them. They do not block a release.

## 8. Saves

Campaigns saved by v0.14 and earlier continue unchanged, on the map they were started on.

## 9. City management, menu and place buttons

Owner requirements of 2026-12-23, from playing on a physical iPhone. Issues: #685, #686, #687, #688, #689, #682, #694 and #695. §9.1 to §9.8 are presentation only: no rule, price, restriction, confirmation or save changes. §9.9 adds one engine purchase that divides an order between hero and garrison; prices, reserves, capacities, restrictions and saves stay. §9.7 also lists the older rules this section replaces. The layouts are proposals until captures at the sizes of §9.8 confirm them.

### 9.1 One city screen (#685)

City Management (v0.13 §7.1) is the only screen for an own city. Every way in opens it on the tab the player asked for. The old construction screen, and the old recruitment screen for own cities, are removed once a written comparison shows that nothing is lost. Neutral recruitment keeps its screen.

**Holding opens the city (owner decision, 2026-12-30, #932; in 1.0.0).** Holding any square of an own city for half a second, with a finger or the left mouse button, opens City Management on the City tab, whoever is selected. It gives no order, moves nobody and selects nothing, and lifting the finger does nothing more.

**A double tap sends the hero (same decision).** With another hero selected that can walk there and has movement left for the first step today, a double tap on any square of the city sends that hero to its gate; with a hero in the gate, the exchange opens on arrival. With nobody to send, a double tap opens City Management, also when a hero stands in the gate, and leaves no route preview. This replaces the decision of 2026-12-23, by which only a double tap on the gate sent the hero and one on any other square opened the city.

Two taps within the double-tap time (450 ms) count together on any squares of the same city, also when the first one moves the view.

**A single tap stays as it was.** With another hero selected that can walk there, it shows the way, also to a hero in the gate (§5, Exchange screen). Otherwise a tap on the gate selects the hero in it, and, with no hero selected, a tap on a wall or an empty gate selects the city. A second tap after the double-tap time confirms the move as before, also when a third one follows quickly, and arriving at another hero opens the exchange.

**The hero screen** opens from the hero's portrait in the ribbon and from the Heroes carousel, also for a hero in a city, and by a double tap on a selected hero outside a city. In a merged army the portrait still steps through the heroes (v0.13 §4.1); the name row beside it and the carousel open the screen.

Back leads to where the player came from: the map, the hero screen or the Kingdom Report.

**Comparison before the removal (2026-12-23).** Read from the code of both sides.

| The old panels offered | Now |
| --- | --- |
| Building list with status, cost and days | Build tab: a card for each building |
| Purpose, effects, prerequisites, production, reserve limit | Building sheet; a missing prerequisite also leads to its own sheet |
| "Production paused" under occupation | Recruit tab: paused, and the day on which recruiting resumes |
| "Completed on Day N" for a military building | Building sheet (added with this change) |
| Work in progress and its last day | Build tab and building sheet |
| Start Construction and why it is refused | Build button and the reason above it |
| Treasury | Head of City Management |
| Troop picture, price, reserve, next batch | A row for each troop on the Recruit tab |
| Reserve limit as a number for each troop | Recruit tab says "Full" at the limit; the number is on the building sheet |
| Quantity and Max | Fewer, More and Max for each troop |
| Room and leadership, and what limits the purchase | The hero and garrison boxes and the note below the rows |
| Recruit All for the garrison or the visiting army | Select all, then one order: the hero first, then the garrison (#694) |
| Buy for Garrison while a hero is in the city | **Not offered.** The order fills the hero first (#694); the lanes below move them afterwards (#888) |
| Tavern | Tavern page of City Management |

### 9.2 From city to city (#686)

The header has Previous and Next, the city's name and its place in the list, for example "Riverford · 2/5". The order is that of the Cities carousel and wraps around. Only the player's own cities take part. With one city the arrows and the number are hidden.

- **The tab stays.** The garrison is on the City tab, so it stays in view as well. On the Tavern page, a city without a Tavern shows its City tab.
- **Everything shown is the new city's at once.** Chosen quantities, the army shown in the Recruit tab, an open building sheet, a held stack and open questions are cleared.
- **An order goes to the city on screen**, never to the one before it, however quickly the player taps.
- The new city's notices count as seen, as when it is opened from the map. Back selects the city shown last.

| | Phone in portrait | iPad and desktop (column of up to 645 points) |
| --- | --- | --- |
| Header, one row | Back as an icon, ‹, name with tier and position ("City · 2/5") on a second line, ›, gold and income | The same with "Map" or "Kingdom" written beside the icon |
| Below | Construction status, then the tabs | Small world map at the left, about 110 points high, beside construction status and tabs |
| World map | In an upper corner of the picture on the City tab, about 72 points, clear of every building. On the other tabs a tap on the name opens it large | Always visible |

Nothing needed for a decision or a purchase falls below the fold at 390x664.

### 9.3 World map in the city (#687)

A small picture of the whole world in its true proportions shows where the city lies. The city on screen has a gold marker, larger than the others; the player's other cities have plain ones. It works on every map size and on generated maps.

**It shows only what the player knows.** Unexplored land is hidden, remembered land looks remembered, and nothing unknown can be read from it: no city, hero, site or relic.

A tap opens it large, as a blocking window (§9.4). There a tap on another own city shows that city and keeps the tab. It is drawn again only when something changes.

As built: one pixel for each known square, not the painted far view of §3, because the painted picture belongs to the adventure map and is prepared over several frames. On a phone the small map lies in an upper corner of the city's picture, 48 to 72 points large, clear of the buildings; on every tab a tap on the city's name opens the large one. On larger pages it stands beside the construction status and the tabs, 110 points large.

### 9.4 Blocking windows: one rule (#688, #689)

A window is **blocking** when the player has to answer or close it before the game goes on: the menu, questions, sheets and enlarged pictures. Hints, gain notices and the tutorial card are not. For every blocking window:

1. **Only the window gets input.** The game behind it is dimmed and receives nothing: no tap, double tap, swipe, drag, pinch, wheel or key; no hero, city, carousel, ribbon, dial, place button or End Turn.
2. **The same holds for a keyboard and a screen reader.** Focus stays inside the window, and the browser's accessibility list holds only the window.
3. **A gesture belongs to where it began.** The one that closes a window ends with it, to the last finger, and never reaches the game. One that began on the map before the window opened does not continue afterwards.
4. **Closing changes nothing.** Camera, selection, route preview and campaign stay as they were, and focus returns to the control that opened the window.
5. **It fits what is visible.** The whole frame is inside the visible area and the safe areas, also when the browser's controls appear or go. The title and the way out are always visible; what does not fit scrolls up and down by touch and wheel, never sideways. Text and touch targets are not made smaller to fit.
6. **The way out.** Escape does what the harmless answer does. A tap outside closes a window that only shows or offers something, such as the menu. It does not answer a question that needs a decision.
7. **What is hidden rests.** Nothing behind the window is updated without need.

One shared piece of code provides this: `scripts/ui/blocking_window.gd`. New windows use it. The menu, the large world map, the building sheet and the rival's turn do; a rival's turn cannot be left early. The Crown Relics and Excavation Site questions are windows of the engine, which block by themselves; the accessibility list holds only their text and answers.

The card of the Guided Tutorial stays usable below a blocking window.

### 9.5 The menu (#688)

The menu is a blocking window. It opens at the upper left, by its button, in the Raven Crown style, with a fixed header and Resume, which closes it. A tap outside closes it. Every command can be reached and pressed, the last one included, and a drag that begins on a command scrolls and presses nothing.

On a phone it is nearly as wide as the screen and as tall as its content or the visible height allows. On iPad and desktop it is a panel of about 360 points under the button.

**A command closes the menu.** Coming back from the screen it opened leads to the map, not to the menu.

**One menu, one tap.** Everything a player looks for while playing is in this menu; there is no second Campaign screen. Resume stays in the header and is the gold button. Save Campaign, Load Campaign, Settings and the Game Guide come first and never need scrolling on a phone held upright; then the places, the orders, the Journal and Main Menu, and on seeded maps the seed. Saving asks for a slot, says on the map that it worked and leaves the player there; a save that failed offers to try again. A failed autosave is told beside Save. Main Menu with unsaved progress offers Save and Leave (default), Leave Without Saving and Cancel. New Campaign is on the main menu. A lesson has Settings and the guide, but no saving, and keeps its own way out. `menu_acceptance.gd` checks it.

**The game ends where the visible page ends.** When the browser shows less of the page than it laid out, for example under its own controls, `web/bootstrap.js` makes the game that much shorter (`visualViewport`). While the page is zoomed in, the height stays as it is.

**Small windows (0.17.3, #850).** Confirmations, the gain card, the unit card, level-up, rewards, capture, the end-of-turn warning, Army Power, hero ranks, the Crown and dig questions, the rival-turn banner, the hand-over and the ending are night blue with gold headings and at most one gold answer. `RealmUi.window_style()`, `raven_dialog.gd` and `confirm_dialog.gd` hold the look; `small_windows_look_acceptance.gd` checks it.

**Battle and reports (0.17.5, #852).** Attack and offer questions, the battle report, the day report, the Journal, the Watchtower and the story before a campaign use the same pieces. On a phone held sideways the battle report puts title and outcome in one row, all buttons in another, and shows smaller troops, so every button is on the screen; in the Guided Tutorial it leaves out the battlefield there to make room for the lesson card. `battle_look_acceptance.gd` checks it.

**One look (0.17.8, #854).** `RealmUi.theme()` is the default theme, so a control that no screen styles is night blue too. The city, its building sheet and the tavern lost their last parchment and brass. The painted oak, parchment and toolbar, and the code that drew them, are gone. `city_look_acceptance.gd` checks these screens and the default theme.

**Map controls (0.17.6, #853).** The top bar, the strip of the selected hero or city, the Heroes and Cities lists, the movement dial, Full Map and the place buttons, the world map window and the lesson card of the Guided Tutorial are night blue with gold words; End Turn is the one filled gold button. A direction that can be taken has a gold edge, a blocked one is dim. Sizes and places did not change. A row of an open choice list is as tall as a finger. `map_look_acceptance.gd` checks it.

**Exchange (0.17.4, #851).** Exchange, Garrison and Split army use the same pages, plates and item tiles as the hero screen; the light tile variant is gone. A place that takes the chosen thing has a light green frame. `exchange_look_acceptance.gd` checks it.

**Hills and starting (0.17.7, #859).** Hills are drawn with their own ochre ground, never as meadow, so a square that looks like grass costs one movement point; costs do not change. A new campaign starts without a question, also when it replaces the autosave (0.27.0, #920); loading a save asks a plain yes or no (#910) and still defaults to No.

**Holding a map square (0.17.12, #875).** A finger held still on the map for half a second opens a note near it: the terrain and what a step onto the square costs, straight and diagonal, for the selected army (a watchtower approach says straight only, a wall Impassable); a city, watchtower or known site; what a shrine or similar place gives and whether the selected heroes have used it; and Army Power as far as scouting shows it. An unexplored square says only that, and one out of sight says Last seen. Lifting the finger closes the note and does nothing else. Moving the finger or adding a second one closes it too. Since 1.0.0 (#932) holding the left mouse button does the same, and an own city opens City Management instead of the note (§9.1); rival and neutral cities keep the note.

**From obelisk to burial site (0.18.0, #883).** Once the burial square is known, and until the relic is dug up, tapping an obelisk the player has read shows that square, as Burial Site does. Tapping the same obelisk again acts on it as usual, and so does the first tap when one of the player's armies stands there. The lesson does not use this.

**Browsing heroes (0.18.2, #887).** With two or more heroes, the hero screen has arrows beside the name, and a sideways swipe over the hero's details does the same. They go through all heroes of the kingdom in the order of recruitment, across armies, and start again at the end. The map selection follows. When several heroes share an army, the screen also names the leadership of the hero shown.

**Recruiting in the Kingdom Overview (0.18.2, #887).** A city's card has Recruit All with the price and the gold left afterwards. It fills the visiting hero first and then the garrison, by the rules of 9.9. If gold is short, cheaper troops come first. If gold or room does not cover everything, the button says how many of the ready troops it buys. The order is checked again when it is given; if it has changed, nothing is bought. The filters All, Recruit, Build and Both show how many cities they match. After Recruit All, that city stays in the list until the filter or tab changes or the overview is opened again.

**Story introduction (0.26.0, #898; every campaign since 1.0.0, #923).** Every new campaign opens with six paintings and their captions, which can be skipped on any of them; loaded saves and the tutorials do not. In Hot Seat it plays once, before the first player's turn. The pictures turn by themselves after 5 seconds or the time to read the caption, and the last waits (#927). Skip asks in a window (§9.4) whether the story shall open the next campaign too; Settings has the same choice, a preference of this device, on by default. Saves hold nothing about it. The Legend always replays it with Watch the Story. The campaign does not change and End Turn stays blocked while it is open. It covers the game under a rule of its own, as the start menu does: only its two buttons, or the window of Skip, can be used. Text, controls and motion are in [PRESENTATION.md](../PRESENTATION.md#illustrated-introduction).

**Look (0.17.1, #837).** The menu and the screens around a campaign (New Campaign, Saved Games, Settings, Hall of Fame, How to Play, the Game Guide and the Legend) use the night-blue and gold pieces of `RealmUi`, as the management screens do. One filled gold button is the main action; a chosen option turns gold. Since 0.17.2 the main menu itself shows the approved Sword design (#787): the title in the sky of Last Light Valley, plain words without plates, and one sword under the main action. Its Hall of Fame button wears the shared look where it stands in Settings. `tests/menu_look_acceptance.gd` checks that no wood, parchment or brass plate is left on them, that nothing leaves the screen and that every button can be touched, at six sizes.

### 9.6 Place buttons at the movement dial (#682)

What a hero can do where it stands is offered by buttons beside the movement dial, on every map size. The engine decides what is possible; costs, restrictions and confirmations stay.

| Place | Buttons |
| --- | --- |
| Own city | Enter City; Recruit, when the city has troops to offer and is not under occupation after a conquest (opens the Recruit tab) |
| Dragon Lair, eagle site, other recruitment site | Recruit Dragons, Recruit Eagles, Recruit |
| Treasure chest | Open Chest |
| Known burial place, when the hero can dig today | Excavate |
| Ancient Forge, with a hero who can forge | Forge Crown |
| Anywhere, also without a selected hero, once every obelisk is read and until the relic is dug up | Burial Site |
| Another own hero in contact | Meet Hero |
| Shared square, or loot on the ground | Merge and the loot button, as today |

- **All that apply are shown**, in the order of the table, not only the first.
- They are right at once after a move, a selection, a purchase, digging, a battle and a new turn. A button that no longer applies is gone, and pressing it in the last moment does nothing.
- **Burial Site shows the place (#897).** The map draws back, flies to the burial site and comes down on it, and a ring closes in on the square; with reduced motion it goes there at once. The site has its own mark, just as bright in undiscovered land, and a diamond on the whole map. The Crown Relics window has the same button (after the dig, on larger maps, for the Ancient Forge), and so has a tap on any visited obelisk. It uncovers no land: a hero has to go closer before a way is known.
- **They do not depend on the dial.** The dial is closed at first; the buttons are there whether it is open or closed.
- **Recruit in a full city (1.0.0, #936).** A city is full when troops are waiting and not one of them fits, neither in the garrison nor with an own army that stands in the city. Room counts for each kind of troop: at 35/36 with only Cavalry waiting the city is full, with a Spearman it is not. A visiting hero with room keeps the normal look; a lack of gold does not count; an occupied city is not called full. Recruit is then gray in all four places, from one engine query: this button and the one on the kingdom's city card say "Recruit · Full", the Recruit tab in the city and the count on the Cities list keep their number in gray, and a screen reader hears "Garrison full". The gray is solid and differs from a button that is off, for it still opens the Recruit tab, where the player sees why and can make room. The open tab stays gold. Neutral recruitment and the Recruit filter of the Kingdom Report do not change.
- They stand above the dial in the lower right corner, within reach of the thumb: one column, two when there are more than three. They cover neither a direction of the dial nor the selected hero's square; the group steps aside as the dial does today. Where neither the corner nor a place beside or above the square is free, it stays in the corner and covers the square, for example in a window of 390x550 with the dial open and four or five buttons. On a map too low for that (#862), such as a phone held sideways, the place buttons, Map and the compass stand to the left of the dial instead; there they keep the lists, the strip and End Turn free, and cover the hero's square only where nothing else is possible. `low_screen_acceptance.gd` checks it at 844x390, 667x375 and 568x320.
- **The menu loses only true duplicates.** A command leaves it when a place button does the same in every case. Digging is possible on other squares than the known burial place, so Excavate stays in the menu for those. Visit, Collect and Resurrect stay in the menu unless they get a place button too.
- The question at the dig site and the offer to recruit after a battle, both from #682, are part of this.

### 9.7 What leads where

| Input | Result |
| --- | --- |
| Tap an own hero, in a city or not; no other hero selected, or none that can walk there | Selects it |
| Tap an own hero, in a city or not; another hero selected that can walk there | Shows the way to it |
| Tap a wall of an own city, or its empty gate; no hero selected | Selects the city |
| Tap an own city with an empty gate, hero elsewhere selected | Shows the way there |
| Second tap on an own city after more than 450 ms, way shown | Moves the hero; at another hero the exchange opens (§5) |
| Second tap on another hero outside a city, way shown | Moves the hero; the exchange opens (§5) |
| **Hold an own city for half a second, any square, finger or left mouse button** | **City Management, City tab** |
| **Double tap on an own city, any square; no other hero selected, or none that can set out today** | **City Management, City tab**, also with a hero in the gate |
| **Double tap on an own city, any square; another hero selected that can set out today** | **Moves that hero to the gate**; at another hero the exchange opens (§5) |
| Double tap on the map on the selected hero outside a city | Hero screen |
| Portrait in the ribbon, one hero; double tap in the Heroes carousel | Hero screen |
| Portrait in the ribbon, merged army | Next hero of the army; the name row, 44 points high on a phone held upright, or the Details button on a wider screen opens the hero screen (#862) |
| Menu: "Manage" with a city's name | City Management, City tab |
| Menu: the same button for an army in the field | Hero screen |
| Double tap in the Cities carousel; Enter City | City Management, City tab |
| Build, from any screen | City Management, Build tab |
| Recruit for an own city, from any screen | City Management, Recruit tab |
| Tavern, from any screen | City Management, Tavern page |
| Recruit at a neutral site | Neutral recruitment |
| Previous, Next, or a city on the large world map | That city, same tab |
| Back in a city | Map, hero screen or Kingdom Report, wherever the player came from |
| Menu button | Opens the menu |
| Resume, Escape or a tap outside the menu | Closes it and nothing else |

**Older rules this replaces**

| Rule | Now |
| --- | --- |
| v0.9 §2.1 rule 3, v0.10 §3: a double tap on a hero opens the hero screen | On the map, not when the hero stands in an own city: the city opens, unless another selected hero can be sent there (§9.1). The carousels (v0.13 §4.1) are unchanged |
| v0.9 §2.1 rule 2, v0.10 §4, TAD §7.1: a second tap on the same destination confirms the move, also a quick one | Unchanged, also on every square of an own city |
| §5, Exchange screen: a hero is sent to another hero with the same two taps as any move | Unchanged, on every square of the city |
| v0.13 §7.1: the header has Back, name and tier, treasury and income | Also Previous, Next, the position and the world map. On a phone Back is an icon; its accessible name says where it leads |
| v0.13 §7.1 as built: cities are changed only on the map | Also in the city |
| §3: no permanent small map | Still true for the adventure map. The small map is in City Management |
| §5: Build and Tavern are on the city screen | Unchanged. Open City on the hero screen leads there |
| v0.10 §3: secondary actions are in the menu | Actions of a place are at the dial (§9.6) |
| TAD §16.8, §25.2, §26.2 and §41.5, v0.8 management, v0.9 §5.1, v0.13 §7.1 and the recruit contract: one destination, chosen by the player; Recruit Selected and Recruit All | In a city the hero comes first, then the garrison, in one purchase (§9.9). The existing engine functions stay |
| §2: nothing needs a keyboard | Unchanged. Escape and Tab are an addition |

### 9.8 Acceptance

Each issue is checked at 375x667, 390x844 and 430x932; at 390x664 and 390x553 for the height Safari's controls leave, also changing while a window is open; on a supported iPad in both directions; in desktop Chrome; and on all four map sizes. The tests cover at least:

- double tap on the gate and on another square of a city, with a hero in the gate and without, with and without another hero selected; holding a city with a finger and with the mouse; and the hero's portrait;
- the right tab from every Build and Recruit shortcut;
- changing cities, and which city a purchase reaches;
- the position of markers on the world map, and that it gives away nothing unknown;
- reaching and pressing the last command of the menu;
- every kind of input against an open window, and a tap that closes it;
- several place buttons at once, and buttons that no longer apply.

These run in emulated browsers and in the engine tests, by the tiers of §7. The owner's check on a physical iPhone is recorded separately and only when it was done.

### 9.9 Recruiting in a city (#694, #695)

Owner decisions of 2026-12-23. **Troops join the hero in the city first, up to the leadership limit. The rest join the garrison.** It is one purchase, and there is no destination to choose. To strengthen a city, the player moves troops to the garrison afterwards.

1. The amounts start at 0. The player sets them with minus, plus and Max, or fills in everything possible with **Select all**, which spends nothing.
2. Two boxes, the hero's and the garrison's, show at once which troops each gets and how much room is left.
3. One button names the number and the price, for example "Recruit 31 · 1375 gold". Everything is bought, or nothing.

**How much one troop takes.** Every troop takes a fixed amount of a hero's leadership, and the same amount of a garrison's room: Spearmen 1, Archers 2, Cavalry 4, Giant Eagles 6, Ballista Squads 12. Each row shows it under the price, as the Leadership crown and the number. The same crown stands before "Leadership" and "Room" in the two boxes. While nothing is chosen and nothing else has to be said, the line under the boxes explains it; without a hero, the garrison's box does. The number is the size of one troop and does not change with the amount chosen; the boxes show what the whole order takes. Where the boxes are small, on a narrow phone and in landscape, they show the crown and the numbers without the word; a number is never cut off. A screen reader always hears the full words, and for every troop "Each takes 12 leadership or garrison room".

**Who gets what.** The hero takes the strongest troops first, in the game's order: Ballista, Eagles, Cavalry, Archers, Spearmen. Only whole troops join, and smaller ones may fill what a larger one leaves. When gold is short, the hero is filled first. If the new troops make him slower, the screen says so before payment: "Aldric will move 6 a day, not 8." Anything else is then said briefly, to keep the list in view: "Gold is short.", "Both are full." or "Room is short." The plus buttons that are off show which troops are meant.

- A side that is full, or over its capacity, gets nothing; the other still does.
- Without a hero in the city everything joins the garrison, and the screen says so.
- With several armies in the city, the selected one is served, or else the first. A tap on the hero's box shows the next. A merged army counts as one, with its common leadership.

The engine gives every number, including the split; the screen calculates none. Prices, reserves, capacities and restrictions do not change, nor does how the computer opponent buys. Neutral sites keep their screen: there the hero is the only destination.

**The same on the other screens (#698).** Neutral recruitment shows the crown and what one troop takes below the price. In the exchange and the garrison, the line about a tapped stack says it too. A hero has Leadership and a garrison has Room on every screen. The Recruit tab, neutral recruitment and the exchange show both with the crown.
