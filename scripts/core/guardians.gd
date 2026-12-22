extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Battle = preload("res://scripts/core/battle.gd")

# Stationary groups use their immutable map coordinates as stable IDs.
static func hostile(site: Dictionary) -> bool:
    return not site.get("guardians", {}).is_empty() and not site.has("join_offer")

const RANKS := ["dragons", "heavy_shooters", "giant_eagles", "cavalry", "archers", "spearmen"]

# The highest-ranking troop still standing, which represents the group on the map.
static func leader(site: Dictionary) -> String:
    for troop: String in RANKS:
        if site.get("guardians", {}).get(troop, 0) > 0:
            return troop
    return ""

static func triggers(locations: Dictionary, tile: Vector2i, ground: bool) -> Array[Vector2i]:
    var ids: Array[Vector2i] = []
    for offset: Vector2i in Movement.DIRECTIONS:
        var id := tile + offset
        var site: Dictionary = locations.get(id, {})
        if hostile(site) and (ground or Movement.can_fly(site.guardians)):
            ids.append(id)
    ids.sort()
    return ids

static func locked(locations: Dictionary, site: Dictionary) -> bool:
    if site.get("guarded", false):
        return true
    for id in site.get("protected_by", []):
        if hostile(locations.get(id, {})):
            return true
    return false

static func apply_result(locations: Dictionary, id: Vector2i, result: Dictionary) -> void:
    var site: Dictionary = locations[id]
    result.neutral_name = site.name
    result.guardian_tile = id
    if not result.defender.troops.is_empty():
        site.guardians = result.defender.troops.duplicate()
        site.guardian_origins = result.defender.troop_origins
    elif site.get("neutral_encounter", false):
        locations.erase(id)
    else:
        site.erase("guardians")
        site.erase("guardian_origins")
        site.guarded = false

# Fresh maps must reference real hostile groups. Missing IDs on resume represent
# defeated standalone bands and must never respawn from the scenario template.
static func valid(layout: Dictionary, cells: Dictionary, opening: bool) -> bool:
    for tile in layout.locations:
        var site: Variant = layout.locations[tile]
        if not site is Dictionary or not tile is Vector2i or not site.get("protected_by", []) is Array:
            return false
        for id in site.get("protected_by", []):
            if not id is Vector2i or not layout.terrain.has(id) or cells.has(id):
                return false
            if opening and not hostile(layout.locations.get(id, {})):
                return false
        if not site.get("guardians", {}) is Dictionary:
            return false
        if hostile(site):
            if not site.get("guarded", false) or cells.has(tile) or not layout.terrain.has(tile):
                return false
            for troop in site.guardians:
                if not Battle.TROOPS.has(troop) or not site.guardians[troop] is int or site.guardians[troop] <= 0:
                    return false
    if opening:
        for faction in layout.factions.values():
            if not triggers(layout.locations, faction.capital.tile, true).is_empty():
                return false
    return true
