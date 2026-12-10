extends RefCounted

enum Terrain { GRASSLAND, ROAD, FOREST, HILLS, SWAMP, SNOW, MOUNTAINS, WATER }
enum TileAccess { STOP, BLOCKED }

const UNITS_PER_POINT := 4
const INDEPENDENT_HERO_POINTS := 12
const MAX_STEP_COST := 18
const GROUND_COSTS := [4, 2, 8, 8, 12, 8, 0, 0]
const TROOPS := {
    "spearmen": {"points": 8, "flies": false},
    "archers": {"points": 8, "flies": false},
    "cavalry": {"points": 16, "flies": false},
    "heavy_shooters": {"points": 6, "flies": false},
    "giant_eagles": {"points": 20, "flies": true},
    "wyverns": {"points": 20, "flies": true},
    "dragons": {"points": 20, "flies": true},
}
const DIRECTIONS := [
    Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
    Vector2i(-1, 0), Vector2i(1, 0),
    Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

static func allowance(army: Dictionary) -> int:
    var slowest := 0
    for troop: String in army:
        if army[troop] > 0:
            var points: int = TROOPS[troop].points
            slowest = points if slowest == 0 else mini(slowest, points)
    return (slowest if slowest > 0 else INDEPENDENT_HERO_POINTS) * UNITS_PER_POINT

static func can_fly(army: Dictionary) -> bool:
    var has_flyer := false
    for troop: String in army:
        if army[troop] <= 0:
            continue
        if not TROOPS[troop].flies:
            return false
        has_flyer = true
    return has_flyer

static func step_cost(terrain: Dictionary, from: Vector2i, to: Vector2i, flies := false) -> int:
    var offset := to - from
    if not terrain.has(from) or not terrain.has(to) or not offset in DIRECTIONS:
        return 0
    var cost := UNITS_PER_POINT if flies else _ground_cost(terrain, to)
    if offset.x == 0 or offset.y == 0:
        return cost
    if not flies and _ground_cost(terrain, from + Vector2i(offset.x, 0)) == 0 \
            and _ground_cost(terrain, from + Vector2i(0, offset.y)) == 0:
        return 0
    return (cost * 3) >> 1

static func reachable(terrain: Dictionary, start: Vector2i, budget: int,
        access: Dictionary, flies := false) -> Dictionary:
    var cheapest: Dictionary = _search(terrain, start, budget, access, start, flies).costs
    cheapest.erase(start)
    return cheapest

static func route(terrain: Dictionary, start: Vector2i, goal: Vector2i,
        access: Dictionary, flies := false) -> Array[Vector2i]:
    if goal == start or not terrain.has(goal) or access.get(goal) == TileAccess.BLOCKED:
        return []
    var parents: Dictionary = _search(terrain, start, terrain.size() * MAX_STEP_COST,
        access, goal, flies).parents
    if not parents.has(goal):
        return []
    var path: Array[Vector2i] = []
    var tile := goal
    while tile != start:
        path.append(tile)
        tile = parents[tile]
    path.reverse()
    return path

static func _search(terrain: Dictionary, start: Vector2i, budget: int,
        access: Dictionary, goal: Vector2i, flies: bool) -> Dictionary:
    # Integer costs let the search visit its frontier in increasing cost order.
    var frontier := {0: [start]}
    var cheapest := {start: 0}
    var parents := {}
    for spent in range(budget + 1):
        for tile: Vector2i in frontier.get(spent, []):
            if cheapest[tile] != spent:
                continue
            if tile == goal and tile != start:
                return {"costs": cheapest, "parents": parents}
            if tile != start and access.get(tile) == TileAccess.STOP:
                continue
            for direction: Vector2i in DIRECTIONS:
                var next := tile + direction
                if access.get(next) == TileAccess.BLOCKED:
                    continue
                var step := step_cost(terrain, tile, next, flies)
                var total := spent + step
                if step == 0 or total > budget or total >= cheapest.get(next, budget + 1):
                    continue
                cheapest[next] = total
                parents[next] = tile
                if not frontier.has(total):
                    frontier[total] = []
                frontier[total].append(next)
    return {"costs": cheapest, "parents": parents}

static func _ground_cost(terrain: Dictionary, tile: Vector2i) -> int:
    return GROUND_COSTS[terrain.get(tile, Terrain.WATER)]
