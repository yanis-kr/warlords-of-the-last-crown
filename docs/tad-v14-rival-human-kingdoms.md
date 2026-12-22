# TAD v0.14 — Rival Human Kingdoms

Approved product direction, issue #585. This amendment takes precedence over v0.13 and all earlier versions only where specified below. Retain the historical documents.

## Political identity and setup

Replace base §3, map setup race choices, and v0.13 default opponent and AI audit wording. Human is the sole civilization. Extra Small and Small have two seats, Standard four and Large six. Default colors in seat order are Blue, Orange, Green, Purple, Yellow and Rose. Preserve configurable distinct colors on larger maps. Name kingdoms by color ("Blue Kingdom", "Blue Capital"; Human is not part of the name) and bind banners to faction color. Integer faction IDs identify owners, enemies, vision, turns, elimination and victory. Controller settings independently select local play or existing computer difficulty. Both use the same legal actions. Default New Campaign starts Extra Small with Blue local and Orange automatic, without handoff. On Extra Small the player may instead be Orange, choose Easy, Normal or Hard, and let either side take the first turn; at least one seat stays local (owner, 2026-12-22, #609). Preserve hot-seat privacy.

## Forces and world

Replace racial equivalents in troop, production, building, guardian and practice tables and v0.13 portrait requirements. The shared regular tiers in order are Spearmen (`spearmen`), Archers (`archers`), Cavalry (`cavalry`), Giant Eagles (`giant_eagles`) and Ballista Squads (`heavy_shooters`). Keep all combat statistics, casualty order, flight, movement, leadership, prices, production cycles and caps. Optional neutral Dragon Lairs retain their guards and recruitment of Dragons (`dragons`), outside settlement production. Six display slots include Dragons. Never promote the movement-only wyverns key to a tier.

Convert both fixed and seeded worlds including practice and guided starts. Preserve map geometry, neutral ownership, join conditions, stock, guardians and rewards. Forest Encampment uses the shared roster and Wyvern Roost becomes Eagle Roost. Use Human Warlord, Warden and Ranger classes and existing seeded tavern offers, exclusions, prices and refresh. Preserve capture, occupation and construction. Victory of Steel requires eliminating all rivals. Victory of the Crown requires one living hero carrying all required relics and confirming forging at the Ancient Forge.

## Compatibility and delivery

Keep save v12 and earlier migrations. Grandfather historical Orc factions, names, settlements, taverns and mixed origin cohorts on restore without rewriting history or redistributing casualties. Reject unknown civilizations. Legacy Random setup resolves to Human. Origin is provenance only.

Agent 2 owns deterministic rules, scenarios and headless tests. Agent 1 retains Raven Crown art, shared atlas coordinates, provenance and gate fixes in #583. Agent 3 should adapt #584 showcase, manifest lookups and labels to Human visuals and faction banners. Dedicated new Orc portraits in #582 are obsolete for fresh campaigns. Retain legacy assets. No new mechanics, balancing, multiplayer, store release or art redesign.

Require deterministic coverage of all sizes, duplicate colors, controller rotation, same-civilization battle and capture, recruitment, legacy saves, production and both victories. Preserve #541 iPhone portrait-first 390×844 Extra Small automation and separate physical acceptance. Browser and visual acceptance remain presentation work.
