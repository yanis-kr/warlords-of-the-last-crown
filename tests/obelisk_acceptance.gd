extends RefCounted

## Every map says Obelisk, and a visited one keeps its tick under fog of war (#929).
const Game = preload("res://scripts/core/game_state.gd")
const Board = preload("res://scripts/ui/terrain_board.gd")
const Overview = preload("res://scripts/ui/kingdom_overview.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _names(check)
    _saves(check)
    await _map(check, tree)

static func _obelisks(game: Game) -> Array:
    return game.locations.keys().filter(func(tile: Vector2i) -> bool: return game.locations[tile].get("fragment", false))

static func _names(check: Callable) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE, Game.CLASSIC]:
        var game := Game.new(1, 7, scenario)
        var sites := _obelisks(game)
        check.call(sites.size() >= 4 and sites.all(func(tile: Vector2i) -> bool: return game.locations[tile].name == "Obelisk"),
            "obelisks: %s calls all %d of them Obelisk" % [scenario, sites.size()])

static func _saves(check: Callable) -> void:
    var game := Game.new(1, 7)
    var tile: Vector2i = _obelisks(game).front()
    game.factions[1].fragments[tile] = true
    var hero: Dictionary = game.selected_army(1).heroes[0]
    hero.history = [{"event": "Map fragment discovered", "day": 2, "tile": tile}]
    game.locations[tile].name = "Map Fragment Site"
    var loaded := Game.new()
    check.call(loaded.restore_snapshot(game.snapshot()) and loaded.locations[tile].name == "Obelisk" and loaded.has_fragment(1, tile),
        "obelisks: an older save shows the new name and keeps the visit")
    var overview := Overview.new()
    check.call("\n".join(overview._hero_history_lines(loaded.selected_army(1).heroes[0])).contains("Day 2 · Obelisk visited"),
        "obelisks: an older hero's history uses the new word")
    overview.free()

static func _map(check: Callable, tree: SceneTree) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var main = await Exchange._campaign(tree)
    var game = main.state
    var board = main.board
    var sites := _four(game)
    main._refresh()
    await Exchange._settle(tree)
    var before: Dictionary = game.snapshot()
    check.call(board.used_ticks == 2, "obelisks: the two visited ones carry a tick, in sight and under fog: %d" % board.used_ticks)
    for index in 4:
        var note: String = board._square_text(sites[index])
        check.call(note.contains("Obelisk") and not note.to_lower().contains("fragment") and note.contains("Already visited") == (index < 2)
            and note.contains("Last seen") == (index % 2 == 1), "obelisks: the note of square %d: %s" % [index, note.replace("\n", " / ")])
    check.call(game.snapshot() == before, "obelisks: drawing and reading notes changes nothing")
    # The other player of a Hot Seat has visited none, although both have seen all four.
    game.factions[2].scouted_landmarks = game.factions[1].scouted_landmarks.duplicate(true)
    for tile: Vector2i in sites:
        game._explored[2][tile] = true
    game.player = 2
    board.queue_redraw()
    await Exchange._settle(tree)
    check.call(board.used_ticks == 0 and not board._square_text(sites[1]).contains("visited"), "obelisks: another kingdom sees nothing of these visits")
    game.player = 1
    var spent := _place(game, sites[3], "Library")
    for hero: Dictionary in game.selected_army(1).heroes:
        hero.visited_improvements = {spent: true}
    board.queue_redraw()
    await Exchange._settle(tree)
    check.call(board.used_ticks == 3, "obelisks: a used improvement place keeps its tick under fog too: %d" % board.used_ticks)
    main.free()
    tree.root.size = size
    tree.root.content_scale_size = canvas

## Four obelisks in a row beside the capital: visited in sight, visited under fog, unvisited in sight, unvisited under fog.
static func _four(game) -> Array[Vector2i]:
    var sites: Array[Vector2i] = []
    for tile: Vector2i in game.locations.keys():
        if game.locations[tile].get("improvement") != null or game.locations[tile].get("fragment", false):
            game.locations.erase(tile)
            game.factions[1].scouted_landmarks.erase(tile)
    var gate: Vector2i = game.factions[1].capital.tile
    for index in 4:
        var tile := gate + Vector2i(1 + index, 3)
        game.terrain[tile] = Game.Movement.Terrain.GRASSLAND
        game.locations[tile] = {"name": "Obelisk", "guarded": false, "fragment": true}
        game._explored[1][tile] = true
        game._visible[1][tile] = true
        sites.append(tile)
    game._observe_landmarks(game.factions[1].scouted_landmarks, game._visible[1])
    for index in 4:
        if index < 2:
            game.factions[1].fragments[sites[index]] = true
        if index % 2 == 1:
            game._visible[1].erase(sites[index])
    return sites

static func _place(game, tile: Vector2i, name: String) -> Vector2i:
    game.locations[tile] = load("res://scripts/core/extra_small_scenario.gd").improvement_site(name)
    var seen := {tile: true}
    game._observe_landmarks(game.factions[1].scouted_landmarks, seen)
    return tile
