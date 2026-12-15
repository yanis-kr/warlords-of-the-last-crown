# Settlement opportunity contract (provisional)

For the active owner and the actual owned settlement dictionary,
`actions.city_opportunity_state(game, player, settlement)` returns `available`,
`actionable`, `generations`, `dismissed`, `visitor`, `empty_garrison`, and
`updates`. Unowned or fabricated settlements return only `available: false`.
Actionable keys include `garrison:<troop>`, `visitor:<troop>`,
`build:<building>`, and `tavern`. `actions.city_opportunities` returns the
currently legal, undismissed keys in stable sorted order.

`actions.dismiss_city` dismisses the current keys for this faction turn. Existing
queue Done/Wait invokes it for city focus; selection clears the dismissal. New
events advance persisted generation counters and reopen affected actions. Queue
queries do not mutate state; snapshots and campaign saves preserve the counters
and dismissals. Ending the turn resets the queue. `navigate_settlement` with
`actionable_only` uses the same state. `actions.request_end` retains the existing
mandatory-decision block and optional-action warning/confirmation protocol.

The contract remains provisional pending final independent review and CI.
