# Recruiting contract: one order for hero and garrison

TAD v0.15 section 9.9 (#694). `preview_recruit_split(actor, gate, army_id, quantities = null)`
divides one order between the army at the gate and the garrison and changes nothing.
`army_id` `0` means that no hero is there. The army is filled first, in the default order
(heavy shooters, giant eagles, cavalry, archers, then spearmen) and with whole troops only;
the garrison takes the rest. `null` quantities requests everything that can be bought, and
gold pays for the army's part first. A dictionary holds the total for each troop type, with
omitted types set to zero, and the engine divides it.

A successful result includes `available`, `reason`, `tile`, `army_id`, `quantities`,
`lines`, `total_cost`, `gold`, `gold_remaining`, `hero`, `garrison` and `state`, which is
an opaque part of the preview.
Each line reports `troop`, `reserve`, `selected`, `hero`, `garrison`, `price`,
`exclusions` and `maximum`: the most that can be chosen of this type
while the rest of the order stays. `hero` (empty without an army) and `garrison`
each report `quantities`, `cost`, `capacity`, `capacity_used`, `capacity_after` and
`room`, the room before the purchase. `garrison.tired` lists the troop types whose recruits would
join a tired stack, with the moves (in quarter points) that leaves them today (#896). `hero` also reports `movement_before` and
`movement_after`, the points a day. An exclusion is `production_unavailable`, `no_reserve`,
`capacity`, `gold`, or `unselected` for a chosen quantity.

An optional last parameter names the hero of the army who is served first (#888). Each hero takes
only what their own leadership allows; what they cannot take goes to the army's other heroes, then
to the garrison. `capacity` and `room` of `hero` sum the heroes.

A side that is full or over its capacity has no room and does not refuse the order.
An order that does not fit, cannot be paid or exceeds a reserve returns
`invalid_allocation`. Return the complete preview unchanged to
`recruit_split(actor, gate, army_id, accepted)`. It buys both parts or nothing.
Changed state returns `state_changed` and a fresh preview, a pending decision returns
`mandatory_decision`, and an order of nothing returns `empty_allocation`.

For an owned settlement that is still occupied the preview is unavailable with reason
`occupation`, and reports the gold and the room on both sides. Foreign and unknown
settlements return the generic unavailable result.

The deterministic acceptance fixture is `tests/recruit_split_acceptance.gd`.
