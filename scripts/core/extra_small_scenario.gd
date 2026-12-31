extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Production = preload("res://scripts/core/production.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Terrain = Movement.Terrain

const MAP_SIZE := Vector2i(24, 24)
const FACTION_COUNT := 2
const NEUTRAL_CITIES := 0
const STARTING_HERO_CLASS := "Warlord"
const FACTION_HERO_LIMIT := 3
## Added to the room its buildings give, so that the whole starting army fits in the starting capital (#918).
const CAPITAL_ROOM_BONUS := 10
const BURIAL_TILE := Vector2i(10, 13)
const BURIED_RELIC := Artifacts.HELM
const FRAGMENT_COUNT := 4
const GUARDED_RELICS := {Vector2i(8, 10): Artifacts.SWORD, Vector2i(15, 13): Artifacts.RING}
const FRAGMENT_SITES := [Vector2i(10, 5), Vector2i(13, 18), Vector2i(16, 10), Vector2i(7, 13)]
## More chests and Ancient Tomes for each kingdom, placed in one half or region and mirrored (#892).
const TREASURES := {"chests": 1, "tomes": 3}
const GOLD_REGION := Vector2i(24, 11)
const CHEST_REWARDS := {
    "Small": {"gold": 150, "experience": 100},
    "Medium": {"gold": 250, "experience": 200},
    "Large": {"gold": 350, "experience": 300},
}

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    return [tile, MAP_SIZE - Vector2i.ONE - tile]

static func create_map(_seed: int) -> Dictionary:
    return {"terrain": create_terrain(), "locations": create_locations(), "factions": create_factions(),
        "hamlets": create_hamlets(), "burial_tile": BURIAL_TILE}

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
        1: create_faction("Human", Vector2i(4, 4), 1),
        2: create_faction("Human", Vector2i(19, 19), 2),
    }

static func create_hamlets() -> Dictionary:
    return {}

static func crown_relics() -> Array:
    var relics := GUARDED_RELICS.values()
    relics.append(BURIED_RELIC)
    return relics

const FOUNTAIN := Vector2i(13, 20)
## The chests next to the two capitals: open to whoever gets there first (TAD 24.1).
const CAPITAL_CHESTS := [Vector2i(3, 8), Vector2i(20, 15)]

static func create_locations() -> Dictionary:
    var sites := {
        Vector2i(2, 2): artifact_site(Artifacts.IRON_HELM),
        Vector2i(21, 21): artifact_site("steel_blade"),
        Vector2i(7, 3): artifact_site("guard_shield"),
        Vector2i(16, 20): artifact_site("marching_boots"),
        Vector2i(5, 7): artifact_site("scout_amulet"),
        Vector2i(18, 16): artifact_site("merchant_ring"),
        Vector2i(8, 7): chest_site("Small"),
        Vector2i(15, 16): chest_site("Small"),
        CAPITAL_CHESTS[0]: chest_site("Small"),
        CAPITAL_CHESTS[1]: chest_site("Small"),
        Vector2i(12, 8): chest_site("Medium"),
        Vector2i(11, 15): chest_site("Medium"),
        Vector2i(18, 10): chest_site("Medium"),
        Vector2i(5, 13): chest_site("Large"),
        Vector2i(9, 9): improvement_site("Warrior's Academy"),
        Vector2i(14, 14): improvement_site("Ranger's Lodge"),
        Vector2i(10, 3): improvement_site("Library"),
        FOUNTAIN: improvement_site("Fountain of Endurance"),
        Vector2i(14, 8): neutral_recruitment_site("Eagle Nest", {"giant_eagles": 16}, {"giant_eagles": 2}),
        Vector2i(9, 15): neutral_recruitment_site("Dragon Lair", {"dragons": 3}, {"dragons": 1},
            Production.DRAGON_CYCLE_DAYS),
    }
    for tile: Vector2i in GUARDED_RELICS:
        sites[tile] = artifact_site(GUARDED_RELICS[tile], {"spearmen": 10, "archers": 8})
    for tile: Vector2i in FRAGMENT_SITES:
        sites[tile] = {"name": "Obelisk", "guarded": false, "fragment": true}
    var neutral_forces := {
        Vector2i(11, 3): {"spearmen": 8},
        Vector2i(11, 10): {"spearmen": 6, "archers": 3},
        Vector2i(1, 6): {"archers": 7},
        Vector2i(14, 6): {"spearmen": 6, "cavalry": 2},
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

## Brings the sites of a game saved under older rules up to date: the Fountain gave its bonus to the hero alone, and
## the chest next to each capital stayed locked until a distant band was defeated. What each faction remembers follows.
static func update_saved_locations(locations: Dictionary, factions: Dictionary, is_extra_small: bool) -> void:
    for site: Variant in locations.values():
        if site is Dictionary and site.get("improvement") is Dictionary and site.improvement.get("attribute") == "hp":
            site.improvement = create_locations()[FOUNTAIN].improvement
        if site is Dictionary and site.get("fragment", false) and site.get("name") == "Map Fragment Site":
            site.name = "Obelisk"  # the name before 1.0.0 (#929)
    if is_extra_small:
        for tile: Vector2i in CAPITAL_CHESTS:
            if locations.get(tile) is Dictionary:
                locations[tile].erase("protected_by")
    for faction: Variant in factions.values():
        var memory: Variant = faction.get("scouted_landmarks") if faction is Dictionary else null
        if not memory is Dictionary:
            continue
        for marker: Variant in memory.values():
            if marker is Dictionary and marker.get("improves") == "hp":
                marker.improves = "defense_bonus"
        if is_extra_small:
            for tile: Vector2i in CAPITAL_CHESTS:
                if memory.get(tile) is Dictionary:
                    memory[tile].erase("known_guardians")
                    memory[tile].erase("reward_kind")

static func artifact_site(artifact_id: String, guards := {}) -> Dictionary:
    return {"name": Artifacts.ITEMS[artifact_id].name, "artifact": artifact_id,
        "guarded": not guards.is_empty(), "guardians": guards}

static func neutral_recruitment_site(display_name: String, guards: Dictionary, reserves: Dictionary,
        cycle_days := Production.CYCLE_DAYS, civilization := "") -> Dictionary:
    var stocks := {}
    for troop: String in reserves:
        stocks[troop] = {"reserve": reserves[troop], "days_remaining": cycle_days}
    var site := {"name": display_name, "guarded": true, "guardians": guards, "production": stocks,
        "cycle_days": cycle_days}
    if not civilization.is_empty():
        site.civilization = civilization
    return site

## The places that improve a hero, once each; every map size has the first four (#720), and all but Extra Small the
## Raven Shrine near home (#729). "picture" names the site to draw where the attribute alone does not.
const IMPROVEMENT_SITES := {
    "Library": {"attribute": "experience", "bonus": 200, "description": "+200 XP"},
    "Warrior's Academy": {"attribute": "leadership", "bonus": 10, "description": "+10 leadership"},
    "Ranger's Lodge": {"attribute": "scouting", "bonus": 1, "description": "+1 scouting"},
    "Fountain of Endurance": {"attribute": "defense_bonus", "bonus": 0.05, "description": "+5% troop defense"},
    "Raven Shrine": {"attribute": "experience", "bonus": 100, "description": "+100 XP", "picture": "shrine"},
}

static func improvement_site(display_name: String) -> Dictionary:
    return {"name": display_name, "guarded": false, "improvement": IMPROVEMENT_SITES[display_name].duplicate()}

static func chest_site(quality: String) -> Dictionary:
    return {"name": "%s Treasure Chest" % quality, "guarded": false,
        "chest": CHEST_REWARDS[quality]}

static func create_warlord_army(hero_id: int, tile: Vector2i, troops: Dictionary) -> Dictionary:
    return {
        "tile": tile,
        "troops": troops.duplicate(),
        "heroes": [Heroes.create(hero_id, STARTING_HERO_CLASS, "Warlord %d" % hero_id)],
        "movement_spent": Vector2i(0, 1),
    }

static func create_faction(civilization: String, capital_tile: Vector2i, hero_id: int) -> Dictionary:
    var capital := Settlement.create(capital_tile, civilization, hero_id, {"spearmen": 10})
    capital.buildings = ["Tavern", "Barracks"]
    # Kept apart from the buildings, so that finishing one does not take it away.
    capital.capacity_bonus = CAPITAL_ROOM_BONUS
    capital.garrison_capacity = 30 + CAPITAL_ROOM_BONUS
    capital.production = {"spearmen": {"reserve": 12, "days_remaining": Production.CYCLE_DAYS}}
    capital.military_completion_days = {"Barracks": 1}
    var army := create_warlord_army(hero_id, capital_tile, {"spearmen": 8, "archers": 8})
    army.troop_origins = TroopRoster.from_counts(army.troops, civilization)
    return {
        "civilization": civilization,
        "gold": 400,
        "armies": {hero_id: army},
        "capital": capital,
    }
