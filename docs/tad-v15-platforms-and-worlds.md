# TAD v0.15 — Platforms and Worlds

Owner goal of 2026-12-23, epic #641. This amendment takes precedence over v0.14 and earlier versions only where it says so. Everything else stays in force, including the v0.14 rules for rival Human kingdoms.

## 1. Scope and owners

| Area | Agent | Issues |
| --- | --- | --- |
| Rules, computer opponent, map generator, Army Power calculation, headless simulations | A2 | #646, #647 |
| Hero, army and battle presentation | A3.1 | #650, #651, #652, #654, #655, #658 (engine query), #659, #660, #661 |
| Platforms, map view, tutorial, browser tests, this document, integration and release | A3.2 | #642, #643, #644, #645 |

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

**Choosing a map.** New Campaign offers all four sizes. Extra Small is one fixed map. The others are generated, so every campaign gets a new one, and every kingdom but the player's is a computer rival of the chosen difficulty.

**View.** Every size follows the same rules: choosing a hero or city brings it into view, the view never leaves the map, and the player can zoom out until the whole map is visible. Settlements, gates, roads, rivers, bridges, neutral armies, artifacts and terrain look the same on every size.

**Finding the way.** Maps larger than Extra Small have one more button, Map. It shows the whole map, where known cities are squares and visible heroes are discs in the color of their kingdom. A tap there goes to that place and gives no order; the button leads back to the hero. The selection stays. The lists of heroes and cities remain the main way to go somewhere. There is no permanent small map.

**Places (#682).** A hero who stands in an own city, on a chest, at a recruitment site or at the dig site gets a button for it on every size: Enter City, Open Chest, Recruit, Excavate. At the forge a hero with every relic gets Forge Crown, which still asks before it wins. A hero who reaches the dig site too late in the day is asked whether to stop there. After winning a recruitment site the offer to recruit opens at once.

**Speed.** Moving the map must stay fluent on the largest one. Drawing cost depends on what is on screen, not on the size of the map. Nothing is drawn while nothing changes, which saves battery.

**Campaign maps (#647).** Use `GameState.new(first_player, match_seed, scenario_id)`. Extra Small (`extra_small`) and the authored Small (`small`) have fixed geography. Generated Small (`seeded_small`) mirrors its two starts. Standard (`standard`) and Large (`large`) use seeded terrain in four and six regions respectively. Browser fixtures use seat 1 and seed 42, with seed 17 for a second generated layout. Keep the scenario ID alongside the seed.

- Every settlement occupies nine cells with one gate facing the road network. Ground routes around walls connect the gates, all sites and the dig tile. A crossing is road terrain between opposite water cells. Bridges cost road movement and require no special command. The display checks only known neighbors.
- Each campaign has the required surface relics, a separate burial tile, enough fragments and a neutral Dragon Lair. Each generated start has a hamlet within two movement points. Extra Small checks possession of the relics. Other sizes require forging.
- New snapshots record `generator_version = 1`. Missing metadata means version 0. The saved terrain, locations, settlements and burial tile remain authoritative. Loading never regenerates geography from a seed. Increment the generator version when changing layout generation.

**Loot and excavation (#664).** On every size, battle spoils enter the backpack without changing equipment. Automatic pickup stops at 12 backpack items. The player can collect the remainder explicitly. If a second defender holds the square, overflow stays on the winner’s square. A player-controlled hero pauses at a revealed dig site. The Extra Small Crown victory exception remains unchanged.

## 4. Army Power

**Army Power (#646)** is the geometric mean of opening attack and effective health, rounded once to the nearest integer. Effective health sums each combatant's HP times its battle durability factor. This estimates how much damage a force deals while absorbing incoming hits. Doubling an identical troop force doubles its unrounded power. Each hero fights personally. For each troop bonus only the strongest commander applies, including class, learned bonuses, rank and equipped artifacts. Experience counts through its actual combat benefits only. Walls, siege bonuses, terrain and luck are excluded. The colored battle forecast answers "can I win?" because opponents, casualty order, fortifications and rolls matter. There are no relative strength bars.

- `GameState.army_power(player, army_id)` and `garrison_power(player, gate)` read the active player's army or stationed troops alone. Missing or unauthorized queries return `{}`. Results have integer `total`, floating-point `attack` and `durability`, `by_troop` keyed by type (count, attack, durability), and `heroes` (hero_id, attack, defense, hp, durability). Sum attack and durability separately. The contributions already include bonuses. `attack_detail` and `defense_detail` explain troop_bonus and optional commander using the [battle fields](battle-events.md).
- `known_army_power(player, tile)` returns `{low, high, exact, remembered: false}` for a visible hero-free opponent with known troop types. Endpoints use only the disclosed count bands. Otherwise return `{}`, including remembered sites and forces with heroes whose equipment scouting never reveals.
- All three queries return fresh data without advancing randomness. No score is saved.
- This replaces the previous field strength scale. `army_strength` returns the same total at scale 1 for management and transfer receipts. `settlement_defense_strength` remains a separate situational rating of the defending force with walls and siege bonuses on its historical scale.

## 5. Battle and hero presentation

### Battle rounds (#650)

The battle screen shows each round as the engine recorded it. The attacker is on the left and the defender on the right:

1. **Attack bonus** and **Defense bonus:** the bonus applied to the troops in that round. City Walls are named separately, because they add a fixed amount of defense for everyone behind them.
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

**The army is visible as soon as the screen opens**, on every supported screen from 375x667, in the field and in a city. The order is: hero (portrait, name, class, level, experience, movement), the four values, **army**, equipment, backpack, and one line about the chosen item or stack. The army row has six places; its heading shows leadership used and available, and Army Power (#651). The backpack is one row, with an arrow when there are more artifacts than fit. Level Up stands by the portrait while a choice is waiting. Army, equipment and backpack fit on the screen together without scrolling. Abilities and the whole-army bonuses open from the portrait.

Artifacts are worn, taken off and handed to another hero of the same army on this screen, by the rules above; the other heroes of the army are portraits that accept a drop. The separate Artifacts screen, the Artifacts button and the "Give to" buttons are removed. "Forge the Lost Crown" moves here and appears only when the hero can forge it. It still asks for confirmation, because it ends the campaign. The help texts that say "Open Artifacts" point to the hero screen instead.

Tapping a stack shows its values and Disband. Disband asks how many with the same slider and still needs a confirmation, because it is permanent. The quantity, To Ally, Meet / Exchange, To Army and To Garrison controls are removed. In a city the hero screen shows only the hero's army; the garrison, Build and Tavern are on the city screen. Merge stays one button.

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
- Eleven steps in six chapters instead of 43: exploring (a chest), battle (a patrol, a level-up), your city (going home, building, ending the turn, recruiting), two heroes (giving troops to the second hero), artifacts (the Sword, an obelisk) and victory (the last rival castle). The other way to win, with the Crown Relics, is explained at the end instead of played.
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
