extends RefCounted

const Footprints = preload("res://scripts/core/footprints.gd")
const Terrain = preload("res://scripts/core/movement.gd").Terrain

static func create(size: Vector2i, rng: RandomNumberGenerator, home: Vector2i, sites: Array, hamlets: Array) -> Dictionary:
    var terrain := {}
    for y in range(size.y):
        for x in range(size.x):
            terrain[Vector2i(x, y)] = Terrain.GRASSLAND
    var biome_types := [Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.WATER, Terrain.MOUNTAINS, Terrain.SNOW]
    for biome in biome_types:
        for _patch in range(3):
            var center := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
            var radius := rng.randi_range(2, 4)
            for y in range(maxi(0, center.y - radius), mini(size.y, center.y + radius + 1)):
                for x in range(maxi(0, center.x - radius), mini(size.x, center.x + radius + 1)):
                    var tile := Vector2i(x, y)
                    if center.distance_squared_to(tile) <= radius * radius:
                        terrain[tile] = biome
    var cells := {}
    var plots := {}  # the squares the castles really cover
    for gate: Vector2i in [home] + hamlets:
        var offsets := Footprints.castle(-1 if gate == home else 1, -1 if gate == home or gate == hamlets[0] else 1)
        for offset in offsets:
            cells[gate + offset] = gate
        var side: Vector2i = Footprints.SIDES.filter(func(free: Vector2i) -> bool: return free not in offsets).front()
        for offset: Vector2i in Footprints.centered(side):
            plots[gate + offset] = gate
    _lay_roads(terrain, size, plots, home, sites)
    Footprints.clear_perimeter(terrain, cells)
    return terrain

## One road network for the region (#718): every site joins the nearest road, so roads branch and never run side by side.
## Sites join from the nearest to the farthest, and the last ones may be places no player is told about.
static func _lay_roads(terrain: Dictionary, size: Vector2i, cells: Dictionary, home: Vector2i, sites: Array) -> void:
    var facing := Footprints.orientations(cells)
    var ends := []
    var closed := {}  # a road ends at a site and never runs on through it, because guards would block it
    for site: Vector2i in sites:
        ends.append(site + facing.get(site, Vector2i.ZERO))
        if not facing.has(site):
            closed[site] = true
    var roads := {home + facing[home]: true}
    var order := range(ends.size())
    order.sort_custom(func(a: int, b: int) -> bool:
        var near: int = _steps(ends[a], home)
        var far: int = _steps(ends[b], home)
        return near < far or (near == far and a < b))
    for index: int in order:
        for tile: Vector2i in _branch(terrain, size, cells, roads, closed, ends[index]):
            roads[tile] = true
    for tile: Vector2i in roads.keys() + facing.keys():  # a gate stands on firm ground
        terrain[tile] = Terrain.ROAD

static func _steps(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)

const STEP_COST := 4
const TURN_COST := 1
const ROUGH_COST := 2
const BARRIER_COST := 10  # a bridge or a pass
const BESIDE_COST := 24  # beside another road
const EDGE_COST := 40  # the neighbouring region is mirrored there, so a road along the edge would be doubled

## The cheapest way from `site` to a road that exists. A state is a tile and the direction it was entered in.
static func _branch(terrain: Dictionary, size: Vector2i, cells: Dictionary, roads: Dictionary, closed: Dictionary,
        site: Vector2i) -> Array[Vector2i]:
    var way: Array[Vector2i] = []
    if roads.has(site):
        return way
    var start := Vector3i(site.x, site.y, 4)
    var best := {start: 0}
    var parents := {}
    var buckets := [[start]]
    var cost := 0
    while cost < buckets.size():
        var index := 0
        while index < buckets[cost].size():
            var state: Vector3i = buckets[cost][index]
            index += 1
            if best[state] < cost:
                continue
            var tile := Vector2i(state.x, state.y)
            if roads.has(tile) and not closed.has(tile):
                while parents.has(state):
                    state = parents[state]
                    way.append(Vector2i(state.x, state.y))
                return way
            for side in Footprints.SIDES.size():
                var next: Vector2i = tile + Footprints.SIDES[side]
                if not terrain.has(next) or cells.has(next) or closed.has(next):
                    continue
                var total: int = cost + (0 if state.z in [side, 4] else TURN_COST)
                if not roads.has(next):
                    total += STEP_COST + _extra_cost(terrain, size, roads, next)
                var next_state := Vector3i(next.x, next.y, side)
                if best.get(next_state, total + 1) <= total:
                    continue
                best[next_state] = total
                parents[next_state] = state
                while buckets.size() <= total:
                    buckets.append([])
                buckets[total].append(next_state)
        cost += 1
    return way

static func _extra_cost(terrain: Dictionary, size: Vector2i, roads: Dictionary, tile: Vector2i) -> int:
    var extra := 0
    if terrain[tile] in [Terrain.WATER, Terrain.MOUNTAINS]:
        extra += BARRIER_COST
    elif terrain[tile] != Terrain.GRASSLAND:
        extra += ROUGH_COST
    if tile.x in [0, size.x - 1] or tile.y in [0, size.y - 1]:
        extra += EDGE_COST
    for side: Vector2i in Footprints.SIDES:
        if roads.has(tile + side):
            extra += BESIDE_COST
    return extra
