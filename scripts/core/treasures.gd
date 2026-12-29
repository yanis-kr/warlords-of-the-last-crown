extends RefCounted

## More treasure chests and the Ancient Tomes (#892, TAD 24.1 and 24.7). They come after everything else on the map, with
## random numbers of their own, so nothing that was there before moves. A map names its numbers for each kingdom in
## TREASURES and mirrors one region's squares to every kingdom in gold_copies(), as for gold piles.

const GoldPiles = preload("res://scripts/core/gold_piles.gd")
const Sites = preload("res://scripts/core/extra_small_scenario.gd")

const TOME_NAME := "Ancient Tome"
const TOME_EXPERIENCE := 200
const ROOM := 3
## On a full map two squares still keep a treasure out of the reach of any guard.
const LEAST_ROOM := 2

static func tome_site() -> Dictionary:
    return {"name": TOME_NAME, "guarded": false, "tome": TOME_EXPERIENCE}

static func place(layout: Dictionary, cells: Dictionary, rules: GDScript, map_seed: int, reserved := []) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("treasures:%d" % map_seed)
    var taken: Array[Vector2i] = []
    taken.assign(layout.locations.keys())
    taken.append_array(reserved)
    for gate: Vector2i in cells.values():
        if gate not in taken:
            taken.append(gate)
    var squares := GoldPiles._squares(layout, cells, rules)
    for index: int in rules.TREASURES.chests + rules.TREASURES.tomes:
        var copies := GoldPiles._emptiest(squares, taken, ROOM, rng)
        if copies.is_empty():
            copies = GoldPiles._emptiest(squares, taken, LEAST_ROOM, rng)
        for tile: Vector2i in copies:
            layout.locations[tile] = tome_site() if index < rules.TREASURES.tomes else Sites.chest_site("Medium")
            taken.append(tile)
