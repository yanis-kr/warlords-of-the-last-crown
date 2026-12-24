extends RefCounted

## Saves written by the last v0.14 build (e8d42c7) load, play on and can be saved again (#641).
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const AGAIN := "user://old-save-again.save"
## [file, cities and armies of the player when it was written]
const SAVES := [["extra-small-day-14", 1, 3], ["small-day-14", 3, 2]]

static func run(check: Callable, _tree: SceneTree) -> void:
    for saved: Array in SAVES:
        var read: Dictionary = Save.read("res://tests/fixtures/saves-v014/%s.save" % saved[0])
        check.call(read.error == OK, "v0.14 save %s loads" % saved[0])
        if read.error != OK:
            continue
        var game: Game = read.state
        check.call(game.day == 14 and game.player == 1 and game.owned_settlements(1).size() == saved[1]
            and game.factions[1].armies.size() == saved[2], "v0.14 save %s: the day, cities and armies are as they were" % saved[0])
        check.call(game.end_turn(1), "v0.14 save %s: the player can end the turn" % saved[0])
        for _seat in game.factions.size():
            if game.is_computer_turn():
                AI.play_turn(game)
        check.call(game.player == 1 and game.day == 15, "v0.14 save %s: the rivals play and the next day begins" % saved[0])
        check.call(Save.write(game, false, AGAIN) == OK and Save.read(AGAIN).state.snapshot() == game.snapshot(),
            "v0.14 save %s: it can be saved and loaded again" % saved[0])
        DirAccess.remove_absolute(AGAIN)
