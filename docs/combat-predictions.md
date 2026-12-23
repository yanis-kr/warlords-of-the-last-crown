# Combat prediction contract

Use `GameState.attack_prediction(player, tile, preview_seed)` on selection and again before contact. The seed defaults to zero. Keep it fixed across refreshes. The query accepts distant visible opponents and returns an empty dictionary for missing attackers, invalid turns, hidden or friendly targets and neutral offers. Check the matching `can_attack_*` command separately. Never use a prediction to authorize movement or an attack.

For #187, use only `enemy` for composition and hero information. This includes the combined settlement defense, with City Walls reported separately in `wall_defense`. An empty force means undefended. Use `GameState.known_protected_rewards(player, guardian_tile)` for known protected objects. Thresholds are provisional.

The query returns objects in coordinate order with `tile`, `kind` (a `GameState.Landmark`), `ultimate` and `remembered`. It reports categories, including recruitment sites and artifacts known to be Crown Relics, without names, amounts, troop reserves or other contents. A link is learned when both tiles are visible together. Previously learned links stay available as remembered observations until the faction sees a relevant change. Each observed guardian can list the shared object independently. Empty results mean the faction has no applicable observation. Reading or closing the preview changes neither the campaign nor combat RNG. Saves retain recorded observations. Earlier saves can discover links through scouting.

| Effective radius | Tier | Enemy observations | Estimates |
|---|---|---|---|
| ≤2 | Poor | Total in bands of 20, hero presence/count | Likelihood categories and loss risk |
| 3 | Basic | Per-type bands of 5, hero count | Broad percentages and total sampled loss range |
| 4 | Good | Per-type bands of 3, hero classes | Narrower percentages and losses per troop type |
| ≥5 | Excellent | Visible counts, classes, levels and trained troop bonuses | Finer percentages and losses per troop type |

Ranges are inclusive. Victory, defeat, mutual destruction and each friendly hero's survival are separate estimates. Percentage bands are rounded display ranges, not confidence intervals. They need not sum to 100. Casualties include all outcomes after recovery. Good and Excellent trim the outer 5% at each end. Label forecasts as estimates in the localized interface. The resolver samples undisclosed quantities uniformly inside each band, uses a coarse troop mix for Poor, and models hidden classes with uniform draws. Equipment and unpublished personal stats are never copied from opponents. The adjacent hint and AI use the same disclosures with midpoint quantities.

## Battle forecast (#562)

`GameState.battle_forecast(player, tile)` answers how the selected army would do against the enemy known on that tile. It returns `{}` when no army is selected or no enemy is known there, otherwise:

| Key | Value |
|---|---|
| `tile` | The enemy's tile. Any known square of a settlement answers for its gate. |
| `kind` | `field`, `neutral` (an army or a guarded site) or `settlement` |
| `offer` | `true` when the neutral army also offers to join |
| `category` | `decisive_victory`, `likely_victory`, `close_battle`, `likely_defeat`, `crushing_defeat` or `unknown` |

`GameState.battle_forecasts(player, destination)` returns a list of the same entries for a tapped square: only the enemy on it, or else every known enemy on the eight neighboring squares and every guardian that would intercept there, in coordinate order. Armies that offer to join are left out of that second list. The map reads it as `TerrainBoard.forecasts`.

- The categories are the five existing difficulties of `attack_prediction`, so the forecast and the attack confirmation always agree. They use the same troops, bonuses, artifacts, terrain and walls.
- `unknown` means Poor disclosure (outside this army's scouting radius), a remembered enemy that is out of sight now, or a troop type from an old campaign. A moving army that is out of sight has no forecast at all.
- Both queries are read-only: no campaign state, combat random numbers or saved data change. Results are computed from the current state at every call. Identical inputs reuse the last simulation, so any change of hero, troops, artifacts, position, merge or split gives a fresh answer.
- `engagement_prediction(player, tile, battle_tile)` is the full prediction behind an attack the player asked for. Unlike `attack_prediction` it also answers for an army that offers to join.

On the map the first tap on an enemy, or on an army that offers to join, shows the forecast. The second tap on the latter opens its offer. For the others the second tap attacks when the forecast is a victory or a close battle and contact is possible today. A likely or crushing defeat (Attack Anyway), an unknown enemy, an approach of several days, a settlement reached by walking and an attack from the direction controls ask in the attack confirmation first. Walking into a guardian's zone follows the same rule: with a defeat or an unknown outcome ahead, the hero stops one square short and the player decides. The direction pad asks before entering such a square too. Where several guards would fight one after another the game always asks, about each of them, because every forecast assumes an army without earlier losses.

`GameState.scouted_landmarks(player)` gives every guarded marker a `leader`: the highest-ranking troop last seen there (`dragons`, `heavy_shooters`, `giant_eagles`, `cavalry`, `archers`, `spearmen`), or `""` for none. It names only the troop: numbers and other troops still follow the scouting tier, so a group may show a Dragon on the map while its forecast is `unknown`. Markers saved before this field existed have no `leader` until they are seen again.

## Timing

Run the ordinary Godot test suite on the machine being evaluated. It prints elapsed microseconds for a 200-trial forecast at each tier. Set `PREDICTION_BUDGET_US` to a positive measured target budget to enforce that ceiling per tier. The fixture is an opening field army. Test larger sieges and record device, build and elapsed time when integrating the confirmation UI. Headless timings cannot establish physical browser responsiveness.

## Confirming an attack on a hostile army

Use `GameState.preview_targeted_attack(player, tile, preview_seed)` for a currently visible hostile field army or hostile neutral and the selected attacker. Field targets identify faction, army ID and observed tile. Stationary neutral targets identify the observed tile and site name. The forecast uses Poor disclosure when the target lies beyond the selected army's effective scouting radius, including cases where another friendly army gives the faction visibility. Settlements and nonhostile neutral offers keep their separate interaction rules.

- `ready` means the approach and strike fit this turn. `approach` means this turn can advance toward the target. Both include the approach tile, movement plan, expected contact day, strike cost and forecast. An adjacent attacker has an empty approach route.
- `blocked`, `pending`, `insufficient`, `missing` and `no_attacker` describe orders that cannot advance. A blocked order distinguishes a known guardian at the destination from no legal approach. `pending` returns the required `reward` decision. Create a new preview after resolving it. An unrelated known guardian cannot be included in the order. When the destination is blocked by overlapping guardians, `guardians` lists their known tiles. Use a separate confirmed encounter where legal and take a new preview before attacking.
- Pass the original preview to `commit_targeted_attack(player, tile, accepted)` on explicit confirmation. Cancel drops the preview. Empty confirmation returns `unconfirmed`. A changed target, friendly force, movement budget, route, turn or disclosed forecast returns `stale` with a fresh preview before spending movement.
- `day_stop` returns the last legal tile and saves one named intent for the acting faction. Use `targeted_attack_intent(player)` to read its attacker ID and last confirmed target. On the faction's turn, call `continue_targeted_attack(player)` only after explicit player input. Loading and ending turns never execute the intent. Saves predating this feature start with no intent.
- Continuation checks the selected attacker, friendly force, last confirmed tile, visible target identity, permitted forecast and remaining route. A material change returns `reconfirm` with a new preview at the last confirmed target tile before spending movement. An unavailable target returns a `missing` preview without tracking the enemy through fog. Once paused for a material change, the order requires fresh confirmation even if the original conditions return. Cancel with `cancel_targeted_attack(player)` or replace the order by confirming a fresh executable preview. Merely viewing another preview leaves the current order intact.
- `reconfirm` returns the contact tile and a fresh preview when the approach changes the disclosed forecast or contact legality. Refresh the dialog and wait for another confirmation. `intercepted` returns mandatory unexpected guardian reports. A newly detected known zone can stop the route before entry. The approach cannot then trigger the named fight.
- `attacked` returns the actual battle report from the normal field attack command. An adjacent neutral attack uses the normal direct neutral command. A distant approach can instead enter the named guardian’s zone through ordinary movement. Such a preview marks `enters_zone` and lists only that guardian in the route’s encounters. The zone forecast uses the trigger tile’s terrain. The engine checks the named target and its forecast before charging the zone entry and returns `reconfirm` if the forecast changes. Unknown surprise interceptions still resolve under the normal rules. Prediction and planning do not advance combat RNG.
