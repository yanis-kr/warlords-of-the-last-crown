# TAD v0.14 — Rival Human Kingdoms

> **History.** This file governs nothing. The rules of the game are in the [TAD](../TAD.md); [the archive](README.md) says where each section went.

Approved product direction, issue #585. This amendment takes precedence over v0.13 and all earlier versions only where specified below. Retain the historical documents.

## Political identity and setup

Replace base §3, map setup race choices, and v0.13 default opponent and AI audit wording. Human is the sole civilization. Extra Small and Small have two seats, Standard four and Large six. Default colors in seat order are Blue, Orange, Green, Purple, Yellow and Rose. Preserve configurable distinct colors on larger maps. Name kingdoms by color ("Blue Kingdom", "Blue Capital"; Human is not part of the name) and bind banners to faction color. Integer faction IDs identify owners, enemies, vision, turns, elimination and victory. Controller settings independently select local play or existing computer difficulty. Both use the same legal actions. Default New Campaign starts Extra Small with Blue local and Orange automatic, without handoff. On Extra Small the player may instead be Orange, choose Easy, Normal or Hard, and let either side take the first turn; at least one seat stays local (owner, 2026-12-22, #609). Preserve hot-seat privacy.

## Forces and world

Replace racial equivalents in troop, production, building, guardian and practice tables and v0.13 portrait requirements. The shared regular tiers in order are Spearmen (`spearmen`), Archers (`archers`), Cavalry (`cavalry`), Giant Eagles (`giant_eagles`) and Ballista Squads (`heavy_shooters`). Keep all combat statistics, casualty order, flight, movement, leadership, prices, production cycles and caps. Optional neutral Dragon Lairs retain their guards and recruitment of Dragons (`dragons`), outside settlement production. Six display slots include Dragons. Never promote the movement-only wyverns key to a tier.

Convert both fixed and seeded worlds including practice and guided starts. Preserve map geometry, neutral ownership, join conditions, stock, guardians and rewards. Forest Encampment uses the shared roster and Wyvern Roost becomes Eagle Roost. Use Human Warlord, Warden and Ranger classes and existing seeded tavern offers, exclusions, prices and refresh. Preserve capture, occupation and construction. Victory of Steel requires eliminating all rivals. Victory of the Crown requires one living hero carrying all required relics and confirming forging at the Ancient Forge. Extra Small is the exception (#615, base §2.2): a kingdom wins as soon as its living heroes together hold all three Crown relics, without a forge.

## Battle forecast on the map

Owner, 2026-12-22, #562. With an army selected, tapping an enemy always shows a forecast before anything can start. Tapping a square next to a known enemy shows that enemy's forecast together with the movement preview. This covers neutral armies, rival armies, guarded locations and defended settlements.

The forecast is one of six categories. Each has fixed words and a fixed color: Decisive Victory (dark green), Likely Victory (light green), Close Battle (yellow), Likely Defeat (orange), Crushing Defeat (red) and Unknown (gray). The first five are the engine's existing difficulty bands. Unknown covers poor scouting, an enemy that is only remembered, and a missing prediction. The map shows a small badge with crossed swords and the words beside the target, and outlines the target square in the same color. The badge moves below its target rather than cover the hint at the top of the map or the marker at the end of the route. There are no strength bars and no percentages, on the map or in the attack confirmation.

The engine supplies the category from scouted knowledge only. Changing the selected army recalculates it. A second tap confirms an attack. A likely or crushing defeat needs a separate "Attack Anyway". Showing a forecast never starts a battle. An army willing to join shows its forecast like any other; the second tap opens its offer, which also has Attack once the army is within reach. Walking past such an army shows no forecast for it, because it is no threat.

## Neutral armies on the map

Owner, 2026-12-22, #613. A visible neutral army is drawn as a figure of its highest-ranking surviving troop. The order from lowest to highest is Spearmen, Archers, Cavalry, Giant Eagles, Ballista Squad, Dragons. Rank beats numbers: one Dragon with 30 Spearmen shows a Dragon. This replaces the single generic monster picture and deliberately discloses the leading troop of a visible army, though not its numbers. The observation stores that troop, so a remembered square shows what was last seen there. An older save without it keeps the generic marker until the square is seen again. Guards of a site stand at its lower corner, so the site stays recognizable. Neutral figures stand on a gray stone base and carry no banner; kingdom armies are mounted heroes in their faction color.
### Kingdom Report (#561)

The report opens at the start of the player's turn and answers one question: what happened since I last played? It is one night-blue page with the day in the title face, the week below it and cards under four headings. A heading without news is left out.

1. **Battles:** each battle since the previous report, with the verdict from the player's side, the day and the opponent. A captured or lost city says so by name. A battle in the open is told by its direction from the nearest city in the report, within 10 squares, otherwise "in the field"; the map shows no square numbers.
2. **Heroes:** heroes who fell since yesterday and heroes who can level up.
3. **Treasury:** the treasury now, before, and the difference, with other income and expenses.
4. **Cities:** a card for a city with its income, finished buildings, new troops, hired heroes, occupation, and the building in progress with its finishing day, or "Ready to build" when the engine would accept a construction order. Cities with news come first, then those that can build. Two or more with neither share one card with their total income, names and buildings in progress; it has no arrow.

Every value comes from the engine's daily receipt or directly from the campaign state; the screen calculates no result of its own. A card with an arrow opens its city or hero, or shows the place on the map. A quiet day makes a short sheet and a busy one scrolls; Continue always stays on screen. The seal illustration is left out when Safari's bars make the screen short.

## Compatibility and delivery

Keep save v12 and earlier migrations. Owner decision #869 supersedes grandfathering and the asset retention decision in #822. Refuse campaigns containing Orc factions, heroes, settlements or troop origins without modifying the save or active game. Remove the dedicated artwork. Reject unknown civilizations. Legacy Random setup resolves to Human. Origin is provenance only.

Agent 2 owns deterministic rules, scenarios and headless tests. Agent 1 retains Raven Crown art, shared atlas coordinates, provenance and gate fixes in #583. Agent 3 should adapt #584 showcase, manifest lookups and labels to Human visuals and faction banners. No new mechanics, balancing, multiplayer, store release or art redesign.

Require deterministic coverage of all sizes, duplicate colors, controller rotation, same-civilization battle and capture, recruitment, legacy saves, production and both victories. Preserve #541 iPhone portrait-first 390×844 Extra Small automation and separate physical acceptance. Browser and visual acceptance remain presentation work.
