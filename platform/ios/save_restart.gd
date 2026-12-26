extends Node
## Only the simulator staging copy includes this autoload. Use isolated files
## so the test cannot replace a player's campaign or change the start menu.
const Game = preload("res://scripts/core/game_state.gd")
const Slots = preload("res://scripts/core/campaign_slots.gd")
const MANUAL := "user://simulator-restart.save"

func _ready() -> void:
    var mode := OS.get_environment("WOTLC_SAVE_CHECK")
    if mode not in ["write", "read"]:
        return
    var game := Game.new(1, 42)
    game.campaign_id = 830
    var automatic := Slots.auto_path(MANUAL, game.campaign_id)
    if not _check_slot(mode, MANUAL, game, false):
        push_error("Manual save restart check failed")
        return
    if not game.end_turn(1) or not _check_slot(mode, automatic, game, true):
        push_error("Autosave restart check failed")
        return
    print("WOTLC both slots verified ", mode)

func _check_slot(mode: String, path: String, game: Game, handoff: bool) -> bool:
    if mode == "write" and Slots.write(game, handoff, path) != OK:
        return false
    var loaded := Slots.read(path)
    return loaded.error == OK and not loaded.get("recovered", false) and loaded.awaiting_handoff == handoff \
        and loaded.state.snapshot() == game.snapshot()
