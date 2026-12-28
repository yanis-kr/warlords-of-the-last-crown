extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const WATCH := 3
const DEFENSE := 1
const VIEW_BONUS := 2  # squares an army on a tower sees beyond its own scouting range (#775)
const Terrain = Movement.Terrain
const Footprints = preload("res://scripts/core/footprints.gd")
const Guardians = preload("res://scripts/core/guardians.gd")
const Roster = preload("res://scripts/core/troop_roster.gd")
const CAPACITY := 20

# A tower has room for one Dragon or twenty ordinary leadership points.
static func space_used(troops: Dictionary) -> int:
    return CAPACITY if troops == {"dragons": 1} else Movement.leadership_used(troops)

static func distance(a: Vector2i, b: Vector2i) -> int:
    var delta := (a - b).abs()
    return maxi(delta.x, delta.y)

# Build opposite piers on two-seat rivers and one mountain pocket per
# neighboring pair elsewhere. Never reroll the map or move an existing site.
static func place(layout: Dictionary, cells: Dictionary, size: Vector2i) -> Dictionary:
    var towers := {}
    var gates := []
    for faction: Dictionary in layout.factions.values():
        gates.append(faction.capital.tile)
    if gates.size() == 2:
        var y := (size.y >> 1) - 1
        for x in range(3, size.x >> 1):
            var junction := Vector2i(x, y)
            if layout.terrain[junction] != Terrain.ROAD or layout.terrain[junction + Vector2i.DOWN] != Terrain.ROAD:
                continue
            for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
                for length in [3, 2]:
                    var other := size - Vector2i.ONE - junction
                    var trial: Dictionary = layout.terrain.duplicate()
                    if _carve(layout, cells, trial, junction, side, length, true) \
                            and _carve(layout, cells, trial, other, -side, length, true) \
                            and _connected(layout, cells, trial, [junction + side * length, other - side * length]):
                        layout.terrain = trial
                        towers[junction + side * length] = _site(-side, length, "island")
                        towers[other - side * length] = _site(side, length, "island")
                        return towers
    for a: Vector2i in gates:
        for b: Vector2i in gates:
            if a >= b or (gates.size() > 2 and a.x != b.x and a.y != b.y):
                continue
            var mid := (a + b) / 2
            if gates.any(func(g: Vector2i) -> bool: return g != a and g != b and distance(g, mid) < distance(a, mid)):
                continue
            var roads := []
            for tile: Vector2i in layout.terrain:
                if layout.terrain[tile] == Terrain.ROAD and distance(tile, mid) <= distance(a, b) / 3:
                    roads.append(tile)
            roads.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.distance_squared_to(mid) < q.distance_squared_to(mid))
            for road: Vector2i in roads:
                var added := false
                for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
                    var center: Vector2i = road + side * 2
                    if towers.keys().any(func(t: Vector2i) -> bool: return distance(t, center) <= WATCH * 2) \
                            or gates.any(func(t: Vector2i) -> bool: return distance(t, center) <= 7):
                        continue
                    var trial: Dictionary = layout.terrain.duplicate()
                    if _carve(layout, cells, trial, road, side, 2, false) and _connected(layout, cells, trial, towers.keys()+[center]):
                        layout.terrain = trial
                        towers[center] = _site(-side, 2, "mountain")
                        added = true
                        break
                if added:
                    break
    return towers

static func _site(direction: Vector2i, length: int, variant: String) -> Dictionary:
    return {"owner": 0, "surveyed": {}, "approach": direction, "length": length, "variant": variant,
        "garrison": {}, "garrison_origins": {}, "garrison_fatigue": {}, "garrison_capacity": CAPACITY}

# Neutral troops hold every new tower to its full capacity (#775): Spearmen, on
# most maps with some Archers. One guard for the whole map, so no seat has an easier tower.
static func guard(towers: Dictionary, match_seed: int) -> void:
    var random := RandomNumberGenerator.new()
    random.seed = hash([match_seed, "watchtower guard"])
    var archers := random.randi_range(0, 3) * 2
    var troops := {"spearmen": CAPACITY - archers * Movement.TROOPS.archers.leadership}
    if archers > 0:
        troops["archers"] = archers  # a String key: saves refuse the StringName a dot makes
    for site: Dictionary in towers.values():
        site.garrison = troops.duplicate()
        site.garrison_origins = Roster.from_counts(troops, Roster.NEUTRAL)

static func _connected(layout: Dictionary, cells: Dictionary, trial: Dictionary, towers: Array) -> bool:
    return Footprints.connected(trial, cells, layout.locations.keys()+[layout.burial_tile]+towers)

static func _carve(layout: Dictionary, cells: Dictionary, trial: Dictionary, road: Vector2i,
        side: Vector2i, length: int, island: bool) -> bool:
    var center := road + side * length
    if cells.has(road) or layout.locations.has(road) or road == layout.burial_tile or trial.get(road) != Terrain.ROAD:
        return false
    for y in range(-1, 2):
        for x in range(-1, 2):
            var t := center + Vector2i(x, y)
            if not trial.has(t) or trial[t] == Terrain.ROAD or cells.has(t) or layout.locations.has(t) or t == layout.burial_tile:
                return false
            if not island and trial[t] == Terrain.WATER:
                return false
            if island and t == center and trial[t] != Terrain.WATER:
                return false
            trial[t] = Terrain.WATER if island else Terrain.MOUNTAINS
    for step in range(1, length + 1):
        var t := road + side * step
        if not trial.has(t) or cells.has(t) or layout.locations.has(t) or t == layout.burial_tile or trial[t] == Terrain.ROAD:
            return false
        if not Guardians.triggers(layout.locations, t, true).is_empty():
            return false  # the road to the tower keeps out of the guards' reach (#864)
        trial[t] = Terrain.GRASSLAND
    return true

static func reveal(area: Dictionary, terrain: Dictionary, center: Vector2i, radius: int) -> void:
    for y in range(center.y - radius, center.y + radius + 1):
        for x in range(center.x - radius, center.x + radius + 1):
            var tile := Vector2i(x, y)
            if terrain.has(tile):
                area[tile] = true

static func sighting(day: int, actor: int, army: Dictionary, direction: Vector2i) -> Dictionary:
    var main := ""
    if army.troops.size() == 1:
        main = army.troops.keys()[0]
    return {"day": day, "faction": actor, "tile": army.tile, "direction": direction,
        "troop": main, "size": "large" if Movement.leadership_used(army.troops) >= CAPACITY else "small"}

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
        if not site.get("approach") is Vector2i or site.approach.length_squared() != 1 \
                or not site.get("length") is int or site.length not in [2, 3] or site.get("variant") not in ["mountain", "island"] \
                or not site.get("garrison") is Dictionary or not site.get("garrison_origins") is Dictionary \
                or not site.get("garrison_fatigue") is Dictionary or site.get("garrison_capacity") != CAPACITY \
                or (site.owner != 0 and site.garrison.is_empty()) or (site.owner and not data.factions.has(site.owner)):
            return false
        for unit: Variant in site.garrison:
            if not unit is String or not Movement.TROOPS.get(unit, {}).has("leadership") \
                    or not site.garrison[unit] is int or site.garrison[unit] <= 0 or site.garrison[unit] > CAPACITY:
                return false
            var origins: Variant = site.garrison_origins.get(unit)
            if not origins is Dictionary:
                return false
            var count := 0
            for source: Variant in origins:
                if source not in Roster.ORIGINS or not origins[source] is int \
                        or origins[source] <= 0 or origins[source] > CAPACITY:
                    return false
                count += origins[source]
            if count != site.garrison[unit]:
                return false
        if space_used(site.garrison) > CAPACITY:
            return false
        for unit: Variant in site.garrison_fatigue:
            if not site.garrison.has(unit) or not site.garrison_fatigue[unit] is Array:
                return false
            var left: int = site.garrison[unit]
            for batch: Variant in site.garrison_fatigue[unit]:
                if not batch is Dictionary or not batch.get("quantity") is int or batch.quantity < 1 or batch.quantity > left \
                        or not batch.get("spent") is Vector2i or batch.spent.x < 0 or batch.spent.y <= 0 or batch.spent.x > batch.spent.y:
                    return false
                left -= batch.quantity
    for viewer: Variant in data.get("sightings", {}):
        if not viewer is int or not data.factions.has(viewer) or not data.sightings[viewer] is Dictionary:
            return false
        for key: Variant in data.sightings[viewer]:
            var row: Variant = data.sightings[viewer][key]
            if not key is Vector2i or not valid_sighting(row, data.day) or row.faction != key.x \
                    or key.x == viewer or not data.factions.has(key.x) or not data.terrain.has(row.tile):
                return false
    return true


static func approaches(towers: Dictionary) -> Dictionary:
    var result := {}
    for tile: Vector2i in towers:
        var site: Dictionary = towers[tile]
        for step in site.length:
            result[tile + site.approach * step] = site.approach.abs()
    return result
