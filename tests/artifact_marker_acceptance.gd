extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable) -> void:
    var atlas := Image.load_from_file(ProjectSettings.globalize_path(
        "res://assets/map-markers/artifact-rewards.png"))
    check.call(atlas.get_size() == Vector2i(256, 128)
        and atlas.get_pixel(0, 0).a == 0.0
        and atlas.get_pixel(128, 0).a == 0.0,
        "original artifact marker atlas contains two transparent square sprites")
    var board := TerrainBoard.new()
    var ordinary_region: Rect2 = board._artifact_marker_region(false)
    var ultimate_region: Rect2 = board._artifact_marker_region(true)
    check.call(ordinary_region == Rect2(0, 0, 128, 128)
        and ultimate_region == Rect2(128, 0, 128, 128),
        "lesser and ultimate artifacts select their distinct atlas cells")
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
    board.free()
