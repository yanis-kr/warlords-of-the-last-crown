# Recruit All contract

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

## One order for hero and garrison

TAD v0.15 section 9.9 (#694). `preview_recruit_split(actor, gate, army_id, quantities = null)`
divides one order between the army at the gate and the garrison. `army_id` `0` means
that no hero is there. The army is filled first, in the default order above and with
whole troops only; the garrison takes the rest. `null` quantities requests everything
that can be bought, and gold pays for the army's part first. A dictionary holds the
total for each troop type, and the engine divides it.

A successful result includes `available`, `reason`, `tile`, `army_id`, `quantities`,
`lines`, `total_cost`, `gold`, `gold_remaining`, `hero`, `garrison` and `state`.
Each line reports `troop`, `reserve`, `selected`, `hero`, `garrison`, `price`, the
exclusions described above, and `maximum`: the most that can be chosen of this type
while the rest of the order stays. `hero` (empty without an army) and `garrison`
each report `quantities`, `cost`, `capacity`, `capacity_used`, `capacity_after` and
`room`, the room before the purchase. `hero` also reports `movement_before` and
`movement_after`, the points a day.

A side that is full or over its capacity has no room and does not refuse the order.
An order that does not fit, cannot be paid or exceeds a reserve returns
`invalid_allocation`. Return the complete preview unchanged to
`recruit_split(actor, gate, army_id, accepted)`. It buys both parts or nothing, with
the same refusals as `recruit_all`.

The deterministic acceptance fixture is `tests/recruit_split_acceptance.gd`.
