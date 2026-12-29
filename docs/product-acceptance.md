# Product acceptance (v0.11)

Comprehensive, automated product acceptance for the iPhone portrait build. It is **separate from routine CI**: PR validation keeps the existing fast/extended tiers, and the iPhone CI config ignores `tests/web/acceptance`.

**Scope:** iPhone portrait only, emulated WebKit at 375x667 and 430x932. Nothing here is physical-device acceptance. #463 (owner on a real iPhone) stays open until the owner records device, iOS version, build SHA and outcomes.

## Running it

```powershell
powershell -NoProfile -File tools/build-web.ps1      # builds build/web and the fixtures' export
npm run test:acceptance                              # both sizes, no retries
node tools/acceptance-report.cjs                     # test-results/acceptance/report.md and report.html
```

Fixtures come from `tests/fixtures/generate_browser_campaign_save.gd` (the same generator CI already runs, now also writing `combat-preview.save`). Against the deployed site: set `WARLORDS_WEB_URL` and `WARLORDS_EXPECTED_SHA`. On GitHub: run the **product-acceptance** workflow (`workflow_dispatch`); it uploads the report and screenshots as an artifact.

## What is covered

| Spec | Covers | Authoritative assertions |
| --- | --- | --- |
| `campaign.spec.cjs` day 1 | recruitment (army and garrison), troop transfer, construction, tap movement with route preview, relic pickup (artifact), hero and army details | Menu > Campaign > Save Campaign writes the game's real browser save; it is decoded from IndexedDB before and after every action (gold, troops, garrison, reserves, queue, hero tile, equipment) |
| `sites-artifacts.spec.cjs` | artifact management (Unequip, Equip, Transfer to another hero) and all four improvement sites (Fountain already visited, Ranger's Lodge +1 scouting, Library +200 XP, Warrior's Academy +5 leadership), each applied once on arrival to every hero of the army, without a question | showcase fixture; the confirmed save is decoded before and after every step (equipment, backpack, scouting, experience, leadership, visited sites) |
| `tests/web/hero-artifacts.spec.cjs` (runs before merge in CI, not in this suite) | hero screen artifacts by real touch at 390x844 and 375x667: drag to wear, swap and take off, tap then tap the place, hand over by dragging and by Give, Crown relic marks, touch sizes | the item names each place shows after every move; the confirmed save of both heroes at the end; the screen again after a reload |
| `tests/web/exchange.spec.cjs` (runs before merge in CI, not in this suite) | exchange screen by real touch at 390x844 and 375x667: Meet Hero, drag troops without holding first, drag by mouse, Divide, artifacts by dragging and by tapping, opening on arrival, touch sizes | the stacks and artifacts each army shows after every move; the confirmed save of the other hero at the end |
| `campaign.spec.cjs` multi-turn | five days through two-seat hot-seat turns, income per day, Tavern hire | day, gold (+200 per round), hero count, `previously_recruited` |
| `tutorial.spec.cjs` | all 43 Guided Lesson steps by real touch, re-entry and restart | every tap must visibly advance the lesson |
| `combat-preview.spec.cjs` | direct attack, adjacent guarded square, route interrupted by combat, ordinary movement (#503) | crossed-swords pixels at the battle square, save unchanged by previews, battle count, hero tile |
| `touch-visual.spec.cjs` | first-tap response times (strict taps on the city card, three building plots, hero card and tiles), edge clipping, HUD contrast, terrain share, **map viewport share >= 70% of screen height** | strict taps, pixel metrics, the board rectangle the game publishes on its accessibility mirror (`data-map-viewport`) |

Combat and the showcase fixture (four sites, an adjacent army) are also exercised by the existing `final-screens` and `portrait-acceptance` suites and by the headless engine suite; the acceptance suite reuses those fixtures instead of duplicating them.

## Skipped tests

The earlier report showed two skips. They came from `combat-preview.spec.cjs` generating one test per iPhone size in every project and calling `test.skip` for the non-matching size, so each project skipped one test that never applied to it. The spec now generates one test per project and reads the size from that project's viewport; a missing fixture is an assertion failure, not a skip. The report lists skips explicitly and expects none.

## Requirement status in the report

The generated report separates **passed**, **failed**, **skipped**, **open defects** and **physical-device-only** requirements (`findings.json`, `physical_device_only`). A green workflow is not acceptance: any open defect makes the report FAIL, and physical-device items are listed but never claimed.

## Map share and the larger phone

The `Adventure map` mirror region is a 1 px accessibility node, so its box says nothing about layout. The game therefore publishes the terrain board's rectangle as fractions of the window in `data-map-viewport`, and `touch-visual` asserts the height fraction is at least 0.70 at both sizes (measured 0.86 at 375x667 and 0.88 at 430x932). The direction pad appears only once a hero or city is selected, so the map owns the space until then. The extra height of the larger phone becomes more rows of map and larger touch targets; terrain inside the viewport can be fog (unexplored land), which looks empty on a fresh campaign.

## Design rules

- **Two input layers on purpose.** Real touch (`page.touchscreen.tap`) for player-facing input, each followed by a strict check that the screen or state responded. Semantic activation through the game's accessibility mirror for flows whose point is the rules outcome, so a layout shift cannot mask an engine defect.
- **Ignored taps fail.** `strictTap` taps once, requires a pixel change, and never retries. Playwright `retries` is 0.
- **A slow machine is not a slow game.** The time `strictTap` returns includes its own screenshots, their comparison and at least 650 ms of fixed waits. The touch report lists the screenshot part of every tap (`shots`, `shotMs`). `node tools/measure-tap-response.cjs <web build folder> [runs] [--load=N]` measures the game's own answer, from touch to first changed frame, without screenshots (#594). It reads the picture back after every frame, so its figure is an upper bound (`readMs` is the cost of one reading). A `null` response or a `skipped` entry means no answer was seen: the tool measures, it does not pass or fail. The limit of 2,500 ms (6,000 ms on hosted runners) applies to the time `strictTap` returns and stays.
- **State before screenshots.** Screenshots are captured after the state assertion, at both sizes, into `test-results/acceptance/<size>/`.
- **No gameplay changes.** The harness only drives and observes the game.

## Independent visual review

After a run, a separate reviewer (a fresh multimodal agent with no knowledge of the implementation) compares the captured screenshots with the approved mockups in `docs/evidence/v011-mockups/` and the TAD, and records findings in `docs/evidence/v011-acceptance/visual-review.md`, which the report embeds. It checks clipping, readability, touch-target size, map use, graphical consistency and mockup parity.

## Physical iPhone automation: options (no purchase made)

Playwright's WebKit is its own build; it cannot drive real iOS Safari. Real devices need WebDriver tooling.

| Option | What it gives | Requirements and cost notes (verify before buying) |
| --- | --- | --- |
| **Appium + XCUITest on an owned iPhone** | Real Safari (web context via the WebKit inspector proxy) and native taps; W3C touch actions at coordinates | A Mac with Xcode, an Apple developer signing identity for WebDriverAgent, the device attached by cable. Software is free; needs Mac hardware and maintenance. |
| **BrowserStack (Automate / Live)** | Real iPhones in the cloud, Appium or Selenium, screenshots and video | Paid subscription per parallel session; free trial exists. |
| **Sauce Labs Real Device Cloud** | Same model, Appium | Paid; trial available. |
| **LambdaTest real devices** | Same model, Appium | Paid; limited free minutes. |
| **AWS Device Farm** | Real iOS devices, Appium tests, pay per device minute | Pay as you go with a small free-minute allowance; fits occasional release-candidate runs best. |
| **Xcode Simulator + safaridriver** | Simulated iOS Safari only | Free, Mac only, **not** physical-device evidence. |

**Fit for this project.** The game is a Godot canvas, but it already exposes a DOM accessibility mirror (`#wotlc-visible-controls`) and a browser-confirmed save in IndexedDB. A real-device run could therefore drive Safari through Appium, tap by coordinates (the acceptance layout tables already exist for both phone classes), and read the same authoritative save through the web context. The `campaign` day-1 flow and the tutorial are the best first candidates.

**Recommendation.** Start with a short proof on one owned iPhone plus a Mac (free software), or an AWS Device Farm trial for occasional release-candidate runs. Decide on a paid cloud only after that proof. This needs owner approval before any account or purchase; none has been made.

## Known limits

See "Remaining uncertainties" in the generated report. In short: emulation only, synthetic touch events, canvas map share not directly measurable, and mirror-based activation for outcome-focused steps.

## v0.13 Raven Crown profile (primary: iPhone 14, 390x844, Extra Small, Blue Kingdom vs automatic Orange Kingdom)

**Map HUD input rules.** A touch is tested against the carousels, chips, ribbon and buttons first and the map second, so a swipe that starts on a carousel scrolls only that carousel and never pans the map, selects a card or moves a hero. A hero or city card selects and centres on one tap and opens its details on a second tap within 450 ms. While a previewed route or its crossed swords lie beneath a carousel, that carousel shrinks to one chip; tapping the chip opens it again for that route.

Run the reference profile with `npm run test:acceptance:primary`; the suspended sizes (375x667, 430x932) run with `npm run test:acceptance:compat`, or from the **product-acceptance** workflow (`workflow_dispatch`, input `profile`: primary, compat or all). All of it is emulated WebKit. Physical-device approval stays with the owner (#463).

| Spec | Covers |
| --- | --- |
| `v013-default-campaign.spec.cjs` | New Campaign with its default choices reaches the first turn, and the rival plays without a handoff |
| `v014-start-screens.spec.cjs` | Every start screen opens, fits, has 44 pt controls and leads back; the chosen kingdom reaches the saved game; choices are remembered; replacing another campaign's save asks first and Keep It keeps it |
| `v013-hud-acceptance.spec.cjs` | Screenshots at 390x844 of the initial campaign, a selected hero with six slots, the hidden and expanded movement dial, Hero Details from the portrait, both carousels overflowing (five heroes, four cities, chevrons), the movement frame at 0, 1, 3, 6, 9, 12 and 15 MP and default, minimum and maximum zoom; a real swipe on the hero carousel (it scrolls, the map does not) and a carousel that becomes a chip while the previewed route lies beneath it, through several pans. Every screen is audited from the rectangles the game publishes: nothing clipped or off screen, every enabled control at least 44x44pt, no overlapping controls |

The showcase screens come from the deterministic `raven-showcase.save` fixture (`generate_browser_campaign_save.gd`): the Extra Small map with its northern half explored (river, bridges, roads, forest, mountains, snow), three extra owned hamlets and seven heroes whose remaining movement is exactly 6, 12, 1, 9, 0, 15 and 3 points. It is a test fixture only; the shipped scenario, its balance and fog are untouched.

Screenshots are written to `test-results/acceptance/390x844/` and attached to the Playwright report.
