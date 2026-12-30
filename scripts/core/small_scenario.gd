extends RefCounted

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Production = preload("res://scripts/core/production.gd")
const Terrain = Movement.Terrain

const MAP_SIZE := Vector2i(40, 40)
const FACTION_COUNT := 2
const NEUTRAL_CITIES := 4
const STARTING_HERO_CLASS := Opening.STARTING_HERO_CLASS
const FACTION_HERO_LIMIT := 4
const BURIAL_TILE := Vector2i(19, 14)
const BURIED_RELIC := Artifacts.HELM
const FRAGMENT_SITES := [Vector2i(14, 8), Vector2i(29, 15), Vector2i(25, 31), Vector2i(10, 24)]
const FRAGMENT_COUNT := 4
const IMPROVEMENTS := {
    "Library": Vector2i(14, 3), "Warrior's Academy": Vector2i(9, 10),
    "Fountain of Endurance": Vector2i(22, 15), "Ranger's Lodge": Vector2i(30, 7),
    "Raven Shrine": Vector2i(12, 13),
}
## More chests and Ancient Tomes for each kingdom, placed in one half or region and mirrored (#892).
const TREASURES := {"chests": 4, "tomes": 4}
const GOLD_REGION := Vector2i(40, 19)
const GUARDED_RELICS := {Vector2i(10, 17): Artifacts.SWORD, Vector2i(29, 22): Artifacts.RING}
const EARLY_HAMLET_GARRISONS := [
    {"spearmen": 20}, {"spearmen": 18, "archers": 1},
    {"spearmen": 16, "archers": 2}, {"spearmen": 12, "archers": 4},
]

static func create_map(_seed: int) -> Dictionary:
    return {"terrain": create_terrain(), "locations": create_locations(), "factions": create_factions(),
        "hamlets": create_hamlets(), "burial_tile": BURIAL_TILE}

static func create_terrain() -> Dictionary:
    var terrain := {}
    for y in range(20):
        for x in range(MAP_SIZE.x):
            var tile := Vector2i(x, y)
            var kind := _north_terrain(tile)
            terrain[tile] = kind
            terrain[_opposite(tile)] = kind
    return terrain

static func _north_terrain(tile: Vector2i) -> int:
    if tile.y == 19:
        return Terrain.ROAD if tile.x in [10, 29] else Terrain.WATER
    if (tile.y == 5 and tile.x in range(5, 25)) \
            or (tile.x == 6 and tile.y in range(5, 17)) \
            or (tile.y == 16 and tile.x in range(6, 30)) \
            or (tile.x in [10, 29] and tile.y in range(16, 19)):
        return Terrain.ROAD
    if Rect2i(10, 6, 6, 4).has_point(tile) or Rect2i(2, 8, 4, 6).has_point(tile):
        return Terrain.FOREST
    if Rect2i(17, 6, 6, 4).has_point(tile) or Rect2i(28, 11, 6, 5).has_point(tile):
        return Terrain.HILLS
    if Rect2i(23, 8, 3, 6).has_point(tile) or Rect2i(28, 3, 6, 3).has_point(tile):
        return Terrain.MOUNTAINS
    if Rect2i(34, 12, 4, 6).has_point(tile):
        return Terrain.SWAMP
    if Rect2i(32, 0, 7, 3).has_point(tile):
        return Terrain.SNOW
    return Terrain.GRASSLAND

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    return [tile, _opposite(tile)]

static func _opposite(tile: Vector2i) -> Vector2i:
    return MAP_SIZE - Vector2i.ONE - tile

static func create_factions() -> Dictionary:
    var human_start := Vector2i(5, 5)
    return {
        1: Opening.create_faction("Human", human_start, 1),
        2: Opening.create_faction("Human", _opposite(human_start), 2),
    }

static func create_hamlets() -> Dictionary:
    return create_hamlets_at(Vector2i(9, 5), Vector2i(6, 13))

static func create_hamlets_at(near: Vector2i, second: Vector2i) -> Dictionary:
    var hamlets := {}
    for spec: Array in [
        [near, "Human", "Eastford", EARLY_HAMLET_GARRISONS[0]],
        [_opposite(near), "Human", "Westford", EARLY_HAMLET_GARRISONS[1]],
        [second, "Human", "Northbank", EARLY_HAMLET_GARRISONS[2]],
        [_opposite(second), "Human", "Southbank", EARLY_HAMLET_GARRISONS[3]],
    ]:
        var hamlet := Settlement.create(spec[0], spec[1], 0, spec[3])
        hamlet.name = spec[2]
        hamlets[hamlet.tile] = hamlet
    return hamlets

static func crown_relics() -> Array:
    var relics := GUARDED_RELICS.values()
    relics.append(BURIED_RELIC)
    return relics

static func create_locations() -> Dictionary:
    var sites := {}
    var lesser := {
        Vector2i(3, 3): Artifacts.IRON_HELM,
        Vector2i(11, 3): "steel_blade",
        Vector2i(13, 7): "guard_shield",
        Vector2i(3, 12): "marching_boots",
        Vector2i(20, 11): "scout_amulet",
        Vector2i(27, 7): "merchant_ring",
    }
    for tile: Vector2i in lesser:
        sites[tile] = Opening.artifact_site(lesser[tile])
        sites[_opposite(tile)] = Opening.artifact_site(lesser[tile])
    for tile: Vector2i in GUARDED_RELICS:
        sites[tile] = Opening.artifact_site(GUARDED_RELICS[tile], {"spearmen": 10, "archers": 8})
    for tile: Vector2i in FRAGMENT_SITES:
        sites[tile] = {"name": "Map Fragment Site", "guarded": false, "fragment": true}
    for tile: Vector2i in [Vector2i(3, 7), Vector2i(11, 8), Vector2i(17, 12), Vector2i(26, 17)]:
        sites[tile] = Opening.chest_site("Medium")
        sites[_opposite(tile)] = Opening.chest_site("Medium")
    for place: String in IMPROVEMENTS:
        sites[IMPROVEMENTS[place]] = Opening.improvement_site(place)
        sites[_opposite(IMPROVEMENTS[place])] = Opening.improvement_site(place)
    sites.merge(recruitment_sites(Vector2i(8, 14), Vector2i(27, 13), Vector2i(19, 24)))
    return sites

static func recruitment_sites(mercenaries: Vector2i, eagles: Vector2i, dragons: Vector2i) -> Dictionary:
    var sites := {}
    var tiles := [mercenaries, _opposite(mercenaries), eagles, _opposite(eagles), dragons]
    var designs := recruitment_site_types()
    for index in tiles.size():
        sites[tiles[index]] = designs[index]
    return sites

static func recruitment_site_types() -> Array[Dictionary]:
    var reserves := {"spearmen": 16, "archers": 8, "cavalry": 4}
    var guards := {"spearmen": 36, "archers": 18, "cavalry": 9}
    return [
        Opening.neutral_recruitment_site("Mercenary Camp", guards, reserves,
            Production.CYCLE_DAYS, "Human"),
        Opening.neutral_recruitment_site("Forest Encampment", guards.duplicate(),
            reserves, Production.CYCLE_DAYS, "Human"),
        Opening.neutral_recruitment_site("Eagle Nest", {"giant_eagles": 16}, {"giant_eagles": 2}),
        Opening.neutral_recruitment_site("Eagle Roost", {"giant_eagles": 16},
            {"giant_eagles": 2}, Production.CYCLE_DAYS, "Human"),
        Opening.neutral_recruitment_site("Dragon Lair", {"dragons": 3}, {"dragons": 1},
            Production.DRAGON_CYCLE_DAYS),
    ]
