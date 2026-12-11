extends RefCounted

const Scenario = preload("res://scripts/core/extra_small_scenario.gd")
const Terrain = Scenario.Terrain
const CAPITAL := Vector2i(8, 13)
const SCOUT := Vector2i(9, 12)
const SCOUT_ID := 3
const FRAGMENTS := [Vector2i(10, 12), Vector2i(11, 12), Vector2i(12, 12), Vector2i(13, 12)]
const GUARDS := Vector2i(13, 13)
const EXPERIENCE := Vector2i(12, 13)
const GOLD := Vector2i(11, 13)

static func create_terrain() -> Dictionary:
    var terrain := {}
    for y in Scenario.MAP_SIZE.y:
        for x in Scenario.MAP_SIZE.x:
            var tile := Vector2i(x, y)
            var kind := Terrain.GRASSLAND
            if Rect2i(7, 12, 7, 2).has_point(tile):
                kind = Terrain.ROAD
            elif Rect2i(6, 8, 9, 3).has_point(tile):
                kind = Terrain.FOREST
            elif Rect2i(15, 11, 9, 3).has_point(tile):
                kind = Terrain.WATER
            terrain[tile] = kind
    return terrain

static func create_factions() -> Dictionary:
    var factions := Scenario.create_factions()
    var human: Dictionary = factions[1]
    human.gold = 50
    human.capital.tile = CAPITAL
    human.armies[1].tile = CAPITAL
    human.armies[SCOUT_ID] = Scenario.create_warlord_army(
        SCOUT_ID, SCOUT, {"cavalry": 8})
    return factions

static func create_locations() -> Dictionary:
    var sites := {
        GUARDS: {"name": "Neutral Guards", "guarded": true, "neutral_encounter": true,
            "guardians": {"spearmen": 2}},
        EXPERIENCE: {"name": "Small Treasure Chest", "guarded": false,
            "chest": Scenario.CHEST_REWARDS.Small},
        GOLD: {"name": "Medium Treasure Chest", "guarded": false,
            "chest": Scenario.CHEST_REWARDS.Medium},
    }
    for tile: Vector2i in FRAGMENTS:
        sites[tile] = {"name": "Map Fragment Site", "guarded": false, "fragment": true}
    return sites
