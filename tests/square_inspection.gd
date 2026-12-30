extends SceneTree

const Board = preload("res://scripts/ui/terrain_board.gd")
var taps := 0

func _initialize() -> void:
    create_timer(5).timeout.connect(func(): quit(1))
    run.call_deferred()

func run() -> void:
    var board := Board.new()
    var game := Board.GameState.new()
    board.state = game
    board.size = Vector2(640, 320)
    root.add_child(board)
    board.tile_pressed.connect(func(_tile): taps += 1)
    var panel := Vector2(310, 80)
    assert(board._inspection_position(Vector2(5, 130), panel) == Vector2(0, 14))
    assert(board._inspection_position(Vector2(635, 10), panel) == Vector2(330, 46))
    assert(board._inspection_position(Vector2(320, 315), panel) == Vector2(165, 199))
    var tile: Vector2i = game.selected_army(game.player).tile
    board.look_at_tile(tile)
    var touch := InputEventScreenTouch.new()
    touch.position = board.tile_screen_rect(tile).get_center()
    var before := game.snapshot()
    touch.pressed = true
    board._gui_input(touch)
    await create_timer(0.65).timeout
    assert(Rect2(Vector2.ZERO, board.size).encloses(board._preview.get_rect()))
    assert(game.snapshot() == before)
    assert(board._preview.visible and "Army power" in board._preview.text)
    assert("0.5 MP straight - 0.75 diagonal" in board._preview.text)
    touch.pressed = false
    board._gui_input(touch)
    assert(not board._preview.visible and taps == 0)
    touch.pressed = true
    board._gui_input(touch)
    touch.pressed = false
    board._gui_input(touch)
    assert(taps == 1)
    touch.pressed = true
    board._gui_input(touch)
    var second := touch.duplicate()
    second.index = 1
    board._gui_input(second)
    assert(board._hold.is_stopped())
    board._cancel_pointers()
    board._gui_input(touch)
    var drag := InputEventScreenDrag.new()
    drag.position = touch.position + Vector2(50, 0)
    board._gui_input(drag)
    assert(board._hold.is_stopped())
    board._cancel_pointers()
    var guard := tile + Vector2i(2, 0)
    var approaches: Dictionary = game._wall_access[Board.Movement.TOWER_APPROACH]
    approaches[guard] = Vector2i.RIGHT
    assert("0.5 MP straight only" in board._square_text(guard))
    assert("diagonal" not in board._square_text(guard))
    approaches.erase(guard)
    game.locations[guard] = {"name": "East Guard", "guarded": true,
        "guardians": {"dragons": 40}, "neutral_encounter": true}
    game._update_scouting(game.player)
    var estimate := Board.PowerSheet.known_text(game.known_army_power(game.player, guard))
    assert(not estimate.is_empty() and ("Defender power - " + estimate) in board._square_text(guard))
    game._visible[game.player].erase(guard)
    assert("Defender power" not in board._square_text(guard))
    game.locations[tile] = Board.GameState.Scenario.improvement_site("Raven Shrine")
    assert("Raven Shrine" in board._square_text(tile) and "+100 XP" in board._square_text(tile))
    game._visible[game.player].erase(tile)
    assert("Army power" not in board._square_text(tile))
    game._explored[game.player].erase(tile)
    assert(board._square_text(tile) == "Unexplored")
    print("Square inspection PASS")
    quit()
