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
