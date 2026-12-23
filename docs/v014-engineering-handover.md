# v0.14 engineering handover

Working notes for whoever continues the rules, army management, performance or release work. The player-facing screens are in `v014-presentation-handover.md`. GitHub issues hold the evidence; this file holds what is easy to lose.

## Where things are

| Topic | Code | Rules and contract | Tests |
| --- | --- | --- | --- |
| Shared squares, Merge, Split (#599, #557) | `game_state.gd`, `army_split_panel.gd`, `main.gd` | TAD, base text and its v0.14 notes | `shared_square_acceptance.gd`, `v014-army-management.spec.cjs` |
| Battle forecasts (#562) | `combat_prediction.gd`, `battle_forecast(s)` and `engagement_prediction` in `game_state.gd`, taps in `main.gd` | `combat-predictions.md`, TAD v0.14 | `battle_forecast_acceptance.gd`, `combat_preview_acceptance.gd`, `combat-preview.spec.cjs` |
| Leading troop of a neutral army (#613) | `Guardians.leader`, stored with the observed landmark | TAD v0.14 | `battle_forecast_acceptance.gd` |
| Campaign choices (#609) | `campaign_choices.gd`, `faction_setup.gd` | TAD v0.13 §3.1, v0.14 | `campaign_choices_acceptance.gd` (all 12 combinations, with save and restore) |
| Extra Small Crown victory, loot bags (#615) | `_evaluate_xs_crown`, `collect_loot` in `game_state.gd` | TAD, Extra Small exception | `test_runner.gd` |
| Tap response (#594) | | `product-acceptance.md` | `touch-visual.spec.cjs`, `tools/measure-tap-response.cjs` |

## Things to know

- **Sharing a square is not merging.** Two armies on one square stay two armies, with their own movement and troops, until Merge. Merge is offered only on a shared square. Split is offered for any army with more than one hero.
- **A forecast never changes the campaign** and never draws from the game's random numbers. Up to 32 results are cached, keyed by everything the calculation reads. The cache is not saved.
- **Several guards fight one after another.** Each forecast assumes an army without losses, so two or more guards always ask, whatever the forecasts say.
- **Saves are version 12.** Older ones migrate on load. Orc sides, extra troop types and old hero data in old saves stay valid. An army with a seventh troop type gets a second page of troop slots; its page button is about 27 px high, below the 44 point rule, and only such saves show it.
- **The page creates the game's frame late.** `index.html` first checks the version, then adds the frame. A browser test that reloads must wait for a control the game publishes, not only for a hidden `#status`.
- **Do not time taps on a busy machine.** A screenshot takes 0.2–0.6 s on a quiet machine and over 1 s on a busy one. The touch check has a limit of 2,500 ms and no retry; its report shows the screenshot time.
- **Import files.** `godot --import` and the web build rewrite some `assets/**/*.import` files. Restore them before committing.

## Checking a release

1. `version.json` on the live site must show the commit of `main`.
2. Set `WARLORDS_WEB_URL` and `WARLORDS_EXPECTED_SHA` and run the acceptance specs one at a time with one worker. `npm run test:acceptance:campaign` plays a whole Extra Small campaign.
3. Fixtures come from `tests/fixtures/`. Regenerate them after a change of names, scenario or save format.
4. All of this is emulated iPhone WebKit. A real iPhone is the owner's part (#463).
