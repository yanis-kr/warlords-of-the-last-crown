extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const WATCH := 3
const DEFENSE := 2
const REGULAR := ["spearmen", "archers", "cavalry", "giant_eagles", "heavy_shooters"]

static func distance(a: Vector2i, b: Vector2i) -> int:
    var delta := (a - b).abs()
    return maxi(delta.x, delta.y)

# One lay-by near the midpoint of each frontier. Leave the road itself open.
static func place(layout: Dictionary, cells: Dictionary, radius: int) -> Dictionary:
    var gates := []
    for faction: Dictionary in layout.factions.values():
        gates.append(faction.capital.tile)
    var candidates := []
    for tile: Vector2i in layout.terrain:
        if cells.has(tile) or layout.locations.has(tile) or layout.burial_tile == tile \
                or layout.terrain[tile] == Movement.Terrain.ROAD or not Movement.is_ground_passable(layout.terrain, tile):
            continue
        var road := false
        var blocked := false
        for side: Vector2i in Movement.DIRECTIONS:
            var near := tile + side
            if layout.locations.get(near, {}).get("guarded", false) or cells.has(near):
                blocked = true
                break
            if side.length_squared() == 1 and layout.terrain.get(near) == Movement.Terrain.ROAD and not layout.locations.has(near):
                road = true
        if road and not blocked and gates.all(func(g: Vector2i) -> bool: return distance(tile, g) > radius):
            candidates.append(tile)
    var towers := {}
    if radius == 4:
        # The two bridges on the authored 24-square board have opposite approaches.
        for tile in [Vector2i(5, 10), Vector2i(18, 13)]:
            if tile in candidates:
                towers[tile] = {"owner": 0, "surveyed": {}}
        return towers
    for a: Vector2i in gates:
        for b: Vector2i in gates:
            if a >= b:
                continue
            var mid := (a + b) / 2
            if gates.size() > 2 and a.x != b.x and a.y != b.y:
                continue
            if gates.any(func(g: Vector2i) -> bool: return g != a and g != b and distance(g, mid) < distance(a, mid)):
                continue
            var best := Vector2i(-1, -1)
            var score := 2147483647
            for tile: Vector2i in candidates:
                if distance(tile, mid) > maxi(5, distance(a, b) / 3):
                    continue
                var cost := tile.distance_squared_to(mid) + 3 * absi(distance(tile, a) - distance(tile, b))
                if cost >= score or towers.keys().any(func(t: Vector2i) -> bool: return distance(t, tile) <= WATCH * 2):
                    continue
                best = tile
                score = cost
            if best.x >= 0:
                towers[best] = {"owner": 0, "surveyed": {}}
    return towers

static func reveal(area: Dictionary, terrain: Dictionary, center: Vector2i, radius: int) -> void:
    for y in range(center.y - radius, center.y + radius + 1):
        for x in range(center.x - radius, center.x + radius + 1):
            var tile := Vector2i(x, y)
            if terrain.has(tile):
                area[tile] = true

static func sighting(day: int, actor: int, army: Dictionary, direction: Vector2i) -> Dictionary:
    var main := ""
    var strength := 0
    for troop: String in army.troops:
        var value: int = army.troops[troop] * Movement.TROOPS[troop].get("leadership", 1)
        if value > strength:
            main = troop
            strength = value
    return {"day": day, "faction": actor, "tile": army.tile, "direction": direction,
        "troop": main, "size": "large" if Movement.leadership_used(army.troops) >= 20 else "small"}

static func valid_sighting(row: Variant, today: int) -> bool:
    return row is Dictionary and row.size() == 6 and row.get("day") is int and row.day > 0 and row.day <= today \
        and row.get("faction") is int and row.faction > 0 and row.get("tile") is Vector2i \
        and row.get("direction") is Vector2i and distance(row.direction, Vector2i.ZERO) <= 1 \
        and row.get("troop") is String and (row.troop == "" or Movement.TROOPS.has(row.troop)) \
        and row.get("size") in ["small", "large"]

static func valid(data: Dictionary) -> bool:
    if not data.get("towers", {}) is Dictionary or not data.get("sightings", {}) is Dictionary:
        return false
    for tile: Variant in data.get("towers", {}):
        var site: Variant = data.towers[tile]
        if not tile is Vector2i or not Movement.is_ground_passable(data.terrain, tile) \
                or data.locations.has(tile) or tile == data.burial_tile or not site is Dictionary \
                or not site.get("surveyed") is Dictionary or not site.get("owner") is int:
            return false
        for viewer: Variant in site.surveyed:
            if not viewer is int or not data.factions.has(viewer) or site.surveyed[viewer] != true:
                return false
        if site.owner == 0:
            if site.size() != 2:
                return false
            continue
        if not data.factions.has(site.owner) or site.get("troop") not in REGULAR or not site.get("origins") is Dictionary \
                or not site.get("day") is int or site.day < 1 or site.day > data.day or not site.get("spent") is Vector2i \
                or site.spent.y <= 0 or site.spent.x < 0 or site.spent.x > site.spent.y:
            return false
        var origins: Variant = site.origins.get(site.troop)
        if site.origins.size() != 1 or not origins is Dictionary or origins.size() != 1 \
                or origins.keys()[0] not in preload("res://scripts/core/troop_roster.gd").ORIGINS or origins.values()[0] != 1:
            return false
    for viewer: Variant in data.get("sightings", {}):
        if not viewer is int or not data.factions.has(viewer) or not data.sightings[viewer] is Dictionary:
            return false
        for key: Variant in data.sightings[viewer]:
            var row: Variant = data.sightings[viewer][key]
            if not key is Vector2i or not valid_sighting(row, data.day) or row.faction != key.x \
                    or key.x == viewer or not data.factions.has(key.x) or not data.terrain.has(row.tile):
                return false
    return true

static func approaches(terrain: Dictionary, towers: Dictionary) -> Dictionary:
    var result := {}
    for tile: Vector2i in towers:
        for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            if terrain.get(tile + side) == Movement.Terrain.ROAD:
                result[tile] = side
                break
    return result
