extends RefCounted

## The name of a city stands below its walls on the map (#928).
const Game = preload("res://scripts/core/game_state.gd")
const Board = preload("res://scripts/ui/terrain_board.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE, Game.CLASSIC]:
        await _fits(check, tree, scenario)
    await _knowledge(check, tree)

static func _board(tree: SceneTree, game: Game) -> Board:
    var board := Board.new()
    board.state = game
    board.size = Vector2(640, 900)
    tree.root.add_child(board)
    return board

static func _names(board: Board, cell: float) -> Array[Dictionary]:
    var game: Game = board.state
    board.size = Vector2(game.map_size) * cell  # the whole map, so that every city is in view
    return board.city_names(Vector2.ZERO, cell, board._known_castle_cells())

static func _all_seen(game: Game) -> void:
    for tile: Vector2i in game.terrain:
        game._explored[1][tile] = true
        game._visible[1][tile] = true

static func _fits(check: Callable, tree: SceneTree, scenario: String) -> void:
    var game := Game.new(1, 7, scenario)
    _all_seen(game)
    var board := _board(tree, game)
    var cities: int = game.settlements().size()
    for cell: float in [Board.CITY_NAME_CELL, 82.0, Board.CLOSE_CELL]:
        var map := Rect2(Vector2.ZERO, Vector2(game.map_size) * cell)
        var labels := _names(board, cell)
        var clear := labels.size() == cities
        for index in labels.size():
            var rect: Rect2 = labels[index].rect
            clear = clear and map.encloses(rect) and rect.size.y >= Board.CITY_NAME_SMALLEST
            for other in index:
                clear = clear and not rect.intersects(labels[other].rect)
        check.call(clear, "city names: all %d of %s fit on the map without touching at %d" % [cities, scenario, cell])
    check.call(_names(board, Board.CITY_NAME_CELL - 1.0).is_empty(), "city names: %s hides them zoomed out" % scenario)
    board.free()
    await tree.process_frame

static func _knowledge(check: Callable, tree: SceneTree) -> void:
    var game := Game.new(1, 7)
    var board := _board(tree, game)
    var own: Dictionary = game.factions[1].capital
    var rival: Dictionary = game.factions[2].capital
    game._visible[1].erase(rival.tile)
    game._explored[1].erase(rival.tile)
    var texts := func() -> Array: return _names(board, 82.0).map(func(label: Dictionary) -> String: return label.text)
    var shown: Array = texts.call()
    check.call(shown.has(game.settlement_name(own)) and not shown.has(game.settlement_name(rival)), "city names: an unexplored city has none")
    # A wall alone, without the gate, does not name the city.
    var wall: Vector2i = game.footprint_cells.keys().filter(func(tile: Vector2i) -> bool: return game.footprint_cells[tile] == rival.tile and tile != rival.tile).front()
    game._explored[1][wall] = true
    check.call(not texts.call().has(game.settlement_name(rival)), "city names: a wall seen without its gate names nothing")
    game._explored[1][rival.tile] = true
    var label: Dictionary = _names(board, 82.0).filter(func(entry: Dictionary) -> bool: return entry.text == game.settlement_name(rival)).front()
    var before: Array = [label.text, label.rect, label.dimmed]
    rival.owner = 1
    label = _names(board, 82.0).filter(func(entry: Dictionary) -> bool: return entry.text == game.settlement_name(rival)).front()
    check.call(before[2] and [label.text, label.rect, label.dimmed] == before, "city names: under fog it is dimmed and does not tell of a new owner")
    rival.owner = 2
    # No tap target: a tap on the name is a tap on the square beneath.
    board.size = Vector2(640, 900)
    board.look_at_tile(own.tile)
    await tree.process_frame
    var cell: float = board._cell_size()
    var name_at: Rect2 = board.city_names(board._origin(cell), cell, board._known_castle_cells()).filter(func(entry: Dictionary) -> bool:
        return entry.text == game.settlement_name(own)).front().rect
    var middle := name_at.get_center()
    var tapped := []
    board.tile_pressed.connect(func(tile: Vector2i) -> void: tapped.append(tile))
    for pressed: bool in [true, false]:
        var touch := InputEventScreenTouch.new()
        touch.position = middle
        touch.pressed = pressed
        board._gui_input(touch)
    check.call(tapped == [Vector2i(((middle - board._origin(cell)) / cell).floor())] and not game.footprint_cells.has(tapped[0]),
        "city names: a tap on the name acts on the square beneath: %s" % [tapped])
    board.free()
    await tree.process_frame
