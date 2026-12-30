extends RefCounted

## Roads can be used without a fight, and Dragon Lairs stand by mountains (#864). The road to a tower costs a road's movement (#865).

const Game = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Guardians = preload("res://scripts/core/guardians.gd")
const Watch = preload("res://scripts/core/scout_towers.gd")
const Terrain = Movement.Terrain
const SEEDS := {Game.EXTRA_SMALL: 1, Game.SEEDED_SMALL: 40, Game.STANDARD: 10, Game.LARGE: 3, Game.CLASSIC: 6}

static func run(check: Callable) -> void:
    for scenario: String in SEEDS:
        for map_seed in range(1, SEEDS[scenario] + 1):
            _map(check, Game.new(1, map_seed, scenario), "%s map %d" % [scenario, map_seed], scenario)
    _fair(check)

## Both kingdoms of a generated Small map have equally long ways to their own places. The seeds are those that once differed most (#864).
static func _fair(check: Callable) -> void:
    for map_seed: int in [5, 42, 164, 183, 301, 412, 477]:
        var game := Game.new(1, map_seed, Game.SEEDED_SMALL)
        var last := game.map_size - Vector2i.ONE
        var far := game.terrain.size() * Movement.MAX_STEP_COST
        var first := Movement.reachable(game.terrain, game.factions[1].capital.tile, far, game._wall_access)
        var second := Movement.reachable(game.terrain, game.factions[2].capital.tile, far, game._wall_access)
        var uneven := []
        for tile: Vector2i in game.locations.keys() + game.hamlets.keys():
            if first.get(tile, 0) != second.get(last - tile, 0):
                uneven.append([tile, first.get(tile, 0), second.get(last - tile, 0)])
        check.call(uneven.is_empty(), "seeded_small map %d: both kingdoms have equally long ways: %s" % [map_seed, uneven])

static func _map(check: Callable, game: Game, map: String, scenario: String) -> void:
    var reach := {}
    var lairs := 0
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if Guardians.hostile(site):
            reach[tile] = tile
            for offset: Vector2i in Movement.DIRECTIONS:
                reach[tile + offset] = tile
        if site.get("production", {}).has("dragons"):
            lairs += 1
            _lair(check, game, tile, map)
    check.call(lairs > 0, "%s: a Dragon Lair exists" % map)
    var start: Vector2i = game.factions[1].capital.tile
    var joined := _walk(game, start, {})
    var free := _walk(game, start, reach)
    for city: Dictionary in game.settlements():
        check.call(joined.has(city.tile) and free.has(city.tile), "%s: the road to %s is free of guards" % [map, city.get("name", "the capital")])
    for tile: Vector2i in game.locations:
        if joined.has(tile) and not Guardians.hostile(game.locations[tile]):
            check.call(free.has(tile), "%s: the road to %s at %s is free of guards" % [map, game.locations[tile].name, tile])
    if scenario in [Game.EXTRA_SMALL, Game.SEEDED_SMALL]:  # elsewhere a side road ends at the guarded site itself
        var beside := joined.keys().filter(func(tile: Vector2i) -> bool: return reach.has(tile))
        check.call(beside.is_empty(), "%s: no guard reaches a road: %s" % [map, beside])
    check.call(not reach.has(game.burial_tile), "%s: no guard reaches the burial square" % map)
    var approaches := Watch.approaches(game._towers)
    for tile: Vector2i in approaches:
        check.call(not reach.has(tile), "%s: no guard reaches the tower road at %s" % [map, tile])
    for tower: Vector2i in game._towers:
        var site: Dictionary = game._towers[tower]
        for step in range(site.length, 0, -1):
            var from: Vector2i = tower + site.approach * step
            var road: int = Movement.GROUND_COSTS[Terrain.ROAD]
            check.call(Movement.step_cost(game.terrain, from, from - site.approach, false, 0, game._wall_access) == road,
                "%s: a step on the %s tower road costs a road's movement" % [map, site.variant])

static func _lair(check: Callable, game: Game, lair: Vector2i, map: String) -> void:
    var around := Movement.DIRECTIONS.map(func(offset: Vector2i) -> int: return game.terrain.get(lair + offset, -1))
    check.call(around.count(Terrain.MOUNTAINS) >= 2, "%s: the Dragon Lair stands by mountains: %s" % [map, around])
    check.call(game.terrain[lair] in [Terrain.HILLS, Terrain.ROAD], "%s: the Dragon Lair stands on hills or at the end of its road" % map)
    for seat: int in game.factions:
        var apart: Vector2i = (game.factions[seat].capital.tile - lair).abs()
        check.call(maxi(apart.x, apart.y) >= 9, "%s: the Dragon Lair keeps away from capital %d" % [map, seat])

## The road squares that can be walked from a capital without entering `closed`.
static func _walk(game: Game, start: Vector2i, closed: Dictionary) -> Dictionary:
    var seen := {start: true}
    var queue: Array[Vector2i] = [start]
    while not queue.is_empty():
        var tile: Vector2i = queue.pop_back()
        for offset: Vector2i in Movement.DIRECTIONS:
            var next := tile + offset
            if not seen.has(next) and not closed.has(next) and game.terrain.get(next, -1) == Terrain.ROAD:
                seen[next] = true
                queue.append(next)
    return seen
