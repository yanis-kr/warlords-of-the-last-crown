extends RefCounted

## Small piles of gold off the roads, some with a few guards: something to find for a hero with a small army (#745, TAD 24.6).
## They come after the terrain, the roads and every other site, with random numbers of their own, so nothing else on a map
## changes. A map names its piles in GOLD_PILES and mirrors one region's squares to every kingdom in gold_copies().

const Movement = preload("res://scripts/core/movement.gd")

const NAME := "Gold Pile"
const STEP := 10
const OPEN_GOLD := Vector2i(50, 150)
const GUARDED_GOLD := Vector2i(120, 200)
## The owner's measure (#745): a few troops beat every group, one Cavalry often falls, and the last group beats a new hero who comes alone.
const GUARDS := [{"spearmen": 5}, {"archers": 3}, {"spearmen": 8}, {"spearmen": 5, "archers": 2}]
## Squares between a pile and any other pile, site or gate. Guards keep farther away, so that nothing else is in their reach.
const OPEN_ROOM := 3
const GUARDED_ROOM := 4
## Each pile takes the emptiest of this many squares drawn at random: spread out, but not in a pattern.
const DRAWS := 12

static func site(gold: int, guards := {}) -> Dictionary:
    return {"name": NAME, "gold": gold, "guarded": not guards.is_empty(), "guardians": guards.duplicate()}

static func place(layout: Dictionary, cells: Dictionary, rules: GDScript, map_seed: int, reserved := []) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("gold-piles:%d" % map_seed)
    var taken: Array[Vector2i] = []
    taken.assign(layout.locations.keys())
    taken.append_array(reserved)
    for gate: Vector2i in cells.values():
        if gate not in taken:
            taken.append(gate)
    var squares := _squares(layout, cells, rules)
    var wide := squares.filter(func(copies: Array) -> bool:
        return copies.all(func(tile: Vector2i) -> bool: return _harmless(layout, cells, tile)))
    for index: int in rules.GOLD_PILES.guarded + rules.GOLD_PILES.open:
        var guarded: bool = index < rules.GOLD_PILES.guarded
        var copies := _emptiest(wide, taken, GUARDED_ROOM, rng) if guarded else []
        if copies.is_empty():  # an open pile, or a full map without room for more guards
            guarded = false
            copies = _emptiest(squares, taken, OPEN_ROOM, rng)
        var bounds := GUARDED_GOLD if guarded else OPEN_GOLD
        @warning_ignore("integer_division")
        var gold := rng.randi_range(bounds.x / STEP, bounds.y / STEP) * STEP
        var guards: Dictionary = GUARDS[rng.randi_range(0, GUARDS.size() - 1)] if guarded else {}
        for tile: Vector2i in copies:
            layout.locations[tile] = site(gold, guards)
            taken.append(tile)

## The squares of one region, each as its copies for all kingdoms, where every copy is open ground that can be walked to.
static func _squares(layout: Dictionary, cells: Dictionary, rules: GDScript) -> Array:
    var walked := _walked(layout, cells)
    var found := []
    for y: int in rules.GOLD_REGION.y:
        for x: int in rules.GOLD_REGION.x:
            var copies: Array[Vector2i] = rules.gold_copies(Vector2i(x, y))
            if copies.all(func(tile: Vector2i) -> bool:
                    return walked.has(tile) and layout.terrain[tile] != Movement.Terrain.ROAD and tile != layout.burial_tile):
                found.append(copies)
    return found

## Ground that can be reached on foot from the first capital; every gate is connected to it.
static func _walked(layout: Dictionary, cells: Dictionary) -> Dictionary:
    var seen := {}
    var queue: Array[Vector2i] = [layout.factions[1].capital.tile]
    while not queue.is_empty():
        var tile: Vector2i = queue.pop_back()
        for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            var next := tile + side
            if not seen.has(next) and not cells.has(next) and Movement.is_ground_passable(layout.terrain, next):
                seen[next] = true
                queue.append(next)
    return seen

## Guards strike on the eight squares around them. No road runs there and no relic lies there, and the ring outside is open ground, so whoever
## does not want the fight can walk around it.
static func _harmless(layout: Dictionary, cells: Dictionary, tile: Vector2i) -> bool:
    var terrain: Dictionary = layout.terrain
    for y in range(-2, 3):
        for x in range(-2, 3):
            var near := tile + Vector2i(x, y)
            if cells.has(near) or not Movement.is_ground_passable(terrain, near):
                return false
            if maxi(absi(x), absi(y)) == 1 and (terrain[near] == Movement.Terrain.ROAD or near == layout.burial_tile):
                return false
    return true

static func _emptiest(squares: Array, taken: Array[Vector2i], room: int, rng: RandomNumberGenerator) -> Array:
    var drawn := []
    for draw in mini(DRAWS, squares.size()):
        drawn.append(squares[rng.randi_range(0, squares.size() - 1)])
    var best := _widest(drawn, taken, room)
    return best if not best.is_empty() else _widest(squares, taken, room)  # a full map: look everywhere

static func _widest(squares: Array, taken: Array[Vector2i], room: int) -> Array:
    var best := []
    var widest := room - 1
    for copies: Array in squares:
        var space := _space(copies, taken)
        if space > widest:
            widest = space
            best = copies
    return best

## The distance from the nearest other thing; the copies of one square near a border count as well.
static func _space(copies: Array, taken: Array[Vector2i]) -> int:
    var least := 1000
    for index in copies.size():
        for other: Vector2i in copies.slice(index + 1) + taken:
            var apart: Vector2i = (copies[index] - other).abs()
            least = mini(least, maxi(apart.x, apart.y))
    return least
