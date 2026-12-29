extends RefCounted

## Roads branch from one network and never run side by side (#718).
const Game = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")

static func run(check: Callable, _tree: SceneTree) -> void:
    for scenario: String in [Game.STANDARD, Game.LARGE]:
        for map_seed in range(1, 13):
            var game := Game.new(1, map_seed, scenario)
            check.call(game.scenario_id == scenario and doubled(game).is_empty(),
                "%s, seed %d: a valid map without double roads: %s" % [scenario, map_seed, doubled(game).slice(0, 3)])
            var apart := roadless(game)
            # The treasures added last lie off the roads, like the gold (#892).
            var treasures := apart.filter(func(tile: Vector2i) -> bool: return game.locations[tile].has("tome") or game.locations[tile].has("chest"))
            var added: Dictionary = Game.SCENARIOS[scenario].TREASURES
            check.call(apart.size() == treasures.size() and treasures.size() == (added.chests + added.tomes) * game.factions.size(),
                "%s, seed %d: a road leads to every site but the added treasures: %s" % [scenario, map_seed, apart])

## Sites the player can see that no road touches; the last ones built must not be forgotten.
static func roadless(game: Game) -> Array[Vector2i]:
    var found: Array[Vector2i] = []
    for site: Vector2i in game.locations:
        if game.terrain[site] != Movement.Terrain.ROAD and not game.locations[site].has("gold"):  # gold lies off the roads (#745)
            found.append(site)
    return found

## The squares where the road is two squares wide.
static func doubled(game: Game) -> Array[Vector2i]:
    var found: Array[Vector2i] = []
    for tile: Vector2i in game.terrain:
        if [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE].all(func(step: Vector2i) -> bool:
                return game.terrain.get(tile + step, -1) == Movement.Terrain.ROAD and not game.footprint_cells.has(tile + step)):
            found.append(tile)
    return found
