# Guided Tutorial engine contract

Preload `res://scripts/core/guided_tutorial.gd` and create an instance for Guided Tutorial. Bind the adventure view to its `game`, an isolated GameState built from the handcrafted tutorial map with seed 38. The lesson owns the state and scripted choices. Callers can read the game for rendering and inspect the normal command results.

- `current()` returns step metadata or an empty dictionary when the lesson has finished. Stable `id` and `command` keys identify the step and action. `number`, `total`, and `chapter` drive progress. `camera` is a tile coordinate. `highlight` is the control key, and `pointer` carries the control key and tile. Use `explanation` and `expected` for the prompt and result.
- On Continue, call `begin()` and keep the returned dictionary as the activation token. An empty dictionary means the action is already reserved or the lesson is finished. Move the camera, highlight the control or tile, and animate the pointer. Pan and zoom use the presentation's normal camera controls.
- At activation, call `execute(token)` once, including for presentation-only steps. The executor invokes normal GameState methods. Wire the highlighted control to this activation during the lesson so it dispatches a single gameplay command. Keep Continue disabled through result presentation.
- `execute()` returns the step `id`, `ok`, and on success a `result` dictionary and `finished`. Result payloads include the real movement plan, battle forecast, or battle report where applicable. A stale token returns an empty dictionary. A failed step identifies its expected result and can be tried again.
- The Steel demonstration concludes a campaign. The scripted return step loads the saved lesson checkpoint for the Crown demonstration. Refresh the adventure view from `game` after activation and present the victory result before showing Continue.
- `restart()` creates a new seeded game and invalidates pending tokens. Rebind the view and clear pending animations. `exit_lesson()` invalidates tokens and releases the game. Connect Skip and Exit to that method before leaving the lesson. Keep the active campaign and save slot outside the lesson binding.

Run `godot --headless --script res://tests/test_runner.gd` to replay all twelve chapters, check both victory outcomes, restart the lesson, and verify campaign save isolation.
