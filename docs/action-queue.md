# Faction action navigation

For #199 and #188, use `q = game.actions` from the active GameState. TAD §28.6 governs navigation. The existing low-level commands remain available for AI and simulations.

- Call `q.status(game, player, modal)` for a pure read. The returned dictionary has `entries` (ascending army IDs then sorted Vector2i gate addresses), `focus` (one key or null), `blocked` (empty when free), and `required` (army ID needing a choice or null). Re-read after each command. Never identify a visitor by world occupancy.
- Pass the current modal string on **every** navigation call. Use an empty string when free and any nonempty reason during playback, confirmation or another mandatory choice. The engine also detects unresolved level and chest rewards across all armies. When required is set, use `q.select(game, player, required, modal)` to focus the decision and resolve via the normal command. Playback takes priority. Presentation owns modal lifetime and camera preferences.
- At handoff and after resolution use `q.navigate(game, player, "refresh", modal)`. This retains eligible focus or selects the first remaining entry. Other commands are `next_hero`, `next_city` (wrap within kind), `done` and `wait` (skip current until manually revisited or next turn). Navigation returns updated status. An empty unblocked queue offers End Turn.
- For manual selection use `q.select(game, player, key, modal)` even for skipped entities. It returns success and selects a city's visitor if present. A manually selected inactive entity may be inspected until the next refresh. Camera movement is optional.
- Capture `game.turn_scope()` on explicit End Turn and call `q.request_end_for_turn(game, scope, false, modal)`. If `warning`, show unfinished `entries` and bind the **same** scope and game session to confirmation. A stale scope returns `blocked: "stale_turn"` with an empty queue response. Discard pending callbacks on new game, load or dismissal, and latch submissions during handoff. Check `ended` before handoff. Confirmation cannot bypass a blocker. The immediate `request_end` path remains available for synchronous callers.

For the incoming faction's new-day report, `city_opportunity_state(game, player, city).updates` includes `produced` when production added reserves. It maps troop type to the quantity actually added after applying stock caps, including the first batch from completed construction. This is separate from the existing `restocked` type list and reflects reserve growth, regardless of subsequent purchases. Older saves can omit quantities.

Eligibility is provisional. Count affordable construction, hiring and reserve recruitment including into a visitor. Skip passive timers. Count legal adjacent movement or combat, flight transit, levels and available site rewards, neutral recruitment, resurrection and forging. Inventory management and voluntary reorganization alone do not keep exhausted armies active. Focus and Done keys are optional snapshot metadata. Older saves rebuild the list without skips. Playback is transient.

Headless fixture in `tests/action_queue_acceptance.gd` starts with GameState.new(), army 1 inside (4, 4). Run `godot --headless --script res://tests/test_runner.gd`.

## Daily report receipt

After the existing hot-seat curtain is acknowledged, call
`GameState.daily_report(viewer_faction, awaiting_handoff)` with the actual
curtain state. The result describes the current accepted turn transition only.
It contains `turn` (the faction/day scope), `gold_received`, `treasury`,
`settlements` (by gate, with existing turn updates for completed construction
and exact reserve production), and `movement_restored` (by army ID, in engine
units). Armies with no movement restored are omitted. The result is copied for
each caller. It is empty when the viewer is out of scope, during the curtain,
on a fresh campaign or after loading a save. Do not infer missing deltas.
