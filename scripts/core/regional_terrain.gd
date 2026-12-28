extends RefCounted

const Footprints = preload("res://scripts/core/footprints.gd")
const Terrain = preload("res://scripts/core/movement.gd").Terrain

static func create(size: Vector2i, rng: RandomNumberGenerator, home: Vector2i, sites: Array, hamlets: Array, guarded := []) -> Dictionary:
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
    _lay_roads(terrain, size, plots, home, sites, guarded)
    Footprints.clear_perimeter(terrain, cells)
    return terrain

## One road network for the region (#718): every site joins the nearest road, so roads branch and never run side by side.
## Sites join from the nearest to the farthest, except that a site left without room joins first in the next try.
static func _lay_roads(terrain: Dictionary, size: Vector2i, cells: Dictionary, home: Vector2i, sites: Array, guarded: Array) -> void:
    var facing := Footprints.orientations(cells)
    var ends := []
    var closed := {}  # a road ends at a site and never runs on through it, because guards would block it
    for site: Vector2i in sites:
        ends.append(site + facing.get(site, Vector2i.ZERO))
        if not facing.has(site):
            closed[site] = true
    var reach := {}  # guards attack here, so only the road to their own site may enter (#864)
    for site: Vector2i in guarded:
        for y in range(-1, 2):
            for x in range(-1, 2):
                reach[site + Vector2i(x, y)] = site
    var order := range(ends.size())
    order.sort_custom(func(a: int, b: int) -> bool:
        var near: int = _steps(ends[a], home)
        var far: int = _steps(ends[b], home)
        return near < far or (near == far and a < b))
    var roads := {}
    # A site that finds no way, or only one beside another road, is served first in the next try.
    for attempt in ORDER_TRIES:
        roads = {home + facing[home]: true}
        var crowded := -1
        for index: int in order:
            var way := _branch(terrain, size, cells, roads, closed, reach, ends[index], attempt == ORDER_TRIES - 1)
            var stuck: bool = way.is_empty() and not roads.has(ends[index])
            for tile: Vector2i in way:
                roads[tile] = true
            if stuck or way.any(func(tile: Vector2i) -> bool: return _doubled(roads, tile)):
                crowded = index
                if attempt < ORDER_TRIES - 1:
                    break
        if crowded < 0:
            break
        order.erase(crowded)
        order.push_front(crowded)
    for tile: Vector2i in roads.keys() + facing.keys():  # a gate stands on firm ground
        terrain[tile] = Terrain.ROAD

const ORDER_TRIES := 8

## Whether `tile` is part of a 2x2 block of road.
static func _doubled(roads: Dictionary, tile: Vector2i) -> bool:
    for corner: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
        var from: Vector2i = tile + corner
        if roads.has(from) and roads.has(from + Vector2i.RIGHT) and roads.has(from + Vector2i.DOWN) and roads.has(from + Vector2i.ONE):
            return true
    return false

static func _steps(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)

const STEP_COST := 4
const TURN_COST := 1
const ROUGH_COST := 2
const BARRIER_COST := 10  # a bridge or a pass
const BESIDE_COST := 24  # beside another road
const WIDER_COST := 200  # only when there is no other way
const EDGE_COST := 40  # the neighbouring region is mirrored there, so a road along the edge would be doubled

## The cheapest way from `site` to a road that exists. A state is a tile and the direction it was entered in.
static func _branch(terrain: Dictionary, size: Vector2i, cells: Dictionary, roads: Dictionary, closed: Dictionary, reach: Dictionary,
        site: Vector2i, squeeze: bool) -> Array[Vector2i]:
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
                if not terrain.has(next) or cells.has(next) or closed.has(next) or reach.get(next, site) != site:
                    continue
                var widens := _widens(roads, tile, next, Footprints.SIDES[side])
                if widens and not squeeze:
                    continue
                var total: int = cost + (0 if state.z in [side, 4] else TURN_COST)
                if widens:
                    total += WIDER_COST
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
    if squeeze:
        push_error("No road can reach the site at %s" % site)
    return way

## Whether this step would run beside a road and make it two squares wide.
static func _widens(roads: Dictionary, tile: Vector2i, next: Vector2i, step: Vector2i) -> bool:
    if roads.has(tile) and roads.has(next):
        return false
    var across := Vector2i(step.y, step.x)
    return (roads.has(tile + across) and roads.has(next + across)) or (roads.has(tile - across) and roads.has(next - across))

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
