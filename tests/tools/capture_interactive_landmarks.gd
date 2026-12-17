extends SceneTree

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const OUTPUT := "res://docs/evidence/obelisk-landmark/"

func _initialize() -> void:
    call_deferred("_capture")

func _capture() -> void:
    var game = GameState.new(1, 297, GameState.EXTRA_SMALL)
    game.map_size = Vector2i(12, 8)
    game.terrain.clear()
    for y in range(game.map_size.y):
        for x in range(game.map_size.x):
            game.terrain[Vector2i(x, y)] = Movement.Terrain.GRASSLAND
    var lesser := Vector2i(6, 3)
    var ultimate := Vector2i(9, 3)
    var chest := Vector2i(8, 5)
    var obelisk := Vector2i(10, 5)
    game.locations = {
        lesser: {"artifact": GameState.Artifacts.IRON_HELM},
        ultimate: {"artifact": GameState.Artifacts.HELM},
        chest: {"chest": {"gold": 300}},
        obelisk: {"fragment": true},
    }
    game.selected_army(1).tile = Vector2i(2, 3)
    game._explored[1].clear()
    game._visible[1].clear()
    for y in range(game.map_size.y):
        for x in range(game.map_size.x):
            var tile := Vector2i(x, y)
            game._explored[1][tile] = true
            game._visible[1][tile] = true
    game._observe_landmarks(game.factions[1].scouted_landmarks, game._visible[1])

    root.size = Vector2i(960, 640)
    var board := TerrainBoard.new()
    board.state = game
    board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(board)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
    await process_frame
    await process_frame
    if _save_capture("interactive-landmarks-desktop.png") != OK:
        quit(1)
        return

    root.size = Vector2i(390, 844)
    await process_frame
    await process_frame
    if _save_capture("interactive-landmarks-phone-portrait.png") != OK:
        quit(1)
        return

    root.size = Vector2i(844, 390)
    await process_frame
    await process_frame
    if _save_capture("interactive-landmarks-phone-landscape.png") != OK:
        quit(1)
        return

    root.size = Vector2i(390, 844)
    game._visible[1].erase(obelisk)
    board.queue_redraw()
    await process_frame
    await process_frame
    if _save_capture("interactive-landmarks-phone-explored.png") != OK:
        quit(1)
        return

    game._explored[1].erase(obelisk)
    board.queue_redraw()
    await process_frame
    await process_frame
    var error := _save_capture("interactive-landmarks-phone-fog.png")
    print("Interactive landmark captures: ", error)
    quit(0 if error == OK else 1)

func _save_capture(filename: String) -> Error:
    return root.get_texture().get_image().save_png(
        ProjectSettings.globalize_path(OUTPUT + filename))
