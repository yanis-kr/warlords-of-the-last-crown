extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")

# Every offset is relative to the interaction anchor. Facing the two opening
# gates toward each other keeps the four-step road clear on mirrored maps.
static func castle(horizontal: int, vertical: int, rotated := false) -> Array[Vector2i]:
    var offsets: Array[Vector2i] = []
    for y in (3 if rotated else 2):
        for x in (2 if rotated else 3):
            offsets.append(Vector2i((x - 1 if horizontal == 0 else x * horizontal), y * vertical))
    return offsets

static func _offsets(scenario: String, gate: Vector2i, homes: Array, size: Vector2i) -> Array[Vector2i]:
    if scenario == "tutorial":
        if gate not in homes:
            return castle(1, -1, true)
        return castle(-1 if gate.x < size.x / 2 else 1, 1)
    var north := gate.y < size.y / 2
    if scenario == "small" and gate not in homes and gate.y in [13, 26]:
        return castle(0, -1 if north else 1)
    var vertical := -1 if north else 1
    for home: Vector2i in homes:
        var forward := 1
        if scenario == "standard":
            forward = 1 if home.x < size.x / 2 else -1
        elif scenario != "large":
            forward = 1 if home.y < size.y / 2 else -1
        if gate == home:
            return castle(-forward, vertical)
        if gate == home + Vector2i(4 * forward, 0):
            return castle(forward, vertical)
    if scenario == "standard":
        return castle(1 if gate.x < size.x / 2 else -1, -vertical)
    return castle(1 if north or scenario == "large" else -1, -vertical)

# The anchor is the settlement's stable key, independent of its owner and name.
# Build on a fresh dictionary so failed validation cannot partially replace a map.
static func build(layout: Dictionary, scenario: String, size: Vector2i) -> Dictionary:
    var gates := {}
    for faction in layout.factions.values():
        if not faction is Dictionary or not faction.get("capital") is Dictionary:
            return {}
        var gate = faction.capital.get("tile")
        if not gate is Vector2i or gates.has(gate):
            return {}
        gates[gate] = faction.capital
    var homes := gates.keys()
    for gate in layout.hamlets:
        if not gate is Vector2i or gates.has(gate) or not layout.hamlets[gate] is Dictionary \
                or layout.hamlets[gate].get("tile") != gate:
            return {}
        gates[gate] = layout.hamlets[gate]
    var cells := {}
    for gate: Vector2i in gates:
        var offsets := _offsets(scenario, gate, homes, size)
        if not Movement.is_ground_passable(layout.terrain, gate):
            return {}
        for offset in offsets:
            var cell := gate + offset
            if not Rect2i(Vector2i.ZERO, size).has_point(cell) or cells.has(cell) \
                    or layout.locations.has(cell) or layout.burial_tile == cell:
                return {}
            cells[cell] = gate
    for gate: Vector2i in gates:
        var accessible := false
        for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            var approach: Vector2i = gate + direction
            if not cells.has(approach) and Movement.is_ground_passable(layout.terrain, approach) \
                    and not layout.locations.get(approach, {}).get("guarded", false):
                accessible = true
                break
        if not accessible:
            return {}
    return cells

static func valid_positions(layout: Dictionary, cells: Dictionary) -> bool:
    var occupied := {}
    var owners := {}
    for faction in layout.factions.values():
        owners[faction.capital.tile] = faction.capital.owner
    for gate in layout.hamlets:
        owners[gate] = layout.hamlets[gate].owner
    for id in layout.factions:
        var armies = layout.factions[id].get("armies")
        if not armies is Dictionary:
            return false
        for army in armies.values():
            if not army is Dictionary or not army.get("tile") is Vector2i:
                return false
            var tile: Vector2i = army.tile
            if not layout.terrain.has(tile) or occupied.has(tile) or cells.get(tile, tile) != tile \
                    or owners.get(tile, id) != id or not army.get("heroes") is Array or army.heroes.size() > 3:
                return false
            occupied[tile] = true
    return true

# Retain a ground bypass when procedural water or mountains pinch a road
# against a plot. Never lower road costs or use the interior as a through road.
static func clear_perimeter(terrain: Dictionary, cells: Dictionary) -> void:
    for cell: Vector2i in cells:
        for direction in Movement.DIRECTIONS:
            var tile: Vector2i = cell + direction
            if terrain.has(tile) and not cells.has(tile) and not Movement.is_ground_passable(terrain, tile):
                terrain[tile] = Movement.Terrain.GRASSLAND
