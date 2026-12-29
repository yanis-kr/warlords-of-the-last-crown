# TAD v0.8 merge and split contracts

These deterministic contracts are additive to `GameState` and follow `docs/tad-v08-management.md`.

## Preview and command pair

- `preview_merge(actor, source_id, destination_id)` returns `available`, `reason`, both IDs and revisions, source/destination tiles, final step cost, resulting hero IDs, troop counts and origins, movement fatigue, preserved combined number and an opaque token for the affected armies, nearby terrain/occupancy and combined-number state. `merge(actor, source_id, destination_id, accepted_preview)` returns `success`, `reason`, affected IDs, selection successor, invalidated orders and refreshed values.
- `preview_split(actor, source_id, departing_hero_ids, troop_origin_quantities, destination)` returns `available`, `reason`, IDs, destination, retained/departing hero IDs, normalized origin batches, both resulting troop pools and capacities, remaining movement, preserved combined number and an opaque token for the affected army, nearby terrain/occupancy and next army ID. `split(actor, source_id, departing_hero_ids, troop_origin_quantities, destination, accepted_preview)` returns the same committed result envelope as merge.
- `proportional_split(...)` with the same arguments is what the Split screen starts from: the same share of every troop, falling back to the search below when that is illegal. `suggest_split_distribution(actor, source_id, departing_hero_ids, destination)` returns the split preview with a deterministic capacity-proportional allocation.

Every preview is side-effect free. A command requires exact preview equality against a fresh preview; stale inputs return `state_changed` without mutation. Invalid inputs use stable reasons such as `unavailable`, `not_adjacent`, `hero_limit`, `hero_selection`, `capacity`, `terrain`, `insufficient_movement`, `invalid_quantity` and `no_distribution`.

## Shared tiles (#599)

Both pairs also accept two armies on one tile. `preview_merge` then reports `step_cost` 0 and the greater of the two spent fractions. `preview_split` accepts the source tile as `destination`: the departing army stays there with the source's spent fraction, and no movement is charged. An excavation follows its digging hero through either command. `companion_army_ids(actor)` lists the armies sharing the selected army's tile. `tests/shared_square_acceptance.gd` covers these rules.

## Own troops (#888)

Every hero keeps their own troops and leadership through both commands, so `preview_merge` no longer answers `capacity`. `own_split(actor, army_id, hero_ids, destination)` is the split in which the departing heroes take exactly what they lead. A split with other quantities is checked against each hero's own leadership.

## Fixture: `merge_two_single_heroes`

```json
{
  "actor": 1,
  "source_id": 1,
  "destination_id": 2,
  "source_tile": [4, 4],
  "destination_tile": [5, 4],
  "source_heroes": [1],
  "destination_heroes": [2],
  "troops": {"spearmen": 8, "archers": 2},
  "result_hero_ids": [2, 1],
  "result_destination_id": 2,
  "step_cost": 6,
  "result_combined_number": 1
}
```

## Fixture: `split_two_departing_heroes`

```json
{
  "actor": 1,
  "source_id": 7,
  "source_tile": [5, 5],
  "destination": [6, 5],
  "source_hero_ids": [3, 4, 5],
  "departing_hero_ids": [3, 4],
  "troop_origin_quantities": {"spearmen": {"Human": 4, "Orc": 2}},
  "retained_hero_ids": [5],
  "retained_troops": {"spearmen": 4},
  "departing_troops": {"spearmen": 6},
  "retained_combined_number": null,
  "departing_combined_number": 1,
  "troop_conservation": true
}
```

Origin maps use `TroopRoster.ORIGINS` ordering for deterministic normalized results. Hero arrays use original stable membership order. Auto-balance ties choose the lower departing leadership total; equal solutions use troop-type order from `Movement.TROOPS`, then origin order from `TroopRoster.ORIGINS`.
