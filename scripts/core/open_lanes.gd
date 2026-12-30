extends RefCounted

## Grass lanes through large areas of forest, hills, swamp and snow, so that a hero without the skills of a Ranger gets
## through them and to what lies inside (owner, #909, TAD v0.15 section 3). They come after everything else on the map and
## only turn slow ground into grass, so no site, road or barrier moves. Lanes are laid in one region and mirrored to every
## kingdom by gold_copies(), as gold piles are.

const Movement = preload("res://scripts/core/movement.gd")
const Terrain = Movement.Terrain

const SLOW := [Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.SNOW]
const SIDES := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
## Smaller patches are quickly walked around.
const LEAST_AREA := 16
const GRASS_PERCENT := 30

static func lay(layout: Dictionary, rules: GDScript, map_seed: int) -> void:
    var lairs: Array = layout.locations.keys().filter(func(tile: Vector2i) -> bool:
        return layout.locations[tile].get("production", {}).has("dragons"))
    var slow := {}
    var sites := {}
    var kept := {}  # a Dragon Lair stands among hills
    for y: int in rules.GOLD_REGION.y:
        for x: int in rules.GOLD_REGION.x:
            var tile := Vector2i(x, y)
            var copies: Array[Vector2i] = rules.gold_copies(tile)
            if not copies.all(func(copy: Vector2i) -> bool: return layout.terrain[copy] in SLOW):
                continue
            slow[tile] = true
            if copies.any(func(copy: Vector2i) -> bool: return layout.locations.has(copy)):
                sites[tile] = true
            if copies.any(func(copy: Vector2i) -> bool:
                    return lairs.any(func(lair: Vector2i) -> bool: return maxi(absi(lair.x - copy.x), absi(lair.y - copy.y)) <= 1)):
                kept[tile] = true
    for area: Array[Vector2i] in areas(slow):
        if area.size() >= LEAST_AREA:
            for tile: Vector2i in _lanes(layout, rules, area, slow, sites, kept, map_seed):
                for copy: Vector2i in rules.gold_copies(tile):
                    layout.terrain[copy] = Terrain.GRASSLAND

## The connected areas of these squares, also across corners.
static func areas(squares: Dictionary) -> Array:
    var left := squares.duplicate()
    var found := []
    for start: Vector2i in squares:
        if not left.erase(start):
            continue
        var area: Array[Vector2i] = [start]
        var index := 0
        while index < area.size():
            for direction: Vector2i in Movement.DIRECTIONS:
                if left.erase(area[index] + direction):
                    area.append(area[index] + direction)
            index += 1
        found.append(area)
    return found

## First a lane to every site, then lanes to the squares farthest from open ground, until enough of the area is grass.
static func _lanes(layout: Dictionary, rules: GDScript, area: Array[Vector2i], slow: Dictionary, sites: Dictionary,
        kept: Dictionary, map_seed: int) -> Dictionary:
    var grass := {}
    var wanted := ceili(area.size() * GRASS_PERCENT / 100.0)
    var goals := area.filter(func(tile: Vector2i) -> bool: return sites.has(tile) and not kept.has(tile))
    while true:
        var ways := _ways(layout, rules, area, slow, kept, grass)
        var farthest := Vector2i(-1, -1)
        var most := Vector2i(-1, 0)
        var reached := goals.filter(func(tile: Vector2i) -> bool: return ways.has(tile))
        if reached.is_empty() and grass.size() >= wanted:
            return grass
        for tile: Vector2i in (reached if not reached.is_empty() else ways.keys()):
            var rank := Vector2i(ways[tile].steps, hash("%d:%d:%d" % [map_seed, tile.x, tile.y]))
            if rank > most:
                most = rank
                farthest = tile
        if most.x < 0:
            return grass
        goals.erase(farthest)
        while ways.has(farthest):
            grass[farthest] = true
            farthest = ways[farthest].next
    return grass

## For every slow square the number of steps to open ground and the next square on that way.
static func _ways(layout: Dictionary, rules: GDScript, area: Array[Vector2i], slow: Dictionary, kept: Dictionary,
        grass: Dictionary) -> Dictionary:
    var ways := {}
    var queue: Array[Vector2i] = []
    for tile in area:
        if grass.has(tile) or kept.has(tile):
            continue
        for side: Vector2i in SIDES:
            var next := tile + side
            if grass.has(next) or (not slow.has(next) and _in_region(rules, next) and Movement.is_ground_passable(layout.terrain, next)):
                ways[tile] = {"steps": 1, "next": next}
                queue.append(tile)
                break
    var members := {}
    for tile in area:
        members[tile] = true
    if queue.is_empty() and grass.is_empty():  # closed in by water and mountains: begin anywhere
        for tile in area:
            if not kept.has(tile):
                ways[tile] = {"steps": 1, "next": Vector2i(-1, -1)}
                queue.append(tile)
                break
    var index := 0
    while index < queue.size():
        var tile := queue[index]
        index += 1
        for side: Vector2i in SIDES:
            var next := tile + side
            if members.has(next) and not ways.has(next) and not grass.has(next) and not kept.has(next):
                ways[next] = {"steps": ways[tile].steps + 1, "next": tile}
                queue.append(next)
    return ways

static func _in_region(rules: GDScript, tile: Vector2i) -> bool:
    return Rect2i(Vector2i.ZERO, rules.GOLD_REGION).has_point(tile)
