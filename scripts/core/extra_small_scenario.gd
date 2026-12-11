extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Production = preload("res://scripts/core/production.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Terrain = Movement.Terrain

const MAP_SIZE := Vector2i(24, 24)
const STARTING_HERO_CLASS := "Warlord"
const BURIAL_TILE := Vector2i(10, 13)
const BURIED_RELIC := Artifacts.HELM
const GUARDED_RELICS := {Vector2i(8, 10): Artifacts.SWORD, Vector2i(15, 13): Artifacts.RING}
const FRAGMENT_SITES := [Vector2i(10, 5), Vector2i(13, 18), Vector2i(16, 10), Vector2i(7, 13)]
const CHEST_REWARDS := {
    "Small": {"gold": 150, "experience": 100},
    "Medium": {"gold": 250, "experience": 200},
    "Large": {"gold": 350, "experience": 300},
}

static func create_terrain() -> Dictionary:
    var terrain := {}
    # Rotate the northwest half around the center for equal opening terrain.
    for y in range(MAP_SIZE.y / 2):
        for x in range(MAP_SIZE.x):
            var tile := Vector2i(x, y)
            var kind := _north_terrain(tile)
            terrain[tile] = kind
            terrain[MAP_SIZE - Vector2i.ONE - tile] = kind
    return terrain

static func _north_terrain(tile: Vector2i) -> int:
    if tile.y == 11:
        return Terrain.ROAD if tile.x in [6, 17] else Terrain.WATER
    if (tile.y == 4 and tile.x in range(4, 18)) \
            or (tile.x in [6, 17] and tile.y in range(5, 11)):
        return Terrain.ROAD
    if Rect2i(7, 5, 4, 3).has_point(tile) or Rect2i(2, 7, 3, 4).has_point(tile):
        return Terrain.FOREST
    if Rect2i(12, 6, 3, 3).has_point(tile):
        return Terrain.HILLS
    if Rect2i(18, 7, 4, 4).has_point(tile):
        return Terrain.SWAMP
    if Rect2i(14, 0, 7, 3).has_point(tile):
        return Terrain.SNOW
    if Rect2i(15, 5, 2, 5).has_point(tile) or Rect2i(10, 1, 4, 2).has_point(tile):
        return Terrain.MOUNTAINS
    return Terrain.GRASSLAND

static func create_factions() -> Dictionary:
    return {
        1: _create_faction("Human", Vector2i(4, 4), 1),
        2: _create_faction("Orc", Vector2i(19, 19), 2),
    }

static func crown_relics() -> Array:
    var relics := GUARDED_RELICS.values()
    relics.append(BURIED_RELIC)
    return relics

static func create_locations() -> Dictionary:
    var sites := {
        Vector2i(2, 2): _artifact(Artifacts.IRON_HELM),
        Vector2i(21, 21): _artifact("steel_blade"),
        Vector2i(7, 3): _artifact("guard_shield"),
        Vector2i(16, 20): _artifact("marching_boots"),
        Vector2i(5, 7): _artifact("scout_amulet"),
        Vector2i(18, 16): _artifact("merchant_ring"),
        Vector2i(8, 7): _chest("Small"),
        Vector2i(15, 16): _chest("Small"),
        Vector2i(3, 8): _chest("Small"),
        Vector2i(20, 15): _chest("Small"),
        Vector2i(12, 8): _chest("Medium"),
        Vector2i(11, 15): _chest("Medium"),
        Vector2i(18, 10): _chest("Medium"),
        Vector2i(5, 13): _chest("Large"),
        Vector2i(9, 9): _improvement("Warrior's Academy", "leadership", 5, "+5 leadership"),
        Vector2i(14, 14): _improvement("Ranger's Lodge", "scouting", 1, "+1 scouting"),
        Vector2i(10, 3): _improvement("Library", "experience", 200, "+200 XP"),
        Vector2i(13, 20): _improvement("Fountain of Endurance", "hp", 5, "+5 hero HP"),
        Vector2i(17, 6): _neutral_recruitment("Eagle Nest", "giant_eagles", 2, 2, Production.CYCLE_DAYS),
        Vector2i(6, 17): _neutral_recruitment("Dragon Lair", "dragons", 1, 1, Production.DRAGON_CYCLE_DAYS),
    }
    for tile: Vector2i in GUARDED_RELICS:
        sites[tile] = _artifact(GUARDED_RELICS[tile], {"spearmen": 10, "archers": 8})
    for tile: Vector2i in FRAGMENT_SITES:
        sites[tile] = {"name": "Map Fragment Site", "guarded": false, "fragment": true}
    var neutral_forces := {
        Vector2i(11, 3): {"spearmen": 8},
        Vector2i(7, 9): {"spearmen": 6, "archers": 3},
        Vector2i(1, 6): {"archers": 7},
        Vector2i(14, 5): {"spearmen": 6, "cavalry": 2},
        Vector2i(20, 5): {"spearmen": 4, "archers": 5},
    }
    for tile: Vector2i in neutral_forces:
        var mirrored := MAP_SIZE - Vector2i.ONE - tile
        for position: Vector2i in [tile, mirrored]:
            var encounter := {"name": "Neutral Army", "guarded": true, "neutral_encounter": true,
                "guardians": neutral_forces[tile].duplicate()}
            if tile == Vector2i(11, 3):
                encounter.join_offer = "free"
            elif tile == Vector2i(20, 5):
                encounter.join_offer = "paid"
            sites[position] = encounter
    return sites

static func _artifact(artifact_id: String, guards := {}) -> Dictionary:
    return {"name": Artifacts.ITEMS[artifact_id].name, "artifact": artifact_id,
        "guarded": not guards.is_empty(), "guardians": guards}

static func _neutral_recruitment(display_name: String, troop: String, guards: int,
        initial_stock: int, cycle_days: int) -> Dictionary:
    return {"name": display_name, "guarded": true, "guardians": {troop: guards},
        "production": {troop: {"reserve": initial_stock, "days_remaining": cycle_days}},
        "cycle_days": cycle_days}

static func _improvement(display_name: String, attribute: String, bonus: int, description: String) -> Dictionary:
    return {"name": display_name, "guarded": false,
        "improvement": {"attribute": attribute, "bonus": bonus, "description": description}}

static func _chest(quality: String) -> Dictionary:
    return {"name": "%s Treasure Chest" % quality, "guarded": false,
        "chest": CHEST_REWARDS[quality]}

static func create_warlord_army(hero_id: int, tile: Vector2i, troops: Dictionary) -> Dictionary:
    return {
        "tile": tile,
        "troops": troops.duplicate(),
        "heroes": [Heroes.create(hero_id, STARTING_HERO_CLASS, "Warlord %d" % hero_id)],
        "movement_spent": Vector2i(0, 1),
    }

static func _create_faction(civilization: String, capital_tile: Vector2i, hero_id: int) -> Dictionary:
    return {
        "civilization": civilization,
        "gold": 400,
        "armies": {hero_id: create_warlord_army(hero_id, capital_tile, {"spearmen": 8, "archers": 8})},
        "capital": {
            "tile": capital_tile,
            "owner": hero_id,
            "civilization": civilization,
            "occupation_turns": 0,
            "occupied_this_turn": false,
            "buildings": ["Tavern", "Barracks"],
            "garrison": {"spearmen": 10},
            "garrison_capacity": 30,
            "garrison_fatigue": {},
            "production": {"spearmen": {"reserve": 12, "days_remaining": Production.CYCLE_DAYS}},
        },
    }
