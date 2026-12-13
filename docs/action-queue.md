# Faction action navigation

For #199 and #188, use `q = game.actions` from the active GameState. TAD §28.6 governs navigation. The existing low-level commands remain available for AI and simulations.

- Call `q.status(game, player, modal)` for a pure read. The returned dictionary has `entries` (ascending army IDs then sorted Vector2i gate addresses), `focus` (one key or null), `blocked` (empty when free), and `required` (army ID needing a choice or null). Re-read after each command. Never identify a visitor by world occupancy.
- Pass the current modal string on **every** navigation call. Use an empty string when free and any nonempty reason during playback, confirmation or another mandatory choice. The engine also detects unresolved level and chest rewards across all armies. When required is set, use `q.select(game, player, required, modal)` to focus the decision and resolve via the normal command. Playback takes priority. Presentation owns modal lifetime and camera preferences.
- At handoff and after resolution use `q.navigate(game, player, "refresh", modal)`. This retains eligible focus or selects the first remaining entry. Other commands are `next_hero`, `next_city` (wrap within kind), `done` and `wait` (skip current until manually revisited or next turn). Navigation returns updated status. An empty unblocked queue offers End Turn.
- For manual selection use `q.select(game, player, key, modal)` even for skipped entities. It returns success and selects a city's visitor if present. A manually selected inactive entity may be inspected until the next refresh. Camera movement is optional.
- Use `q.request_end(game, player, false, modal)` on explicit End Turn. If `warning`, show unfinished `entries` and offer cancellation or another explicit call with true. Check `ended` before handoff. Confirmation cannot bypass a blocker. No navigation command spends gold, moves armies, starts projects or ends turns.

Eligibility is provisional. Count affordable construction, hiring and reserve recruitment including into a visitor. Skip passive timers. Count legal adjacent movement or combat, flight transit, levels and available site rewards, neutral recruitment, resurrection and forging. Inventory management and voluntary reorganization alone do not keep exhausted armies active. Focus and Done keys are optional snapshot metadata. Older saves rebuild the list without skips. Playback is transient.

Headless fixture in `tests/action_queue_acceptance.gd` starts with GameState.new(), army 1 inside (4, 4). Run `godot --headless --script res://tests/test_runner.gd`.
