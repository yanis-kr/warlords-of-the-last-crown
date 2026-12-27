extends RefCounted

## The selected hero stands out on the map (#833): a gold ring and an arrow that never hides what the next square shows.
const Shared = preload("res://tests/shared_square_acceptance.gd")
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const Game = Shared.Game
const FIELD := Shared.FIELD
const ABOVE := FIELD + Vector2i.UP
const BELOW := FIELD + Vector2i.DOWN

static func _board(game: Game) -> Control:
    var board := TerrainBoard.new()
    board.state = game
    board.size = Vector2(500, 500)
    board.selected = true
    board.focus_region(game.selected_army(1).tile, true)
    return board

static func _center(board: Control, tile: Vector2i) -> Vector2:
    var cell: float = board._cell_size()
    return board._tile_center(tile, board._origin(cell), cell)

static func run(check: Callable) -> void:
    var game := Shared._open_field()
    var friend := Shared._friend(game)
    var board := _board(game)
    var hero := _center(board, FIELD)
    var arrow: Dictionary = board.selection_pointer()
    check.call(arrow.down and arrow.tip.x == hero.x and arrow.tip.y < hero.y - board._cell_size() * 0.6,
        "selected hero: an arrow points down at the banner")
    board.selected = false
    check.call(board.selection_pointer().is_empty(), "selected hero: no arrow without a selection")
    board.selected = true
    game.select_army(1, friend)
    check.call(is_equal_approx(board.selection_pointer().tip.x, _center(board, FIELD + Vector2i(2, 0)).x),
        "selected hero: the arrow follows the selection")

    # Two armies on one square ride side by side; the arrow is at the selected one, which rides on the left.
    game.selected_army(1).tile = FIELD
    check.call(is_equal_approx(board.selection_pointer().tip.x, hero.x - board._cell_size() * 0.15),
        "selected hero: the arrow finds the right rider on a shared square")

    for what: String in ["army", "rival", "site", "loot", "route", "battle", "forecast"]:
        for tiles: Array in [[ABOVE], [ABOVE, BELOW]]:
            _beside(check, what, tiles)

    # An army out of sight must not be given away by the arrow.
    var fog := Shared._open_field()
    Shared._add(fog, 2, 60, ABOVE, {"spearmen": 1})
    fog._visible[1].erase(ABOVE)
    var foggy := _board(fog)
    check.call(foggy.selection_pointer().down, "selected hero: the arrow gives no hidden army away")
    foggy.free()

    # At the upper edge of the map, and on the whole map.
    var edge := Vector2i(12, 0)
    game.selected_army(1).tile = edge
    board.focus_region(edge, true)
    check.call(not board.selection_pointer().down, "selected hero: at the upper edge the arrow stands below")
    game.selected_army(1).tile = FIELD
    board.show_whole_map()
    arrow = board.selection_pointer()
    check.call(arrow.length >= 22.0 and Rect2(Vector2.ZERO, board.size).has_point(arrow.tip),
        "selected hero: the arrow keeps its size on the whole map")
    board.free()

## What the square above shows moves the arrow below the hero, and off the map when both squares are taken.
static func _beside(check: Callable, what: String, tiles: Array) -> void:
    var game := Shared._open_field()
    var board := _board(game)
    for tile: Vector2i in tiles:
        match what:
            "army": Shared._add(game, 1, 40 + tile.y, tile, {"spearmen": 1})
            "rival": Shared._add(game, 2, 60 + tile.y, tile, {"spearmen": 1})
            "site": game.locations[tile] = {"name": "Guard", "guardians": {"spearmen": 1}}
            "loot": game.artifact_bags[tile] = ["iron_helm"]
            "forecast": board.forecasts.append({"tile": tile, "category": "victory"})
    match what:
        "route": board.preview = {"steps": tiles.map(func(tile: Vector2i) -> Dictionary: return {"tile": tile})}
        "battle": board.combat_preview = {"path": tiles, "battle_tile": tiles[-1]}
    var arrow: Dictionary = board.selection_pointer()
    if tiles.size() > 1:
        check.call(arrow.is_empty(), "selected hero: only the ring stays between two squares with: %s" % what)
    else:
        check.call(not arrow.is_empty() and not arrow.down and arrow.tip.y > _center(board, FIELD).y,
            "selected hero: the arrow leaves the square above to: %s" % what)
    board.free()
