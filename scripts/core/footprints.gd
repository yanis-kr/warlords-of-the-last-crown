extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const SIDES := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

# TAD v0.10 section 5: every castle is 3x3 with a single gate centered on the side it faces. Offsets are
# relative to the gate, which stays inside the footprint and remains the settlement's stable key.
static func centered(outward: Vector2i) -> Array[Vector2i]:
    match outward:
        Vector2i.LEFT: return rectangle(Vector2i(3, 3), Vector2i(0, 1))
        Vector2i.RIGHT: return rectangle(Vector2i(3, 3), Vector2i(2, 1))
        Vector2i.UP: return rectangle(Vector2i(3, 3), Vector2i(1, 0))
        Vector2i.DOWN: return rectangle(Vector2i(3, 3), Vector2i(1, 2))
    return []

static func orientations(cells: Dictionary) -> Dictionary:
    var result := {}
    for gate: Vector2i in cells:
        if cells[gate] != gate:
            continue
        for side: Vector2i in SIDES:
            if cells.get(gate + side) != gate:
                result[gate] = side
                break
    return result

# Every offset is relative to the interaction anchor. Facing the two opening
# gates toward each other keeps the four-step road clear on mirrored maps.
static func castle(horizontal: int, vertical: int, rotated := false) -> Array[Vector2i]:
    var size := Vector2i(2, 3) if rotated else Vector2i(3, 2)
    var gate_x := size.x - 1 if horizontal < 0 else (1 if horizontal == 0 else 0)
    return rectangle(size, Vector2i(gate_x, size.y - 1 if vertical < 0 else 0))

static func rectangle(size: Vector2i, entrance: Vector2i) -> Array[Vector2i]:
    var offsets: Array[Vector2i] = []
    if not Rect2i(Vector2i.ZERO, size).has_point(entrance):
        return offsets
    for y in size.y:
        for x in size.x:
            offsets.append(Vector2i(x, y) - entrance)
    return offsets

static func _legacy_offsets(scenario: String, gate: Vector2i, homes: Array, size: Vector2i) -> Array[Vector2i]:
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
static func build(layout: Dictionary, scenario: String, size: Vector2i, legacy := false, migrate := false) -> Dictionary:
    var gates := {}
    for faction in layout.factions.values():
        if not faction is Dictionary or not faction.get("capital") is Dictionary or not faction.capital.has("owner"):
            return {}
        var gate = faction.capital.get("tile")
        if not gate is Vector2i or gates.has(gate):
            return {}
        gates[gate] = faction.capital
    var homes := gates.keys()
    for gate in layout.hamlets:
        if not gate is Vector2i or gates.has(gate) or not layout.hamlets[gate] is Dictionary \
                or layout.hamlets[gate].get("tile") != gate or not layout.hamlets[gate].has("owner"):
            return {}
        gates[gate] = layout.hamlets[gate]
    var unavailable: Dictionary = layout.locations.duplicate()
    unavailable[layout.burial_tile] = true
    if not legacy:
        unavailable.merge(layout.get("artifact_bags", {}))
        for marker: Variant in layout.get("fallen_heroes", {}).values():
            if not marker is Dictionary or not marker.get("tile") is Vector2i:
                return {}
            unavailable[marker.tile] = true
        for faction: Dictionary in layout.factions.values():
            if not faction.get("armies") is Dictionary:
                return {}
            for army: Variant in faction.armies.values():
                if not army is Dictionary or not army.get("tile") is Vector2i:
                    return {}
                if not gates.has(army.tile):
                    unavailable[army.tile] = true
    var cells := {}
    for gate: Vector2i in gates:
        if gates[gate].owner != 0 and not layout.factions.has(gates[gate].owner):
            return {}
        var offsets := _legacy_offsets(scenario, gate, homes, size)
        if not Movement.is_ground_passable(layout.terrain, gate):
            return {}
        if not legacy:
            # Prefer the opening side of the original plot, reusing its gate coordinate.
            var old_side := Vector2i.ZERO
            for side: Vector2i in SIDES:
                if side not in offsets:
                    old_side = side
                    break
            var preferred: Variant = gates[gate].get("gate_facing", old_side)
            if not preferred is Vector2i or preferred not in SIDES:
                return {}
            # Saves from before the 3x3 castles may move a gate to the nearest side that fits (migrate).
            var options := [preferred] if gates[gate].has("gate_facing") and not migrate else [preferred] + SIDES
            offsets = []
            for side: Vector2i in options:
                var candidate := centered(side)
                if not candidate.is_empty() and candidate.all(func(offset: Vector2i) -> bool:
                    var tile := gate + offset
                    return Rect2i(Vector2i.ZERO, size).has_point(tile) and not cells.has(tile) \
                        and (tile == gate or (not unavailable.has(tile) and not gates.has(tile)))):
                    offsets = candidate
                    break
            if offsets.is_empty():
                return {}
        for offset in offsets:
            var cell := gate + offset
            if not Rect2i(Vector2i.ZERO, size).has_point(cell) or cells.has(cell) \
                    or layout.locations.has(cell) or layout.burial_tile == cell:
                return {}
            cells[cell] = gate
    if not legacy:
        return cells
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
    # Legacy ground drops and resurrection markers must stay interactable.
    for tile in layout.get("artifact_bags", {}):
        if cells.get(tile, tile) != tile:
            return false
    for marker in layout.get("fallen_heroes", {}).values():
        if not marker is Dictionary or not marker.get("tile") is Vector2i or cells.get(marker.tile, marker.tile) != marker.tile:
            return false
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

# TAD v0.11 #468: every gate's approach cell is a road tile and all approaches join one road network, so roads
# visibly lead to every settlement. Paths use only passable ground outside any footprint, never water or
# mountains, reuse existing road for free, and run in sorted order so a map seed always yields the same roads.
static func connect_roads(terrain: Dictionary, cells: Dictionary) -> void:
    var Road: int = Movement.Terrain.ROAD
    var facing := orientations(cells)
    var access: Array[Vector2i] = []
    for gate: Vector2i in facing:
        var cell: Vector2i = gate + facing[gate]
        if terrain.has(cell) and not cells.has(cell) and terrain[cell] != Movement.Terrain.WATER:
            access.append(cell)
    access.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
    if access.is_empty():
        return
    for cell: Vector2i in access:
        terrain[cell] = Road
    var network := _road_network(terrain, cells, access[0])
    for target: Vector2i in access:
        if network.has(target):
            continue
        var parents := {target: target}
        var best := {target: 0}
        var queue: Array[Vector2i] = [target]
        var found := Vector2i(-1, -1)
        while not queue.is_empty():
            var tile: Vector2i = queue.pop_front()
            if network.has(tile):
                found = tile
                break
            for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
                var next: Vector2i = tile + side
                if not terrain.has(next) or cells.has(next):
                    continue
                var kind: int = terrain[next]
                if kind == Movement.Terrain.WATER or kind == Movement.Terrain.MOUNTAINS:
                    continue
                var cost: int = best[tile] + (0 if kind == Road else 1)
                if best.has(next) and best[next] <= cost:
                    continue
                best[next] = cost
                parents[next] = tile
                # 0-1 search: free road steps go to the front so cheaper routes are expanded first.
                if kind == Road:
                    queue.push_front(next)
                else:
                    queue.push_back(next)
        if found.x < 0:
            continue
        var step: Vector2i = found
        while step != target:
            terrain[step] = Road
            step = parents[step]
        network = _road_network(terrain, cells, access[0])

static func _road_network(terrain: Dictionary, cells: Dictionary, start: Vector2i) -> Dictionary:
    var seen := {start: true}
    var queue: Array[Vector2i] = [start]
    while not queue.is_empty():
        var tile: Vector2i = queue.pop_back()
        for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
            var next: Vector2i = tile + side
            if not seen.has(next) and not cells.has(next) and terrain.get(next, -1) == Movement.Terrain.ROAD:
                seen[next] = true
                queue.append(next)
    return seen

# Interaction anchors are endpoints. Flood from the surrounding world, never
# using a gate to connect otherwise isolated regions. Ignore mobile occupants.
static func connected(terrain: Dictionary, cells: Dictionary) -> bool:
    var gates := {}
    for gate in cells.values():
        gates[gate] = true
    if gates.is_empty():
        return false
    var start: Vector2i = gates.keys().front()
    var outward := orientations(cells)
    var visited := {}
    for side in Movement.DIRECTIONS:
        var first: Vector2i = start + side
        if not Movement.is_gate_approach(side, outward[start]):
            continue
        if cells.has(first) or visited.has(first) or not Movement.is_ground_passable(terrain, first):
            continue
        var remaining := gates.duplicate()
        var queue: Array[Vector2i] = [first]
        visited[first] = true
        var index := 0
        while index < queue.size():
            var tile := queue[index]
            index += 1
            for direction: Vector2i in Movement.DIRECTIONS:
                var next: Vector2i = tile + direction
                if cells.has(next):
                    if next == cells[next] and Movement.is_gate_approach(-direction, outward[next]):
                        remaining.erase(next)
                    if remaining.is_empty():
                        return true
                elif direction in SIDES and not visited.has(next) and Movement.is_ground_passable(terrain, next):
                    visited[next] = true
                    queue.append(next)
    return false
