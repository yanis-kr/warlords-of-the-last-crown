extends RefCounted

## Large areas of slow ground have grass lanes, the same for every kingdom (#909).
const Game = preload("res://scripts/core/game_state.gd")
const Lanes = preload("res://scripts/core/open_lanes.gd")
const Terrain = Game.Movement.Terrain

static func run(check: Callable) -> void:
    for scenario: String in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE, Game.CLASSIC]:
        for map_seed in [1, 11, 42]:
            var rules: GDScript = Game.SCENARIOS[scenario]
            var layout: Dictionary = rules.create_map(map_seed)
            var before: Dictionary = layout.terrain.duplicate()
            Lanes.lay(layout, rules, map_seed)
            var slow := {}
            var same := true
            for y: int in rules.GOLD_REGION.y:
                for x: int in rules.GOLD_REGION.x:
                    var copies: Array[Vector2i] = rules.gold_copies(Vector2i(x, y))
                    if copies.all(func(copy: Vector2i) -> bool: return before[copy] in Lanes.SLOW):
                        slow[Vector2i(x, y)] = true
                    var changed: Array = copies.map(func(copy: Vector2i) -> bool: return layout.terrain[copy] != before[copy])
                    same = same and changed.count(true) in [0, copies.size()]
            var least := 100.0
            for area: Array[Vector2i] in Lanes.areas(slow):
                if area.size() >= Lanes.LEAST_AREA:
                    var grass := area.filter(func(tile: Vector2i) -> bool: return layout.terrain[tile] == Terrain.GRASSLAND).size()
                    least = minf(least, grass * 100.0 / area.size())
            check.call(same, "%s %d: every kingdom gets the same lanes" % [scenario, map_seed])
            check.call(least >= 30, "%s %d: at least 30%% of every large slow area is grass: %d%%" % [scenario, map_seed, least])
            check.call(before.keys().all(func(tile: Vector2i) -> bool:
                return layout.terrain[tile] == before[tile] or (before[tile] in Lanes.SLOW and layout.terrain[tile] == Terrain.GRASSLAND)),
                "%s %d: only slow ground changes" % [scenario, map_seed])
    _block(check)

## A plain block of hills: enough grass, in lanes that lead from the open ground to the site inside, and hills around a lair.
static func _block(check: Callable) -> void:
    var rules: GDScript = Game.SCENARIOS[Game.SEEDED_SMALL]
    var layout := {"terrain": {}, "locations": {Vector2i(12, 9): {"name": "Chest"}, Vector2i(20, 9): {"production": {"dragons": {}}}},
        "burial_tile": Vector2i(16, 9)}
    for y in 40:
        for x in 40:
            layout.terrain[Vector2i(x, y)] = Terrain.GRASSLAND
    var block := Rect2i(6, 3, 18, 13)
    for y in range(block.position.y, block.end.y):
        for x in range(block.position.x, block.end.x):
            for copy: Vector2i in rules.gold_copies(Vector2i(x, y)):
                layout.terrain[copy] = Terrain.HILLS
    Lanes.lay(layout, rules, 5)
    var grass := {}
    for y in range(block.position.y, block.end.y):
        for x in range(block.position.x, block.end.x):
            if layout.terrain[Vector2i(x, y)] == Terrain.GRASSLAND:
                grass[Vector2i(x, y)] = true
    var share := grass.size() * 100.0 / block.get_area()
    check.call(share >= 30 and share < 45, "a large area is about a third grass: %d%%" % share)
    var lost := grass.duplicate()
    var queue: Array = grass.keys().filter(func(tile: Vector2i) -> bool:
        return Lanes.SIDES.any(func(side: Vector2i) -> bool: return not block.has_point(tile + side)))
    while not queue.is_empty():
        var tile: Vector2i = queue.pop_back()
        if lost.erase(tile):
            for side: Vector2i in Lanes.SIDES:
                if lost.has(tile + side):
                    queue.append(tile + side)
    check.call(lost.is_empty() and grass.has(Vector2i(12, 9)), "every lane starts at open ground and one leads to the chest")
    var lair := true
    for direction: Vector2i in Game.Movement.DIRECTIONS:
        lair = lair and layout.terrain[Vector2i(20, 9) + direction] == Terrain.HILLS
    check.call(lair, "the Dragon Lair stays among hills")
