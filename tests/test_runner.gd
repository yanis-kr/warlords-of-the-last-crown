extends SceneTree

const GameState = preload("res://scripts/core/game_state.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        printerr("FAIL: ", message)

func _initialize() -> void:
    var game = GameState.new()
    check(game.player == 1 and game.round_number == 1, "initial state")
    game.end_turn()
    check(game.player == 2 and game.round_number == 1, "player 1 completes turn")
    game.end_turn()
    check(game.player == 1 and game.round_number == 2, "player 2 completes turn and round advances")
    for i in range(6):
        game.end_turn()
    check(game.player == 1 and game.round_number == 5, "multiple rounds")
    game.reset()
    check(game.player == 1 and game.round_number == 1, "reset after rounds")
    game.end_turn()
    game.reset()
    check(game.player == 1 and game.round_number == 1, "reset from player 2")
    var scene = load("res://scenes/main.tscn")
    check(scene is PackedScene, "main scene loads")
    if scene is PackedScene:
        var instance = scene.instantiate()
        check(instance != null, "main scene instantiates")
        if instance:
            instance.free()
    quit(1 if failures else 0)
