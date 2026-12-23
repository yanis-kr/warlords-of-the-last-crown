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

## Limits for the exchange screens (#658)

Read-only. A side is an army ID, or the gate tile of a city for its garrison. Every
answer is taken from `preview_troops` or `preview_garrison_transfer`, so it always
agrees with the transfer. All three accept the optional viewer ID; anybody but the
owner gets `unavailable` and no numbers. The examples are in
`tests/exchange_limits_acceptance.gd`.

* `exchange_limit(actor, from, to, troop)` returns `max` (how many can move), `held`
  and `reason`: what keeps the rest, empty when the whole stack fits or there is none
  of that troop (`held` 0, also for distant armies). `capacity` is leadership or
  garrison capacity. `terrain` means that the last flyer has to stay with an army over
  water; it is also the answer when leadership is short but freeing it would not help.
  `not_adjacent`, `not_local` and `unavailable` mean that nothing can move; ground
  troops beside a water square have no contact with it, so they get `not_adjacent`.
  For `capacity`, `short_one` and `short_all` say how much leadership the receiver has
  to free for one more troop and for all that can leave; otherwise both are 0.
* `exchange_quote(actor, from, to, troop, quantity)` answers for one number:
  `available`, `reason` (`invalid_quantity` for none or more than there are; otherwise
  the preview's own answer), the receiving army's `movement_now` and `movement_left`, and
  the `batches` to pass on to the preview and transfer. A garrison gives its fresh
  troops first. When a garrison receives, both movement values are 0.
* `can_exchange(actor, first_id, second_id)` is true when each army is in contact
  with the other by its own movement, so that goods can go both ways. It is used to
  offer Meet Hero. It does not look at mandatory decisions: a transfer still answers
  `mandatory_decision` while one is open.
