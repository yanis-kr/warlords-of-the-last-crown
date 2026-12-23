# TAD v0.15 — Platforms and Worlds

Owner goal of 2026-12-23, epic #641. This amendment takes precedence over v0.14 and earlier versions only where it says so. Everything else stays in force, including the v0.14 rules for rival Human kingdoms.

## 1. Scope and owners

| Area | Agent | Issues |
| --- | --- | --- |
| Rules, computer opponent, map generator, Army Power calculation, headless simulations | A2 | #646, #647 |
| Hero, army and battle presentation | A3.1 | #650, #651, #652, #654, #655 |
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

**Speed.** Moving the map must stay fluent on the largest one. Drawing cost depends on what is on screen, not on the size of the map. Nothing is drawn while nothing changes, which saves battery.

**Generated maps.** The contract between the generator and the screens is open: #647. It will state which sizes are generated from a seed, what every generated map guarantees, and how a saved campaign keeps its map.

## 4. Army Power

The engine calculates one number for an army or garrison, together with its parts. No screen calculates power. The contract is open: #646, with a proposal from the presentation side in its comments. The colored battle forecast of v0.14 stays the answer to "can I win?". There are no relative strength bars.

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

The hero screen shows one prominent number that opens to troops, heroes, abilities and artifacts. The hero ribbon shows the number where there is room. An enemy or neutral army shows power only as far as scouting allows, and nothing when it is unknown.

## 6. Tutorial

The Guided Tutorial and How to Play teach the game as it is now: Human kingdoms, moving and selecting, building and recruiting, Army Power, battle forecasts and what changes a battle, artifacts, hero levels and moving troops. A step is one short instruction next to the control it is about, and the player performs the step with the same input as in a campaign. The wording fits touch and mouse.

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
