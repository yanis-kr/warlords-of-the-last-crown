# Recruit All contract (provisional)

`preview_recruit_all(actor, gate, destination_army_id, quantities = null)` returns
an authoritative, side-effect-free proposal. Destination ID `0` selects the owned
garrison; a positive ID selects the army visiting that gate. `null` quantities
requests the default order: heavy shooters, giant eagles, cavalry, archers, then
spearmen. A dictionary selects manual quantities, with omitted types set to zero.

A successful result includes `available`, `reason`, `tile`, `destination_army_id`,
`quantities`, `lines` (troop, reserve, selected, price, exclusion), `total_cost`,
`gold`, `gold_remaining`, `capacity`, `capacity_used`, `capacity_remaining` and
`state`. Treat `state` as an opaque part of the preview, and return the complete
result unchanged to `recruit_all(actor, gate, destination_army_id, accepted)`.
The command recomputes the preview and rejects changed state before mutation.
It also rejects mandatory decisions. A valid commit returns `success` and
`total_cost`; a stale result returns `state_changed` and a fresh preview.
Each line reports the remaining `excluded` quantity and an `exclusions` list.
Reasons are `production_unavailable`, `no_reserve`, `capacity`, `gold`, or
`unselected` for an editable manual quantity. `exclusion` is the first reason
or an empty string.
An all-zero allocation previews normally but the command rejects it with
`empty_allocation` and makes no changes.

For an owned occupied settlement with a valid destination, the preview is
unavailable with reason `occupation`, and reports the owner's current `gold`,
`gold_remaining`, `capacity`, `capacity_used`, and `capacity_remaining`.
The remaining capacity is negative when an involuntary loss leaves the destination
over capacity.
Foreign and unknown settlements return the generic unavailable result.

The deterministic acceptance fixture is `tests/recruit_all_acceptance.gd`.
This contract is provisional until independent review and integration complete.
