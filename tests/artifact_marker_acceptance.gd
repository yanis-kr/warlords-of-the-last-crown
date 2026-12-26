extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable) -> void:
    var game := GameState.new()
    var lesser_tile := Vector2i(8, 4)
    var ultimate_tile := Vector2i(9, 4)
    game.locations[lesser_tile] = {"artifact": Artifacts.IRON_HELM}
    game.locations[ultimate_tile] = {"artifact": Artifacts.HELM}
    game._observe_landmarks(game.factions[1].scouted_landmarks,
        {lesser_tile: true, ultimate_tile: true})
    var landmarks: Dictionary = game.scouted_landmarks(1)
    check.call(not landmarks[lesser_tile].ultimate and landmarks[ultimate_tile].ultimate
        and not landmarks[lesser_tile].has("artifact") and not landmarks[ultimate_tile].has("artifact"),
        "artifact visual tier uses only existing scouted tier data and hides item identity")
