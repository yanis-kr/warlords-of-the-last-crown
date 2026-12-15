# Draft v0.8 roster queries (#330)

These early read-only contracts are provisional until #330 is reviewed and merged.
They use persistent army IDs and do not depend on the current selection.

* `army_strength(faction_id, army_id, viewer_id, "field")` returns `available`,
  `scale` (10), `context`, and `reason`; an available result also has `value`.
  It uses the existing battle combatants and power helper. Other viewers receive
  the same unavailable result for present and absent IDs.
* `army_movement(faction_id, army_id, viewer_id)` returns `available` and `reason`.
  An available result also has `remaining_numerator`, `remaining_denominator`,
  `maximum_units`, and `spendable_units`. Units are quarter movement points;
  the rational remaining quantity can be positive when spendable units are zero.

The deterministic examples in `tests/management_query_acceptance.gd` exercise
these shapes. Settlement defense, navigation, identity and save migration are
not yet implemented by this draft.
