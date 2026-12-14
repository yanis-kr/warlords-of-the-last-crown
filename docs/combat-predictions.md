# Combat prediction contract

Use `GameState.attack_prediction(player, tile, preview_seed)` on selection and again before contact. The seed defaults to zero. Keep it fixed across refreshes. The query accepts distant visible opponents and returns an empty dictionary for missing attackers, invalid turns, hidden or friendly targets and neutral offers. Check the matching `can_attack_*` command separately. Never use a prediction to authorize movement or an attack.

For #187, use only `enemy` for composition and hero information. This includes the combined settlement defense, with City Walls reported separately in `wall_defense`. An empty force means undefended. Reward details require separate known-object information. Do not read the site to fill in unknowns. Thresholds are provisional.

| Effective radius | Tier | Enemy observations | Estimates |
|---|---|---|---|
| ≤2 | Poor | Total in bands of 20, hero presence/count | Likelihood categories and loss risk |
| 3 | Basic | Per-type bands of 5, hero count | Broad percentages and total sampled loss range |
| 4 | Good | Per-type bands of 3, hero classes | Narrower percentages and losses per troop type |
| ≥5 | Excellent | Visible counts, classes, levels and trained troop bonuses | Finer percentages and losses per troop type |

Ranges are inclusive. Victory, defeat, mutual destruction and each friendly hero's survival are separate estimates. Percentage bands are rounded display ranges, not confidence intervals. They need not sum to 100. Casualties include all outcomes after recovery. Good and Excellent trim the outer 5% at each end. Label forecasts as estimates in the localized interface. The resolver samples undisclosed quantities uniformly inside each band, uses a coarse troop mix for Poor, and models hidden classes with uniform draws. Equipment and unpublished personal stats are never copied from opponents. The adjacent hint and AI use the same disclosures with midpoint quantities.

## Timing

Run the ordinary Godot test suite on the machine being evaluated. It prints elapsed microseconds for a 200-trial forecast at each tier. Set `PREDICTION_BUDGET_US` to a positive measured target budget to enforce that ceiling per tier. The fixture is an opening field army. Test larger sieges and record device, build and elapsed time when integrating the confirmation UI. Headless timings cannot establish physical browser responsiveness.

## Confirming an attack on a hostile army

Use `GameState.preview_targeted_attack(player, tile, preview_seed)` for a currently visible hostile field army or hostile neutral and the selected attacker. Field targets identify faction, army ID and observed tile. Stationary neutral targets identify the observed tile and site name. The forecast uses Poor disclosure when the target lies beyond the selected army's effective scouting radius, including cases where another friendly army gives the faction visibility. Settlements and nonhostile neutral offers keep their separate interaction rules.

- `ready` means the approach and strike fit this turn. `approach` means this turn can advance toward the target. Both include the approach tile, movement plan, expected contact day, strike cost and forecast. An adjacent attacker has an empty approach route.
- `blocked`, `pending`, `insufficient`, `missing` and `no_attacker` describe orders that cannot advance. A blocked order distinguishes a known guardian at the destination from no legal approach. `pending` returns the required `reward` or `level` decision. Create a new preview after resolving it. An unrelated known guardian cannot be included in the order. When the destination is blocked by overlapping guardians, `guardians` lists their known tiles. Use a separate confirmed encounter where legal and take a new preview before attacking.
- Pass the original preview to `commit_targeted_attack(player, tile, accepted)` on explicit confirmation. Cancel drops the preview. Empty confirmation returns `unconfirmed`. A changed target, friendly force, movement budget, route, turn or disclosed forecast returns `stale` with a fresh preview before spending movement.
- `day_stop` returns the last legal tile when more movement is needed. The campaign save preserves the army, its remaining movement and fog. Create a new preview after resuming on another turn. The engine does not serialize or automatically continue the authorization.
- `reconfirm` returns the contact tile and a fresh preview when the approach changes the disclosed forecast or contact legality. Refresh the dialog and wait for another confirmation. `intercepted` returns mandatory unexpected guardian reports. A newly detected known zone can stop the route before entry. The approach cannot then trigger the named fight.
- `attacked` returns the actual battle report from the normal field attack command. An adjacent neutral attack uses the normal direct neutral command. A distant approach can instead enter the named guardian’s zone through ordinary movement. Such a preview marks `enters_zone` and lists only that guardian in the route’s encounters. The zone forecast uses the trigger tile’s terrain. The engine checks the named target and its forecast before charging the zone entry and returns `reconfirm` if the forecast changes. Unknown surprise interceptions still resolve under the normal rules. Prediction and planning do not advance combat RNG.
