# Draft v0.8 roster queries (#330)

These contracts are provisional until #330 is reviewed and merged. They use
persistent army IDs and do not depend on the current selection.

* `army_strength(faction_id, army_id, viewer_id, "field")` returns `available`,
  `scale` (10), `context`, and `reason`; an available result also has `value`.
  It uses the existing battle combatants and power helper. Other viewers receive
  the same unavailable result for present and absent IDs.
* `settlement_defense_strength(faction_id, gate, viewer_id)` uses the actual
  garrison, visiting army and defensive wall context; its disclosure is owner-only.
* `army_movement(faction_id, army_id, viewer_id)` returns `available` and `reason`.
  An available result also has `remaining_numerator`, `remaining_denominator`,
  `maximum_units`, and `spendable_units`. Units are quarter movement points;
  the rational remaining quantity can be positive when spendable units are zero.
* `army_roster(faction_id, viewer_id)` returns sorted persistent IDs for an owner.
  `navigate_army(faction_id, current_id, direction, available_only)` returns a
  wrapped ID or zero, without changing selection. Availability searches the
  known map with the movement budget and existing occupancy and gate rules.
  `settlement_roster` and `navigate_settlement` use gate coordinates in the
  same stable order, returning null when there is no eligible settlement.
* Combined armies carry a faction-local `combined_number`; `army_display_name`
  derives the display label. Version 9 saves carry the number. Versions 1–8
  migrate missing numbers in persistent-ID order, preserving existing numbers.

Deterministic examples in `tests/management_query_acceptance.gd` exercise these
shapes. This draft does not yet satisfy every #330 acceptance criterion.

Composition changes invalidate affected persistent orders and advance an army
revision included in route previews, so returning to a prior composition cannot
revive a previously accepted route.
