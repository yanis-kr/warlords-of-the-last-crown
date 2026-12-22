# Meeting and exchange engine contracts (#331)

All identifiers are persistent IDs; previews are read-only and confirmations
recompute the preview before committing. A mismatch returns `state_changed` and
an updated preview. Mutations require the active faction and reject remote entities. Read-only
previews accept an optional viewer ID for owner inspection during an inactive
turn; the default viewer is the current faction.
The deterministic examples are in `tests/meeting_acceptance.gd`.

* `preview_meet(actor, source_id, target_id)` gives stable cost-ordered known
  approach cells, route data and merge restriction. `approach_meet` accepts the
  chosen cell and the preview. Known guardian encounters require separate
  consent; interception stops before opening a meeting. An incomplete approach
  is saved and can be continued or cancelled with `continue_meet` and
  `cancel_meet`; changed targets or routes require renewed confirmation.
  Armies on one tile (#599) already meet: the only approach is that tile, at cost 0.
* `preview_troops` / `transfer_troops` use a dictionary of troop type to origin
  to quantity. `preview_garrison_transfer` / `transfer_garrison` use the same
  batches and an explicit visiting army, gate and direction. Both preserve
  origin counts, apply existing fatigue rules and reject overcapacity or
  illegal terrain atomically. No meeting step is charged for an exchange.
* `preview_artifact` / `change_artifact` identify both heroes, the artifact and
  source/destination slot or `backpack`. Replacements move the displaced item
  to its owner's backpack. Capacity failures return the artifact, resulting
  capacity, used amount, shortfall and explanation. Automatic replacements
  require a componentwise better bonus vector, independent of rarity.
* Successful committed results include affected IDs, selection successor,
  actor-visible invalidated order types and refreshed strength/movement or
  settlement-defense queries. State-changing confirmations respect mandatory
  decisions and retain the current selection.
