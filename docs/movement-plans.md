# Movement and encounter contract

TAD §§6.7, 7.2 and 33.9. Use GameState for #185, #187 and #188. Queries are pure and rebuilt from current army, terrain knowledge, visible occupants and remembered landmarks on every call. Never build a route from the full scenario for display.

- `movement_range(player)` gives current-turn fixed-point costs in `safe` and `danger`, a `zones` map of known threats ordered by coordinate, and `remaining`. A danger cost is conditional travel cost through combat. Only safe keys guarantee no **known** interception. Fog still takes precedence. The legacy `reachable_tiles` combines both sets for candidate selection. An inactive player or missing army gets an empty dictionary.
- `inspect_destination(player, tile)` gives `status` and a readable `reason`. Values are `valid`, `insufficient`, `occupied`, `encounter` and `unreachable`. An encounter without a route targets a hostile occupant directly. Use the normal attack queries and confirmation for that target. A route encounter means danger on approach.
- `preview_route(player, tile)` prefers paths avoiding known danger, even on longer routes. It returns an empty dictionary for invalid destinations. Otherwise `destination` is the request, `path` and `steps` stop at the first known trigger, and `encounters` lists that step's guardians. The outcome beyond combat requires a fresh order. Each step has tile, cost, day and remaining movement. Four units equal one MP. `cost` covers the scheduled prefix. `stops` contains end tiles and days, `balances` gives corresponding movement left. Stops after a battle assume survival. Use `today` (number of executable steps) to distinguish waiting from a paid wall interception returning to the same tile.
- `commit_route(player, tile)` executes the affordable safe prefix or requests confirmation without mutation. To accept, pass the unchanged preview as the third argument after confirming every listed group. An outdated proposal returns `stale` and the replacement route if available. Cancel by discarding the proposal. The engine rechecks actual legality on every step. An unseen blocker can interrupt travel. Newly scouted danger ahead requires a new order. Surprise detection on entry initiates combat. Execution returns `arrived`, `day_stop`, `blocked` or `intercepted` with the tile and reports. Re-read selection after death. Never replay the rest of the path automatically.
- Low-level `follow_route` and directional orders remain explicit commands for AI and scripted or confirmed moves. They use the same movement and interception rules. See [stationary encounters](guardian-encounters.md) and [settlement gates](settlement-gates.md).

The fixtures in tests/movement_plan_acceptance.gd cover guaranteed detours, forced combat, stale plans, hidden occupants, terrain costs, multi-day progress and wall returns. Run `godot --headless --script res://tests/test_runner.gd`.

## Neutral recruitment approach

Use `inspect_neutral_offer(seat, tile)` for distant inspection. The tile is the
stationary offer ID and the response binds a selected army ID. An empty
dictionary represents an unavailable observation. The response includes a
disclosure tier, troop count bands, free or paid intent, known guardian tiles,
and a price interval or `null` when unknown. Outside the selected army's own
radius, even when a friendly scout sees the offer, Poor disclosure uses a
single aggregate band and hides paid price. Higher price intervals come from
disclosed troop bands. The route uses faction knowledge and ends adjacent.

Pass the returned dictionary unchanged to
`commit_neutral_approach(seat, tile, accepted)`. Before confirming, closing the
preview requires no engine command. A changed preview returns `reconfirm`
with the current preview. `blocked`, `pending` and `insufficient` spend nothing.
`approach` executes today's authorized movement, while `contact` indicates
that a separate recruitment quote can be requested. Known guardian zones are
excluded from approach authorization and mandatory surprise interceptions
return `intercepted` with battle reports.

After `day_stop`, use `neutral_approach_intent(seat)` and
`continue_neutral_approach(seat)` when the seat is active again. A changed
disclosure, selected army, starting tile or remaining route requires renewed
consent. Use `cancel_neutral_approach(seat)` to clear a pending order without
spending movement. An optional campaign snapshot field stores the remaining
observed route and disclosure by seat. Earlier saves resume with no approach
order. Handoff exposes each order only to its acting seat.

At contact, request the exact `neutral_offer(seat, tile)` quote. Submit it
unchanged to `confirm_neutral_recruitment(seat, tile, quote)`. The command
checks current quote, movement, leadership, landing, gold and protection
before recruitment. It returns a boolean and never accepts automatically.
