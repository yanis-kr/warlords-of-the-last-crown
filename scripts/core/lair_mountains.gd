extends RefCounted

## A Dragon Lair stands at the foot of mountains, never in woods or on open plains (owner, #864, TAD v0.15 section 3).
## This comes after the roads: the mountains close the sides that no road uses, and every place can still be reached.
## Where two kingdoms start on mirrored halves, the other half gets the same hills, so that no kingdom has longer ways.

const Movement = preload("res://scripts/core/movement.gd")
const Footprints = preload("res://scripts/core/footprints.gd")
const Terrain = Movement.Terrain
const SIDES := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

static func raise(layout: Dictionary, cells: Dictionary) -> void:
    var last: Vector2i = layout.terrain.keys().max()
    var mirrored: bool = layout.factions.size() == 2
    for lair: Vector2i in layout.locations:
        if not layout.locations[lair].get("production", {}).has("dragons"):
            continue
        _clear_woods(layout, cells, lair, last, mirrored)
        var sides := SIDES.duplicate()
        sides.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
            var more := _range(layout, cells, lair, a, last, mirrored).size()
            var less := _range(layout, cells, lair, b, last, mirrored).size()
            return more > less or (more == less and SIDES.find(a) < SIDES.find(b)))
        for side: Vector2i in sides:
            var trial: Dictionary = layout.terrain.duplicate()
            for tile: Vector2i in _range(layout, cells, lair, side, last, mirrored):
                trial[tile] = Terrain.MOUNTAINS
                if mirrored:
                    trial[last - tile] = Terrain.MOUNTAINS
            if Footprints.connected(trial, cells, layout.locations.keys() + [layout.burial_tile]):
                layout.terrain = trial
                break

## The squares behind the lair, seen from the opposite side, that can become mountains.
static func _range(layout: Dictionary, cells: Dictionary, lair: Vector2i, side: Vector2i, last: Vector2i,
        mirrored: bool) -> Array[Vector2i]:
    var found: Array[Vector2i] = []
    var across := Vector2i(side.y, side.x)
    for row in range(0, 3):
        for along in range(-1, 2):
            var tile := lair + side * row + across * along
            if (row > 0 or along != 0) and _free(layout, cells, tile) and (not mirrored or _free(layout, cells, last - tile)):
                found.append(tile)
    return found

static func _free(layout: Dictionary, cells: Dictionary, tile: Vector2i) -> bool:
    return layout.terrain.get(tile, Terrain.ROAD) not in [Terrain.ROAD, Terrain.WATER] and not cells.has(tile) \
        and not layout.locations.has(tile) and tile != layout.burial_tile

static func _clear_woods(layout: Dictionary, cells: Dictionary, lair: Vector2i, last: Vector2i, mirrored: bool) -> void:
    if layout.terrain[lair] != Terrain.ROAD:
        layout.terrain[lair] = Terrain.HILLS
        if mirrored and _free(layout, cells, last - lair):
            layout.terrain[last - lair] = Terrain.HILLS
    for offset: Vector2i in Movement.DIRECTIONS:
        var tile := lair + offset
        if layout.terrain.get(tile, -1) == Terrain.FOREST and _free(layout, cells, tile):
            layout.terrain[tile] = Terrain.HILLS
            if mirrored and _free(layout, cells, last - tile):
                layout.terrain[last - tile] = Terrain.HILLS
