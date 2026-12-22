extends RefCounted

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Terrain = Opening.Terrain
const MAP_SIZE := Opening.MAP_SIZE
const FACTION_COUNT := Opening.FACTION_COUNT
const STARTING_HERO_CLASS := Opening.STARTING_HERO_CLASS
const FACTION_HERO_LIMIT := Opening.FACTION_HERO_LIMIT
const CAPITAL := Vector2i(7, 12)
const RIVAL := Vector2i(17, 12)
const MONSTERS := Vector2i(9, 12)
const RIDERS := Vector2i(10, 12)
const INFANTRY := Vector2i(11, 12)
const HAMLET := Vector2i(12, 12)
const EXPERIENCE := Vector2i(7, 10)
const GOLD := Vector2i(8, 9)
const LODGE := Vector2i(9, 8)
const BURIAL_TILE := Vector2i(14, 8)
const BURIED_RELIC := Artifacts.HELM
const FRAGMENT_SITES := [Vector2i(10, 8), Vector2i(11, 7), Vector2i(13, 7), Vector2i(14, 9)]
const FRAGMENT_COUNT := 4
const SWORD_SITE := Vector2i(13, 14)
const RING_SITE := Vector2i(15, 14)

static func crown_relics() -> Array:
    return [Artifacts.SWORD, Artifacts.RING, BURIED_RELIC]

static func create_map(_seed: int) -> Dictionary:
    var terrain := {}
    for y in MAP_SIZE.y:
        for x in MAP_SIZE.x:
            var kind := Terrain.GRASSLAND
            if x in range(6, 19) and y in [8, 12, 14]:
                kind = Terrain.ROAD
            elif x == 13 and y in [9, 10, 11]:
                kind = Terrain.WATER
            elif Rect2i(5, 5, 10, 2).has_point(Vector2i(x, y)):
                kind = Terrain.FOREST
            terrain[Vector2i(x, y)] = kind

    # Keep the Steel route within the reinforced army allowance around Roadwatch.
    for x in range(11, 15):
        terrain[Vector2i(x, 13)] = Terrain.ROAD

    var human := Opening.create_faction("Human", CAPITAL, 1)
    human.gold = 650
    var home: Dictionary = human.capital
    home.buildings = Construction.BUILDINGS.keys()
    home.garrison = {"dragons": 2}
    home.garrison_origins = TroopRoster.from_counts(home.garrison, TroopRoster.NEUTRAL)
    home.garrison_capacity = 100
    for troop: String in Opening.Production.LINES:
        var line: Dictionary = Opening.Production.LINES[troop]
        home.production[troop] = {"reserve": line.batch, "days_remaining": Opening.Production.CYCLE_DAYS}
        home.military_completion_days[line.building] = 1
    var warlord: Dictionary = human.armies[1]
    warlord.troops = {"cavalry": 18}
    warlord.troop_origins = TroopRoster.from_counts(warlord.troops, "Human")
    var hero: Dictionary = warlord.heroes[0]
    hero.level = 10
    hero.experience = Opening.Heroes.experience_for_level(10)
    hero.leadership += 40

    var rival := Opening.create_faction("Human", RIVAL, 2)
    rival.capital = Settlement.create(RIVAL, "Human", 2,
        {"spearmen": 11, "archers": 6, "cavalry": 3, "heavy_shooters": 1})
    rival.capital.buildings = ["City Walls", "Barracks"]
    rival.capital.garrison_capacity = 90

    var city := Settlement.create(HAMLET, "Human", 0,
        {"spearmen": 14, "archers": 6, "cavalry": 3, "heavy_shooters": 1})
    city.name = "Roadwatch"

    var sites := {
        MONSTERS: _encounter("Monster Band", {"spearmen": 4}),
        RIDERS: _encounter("Free Riders", {"cavalry": 3}, true),
        INFANTRY: _encounter("Free Warband", {"spearmen": 3, "archers": 2}, true),
        EXPERIENCE: Opening.chest_site("Small"),
        GOLD: Opening.chest_site("Medium"),
        LODGE: {"name": "Ranger's Lodge", "guarded": false,
            "improvement": {"attribute": "scouting", "bonus": 1, "description": "+1 scouting"}},
        SWORD_SITE: Opening.artifact_site(Artifacts.SWORD, {"spearmen": 5, "archers": 2}),
        RING_SITE: Opening.artifact_site(Artifacts.RING, {"cavalry": 3}),
    }
    for tile: Vector2i in FRAGMENT_SITES:
        sites[tile] = {"name": "Obelisk", "guarded": false, "fragment": true}
    return {"terrain": terrain, "locations": sites, "factions": {1: human, 2: rival},
        "hamlets": {HAMLET: city}, "burial_tile": BURIAL_TILE}

static func _encounter(display_name: String, guards: Dictionary, joins := false) -> Dictionary:
    var site := {"name": display_name, "guarded": true, "neutral_encounter": true, "guardians": guards}
    if joins:
        site.civilization = "Human"
        site.join_offer = "free"
    return site
