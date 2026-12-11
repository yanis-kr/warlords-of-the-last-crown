extends RefCounted

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Small = preload("res://scripts/core/small_scenario.gd")
const Settlement = Opening.Settlement
const Artifacts = Opening.Artifacts
const Terrain = Opening.Terrain

const MAP_SIZE := Vector2i(64, 64)
const FACTION_COUNT := 4
const FACTION_HERO_LIMIT := 6
const STARTING_HERO_CLASS := Opening.STARTING_HERO_CLASS
const FRAGMENT_COUNT := 4
const BURIED_RELIC := Artifacts.HELM
const SURFACE_RELICS := [Artifacts.SWORD, Artifacts.RING, Artifacts.SHIELD, Artifacts.BOOTS]

const REGION_SPAN := 32
const REGIONS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
const REGION_NAMES := ["Northwest", "Northeast", "Southeast", "Southwest"]
const HOME := Vector2i(8, 8)
const EARLY_HAMLET := Vector2i(12, 8)
const HAMLETS := [EARLY_HAMLET, Vector2i(8, 17), Vector2i(20, 12)]
const LESSER_SITES := [Vector2i(5, 8), Vector2i(12, 14), Vector2i(18, 5), Vector2i(21, 19), Vector2i(26, 15)]
const LESSER_ARTIFACTS := [Artifacts.IRON_HELM, "steel_blade", "guard_shield", "marching_boots",
    "scout_amulet", "merchant_ring"]
const RELIC_SITE := Vector2i(27, 24)
const FRAGMENT_SITE := Vector2i(20, 21)
const RECRUITMENT_SITE := Vector2i(14, 22)
const CHESTS := [Vector2i(4, 12), Vector2i(18, 16)]
const IMPROVEMENT := Vector2i(23, 10)
const NEUTRAL_ARMY := Vector2i(11, 21)
const DRAGON_LAIR := Vector2i(31, 25)
const BURIAL_CANDIDATE := Vector2i(28, 29)

static func crown_relics() -> Array:
    return SURFACE_RELICS + [BURIED_RELIC]

static func create_map(seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("standard-terrain:%d" % seed)
    var terrain := {}
    var factions := {}
    var hamlets := {}
    var locations := {}
    var camps := Small.recruitment_site_types()
    var region_terrain := _region_terrain(rng)
    for index in range(FACTION_COUNT):
        var region: Vector2i = REGIONS[index]
        for tile: Vector2i in region_terrain:
            terrain[_region_tile(tile, region)] = region_terrain[tile]
        var home := _region_tile(HOME, region)
        var civilization := "Human" if index % 2 == 0 else "Orc"
        factions[index + 1] = Opening.create_faction(civilization, home, index + 1)
        _place_hamlets(hamlets, region, index)
        _place_locations(locations, region, index)
        locations[_region_tile(RECRUITMENT_SITE, region)] = camps[index]
    locations[DRAGON_LAIR] = camps.back()
    var burial := _region_tile(BURIAL_CANDIDATE, REGIONS[rng.randi_range(0, FACTION_COUNT - 1)])
    return {"terrain": terrain, "factions": factions, "hamlets": hamlets, "locations": locations, "burial_tile": burial}

static func _region_tile(tile: Vector2i, region: Vector2i) -> Vector2i:
    return Vector2i(tile.x if region.x == 0 else MAP_SIZE.x - 1 - tile.x,
        tile.y if region.y == 0 else MAP_SIZE.y - 1 - tile.y)

static func _region_terrain(rng: RandomNumberGenerator) -> Dictionary:
    var terrain := {}
    for y in range(REGION_SPAN):
        for x in range(REGION_SPAN):
            terrain[Vector2i(x, y)] = Terrain.GRASSLAND
    var biome_types := [Terrain.FOREST, Terrain.HILLS, Terrain.SWAMP, Terrain.WATER, Terrain.MOUNTAINS, Terrain.SNOW]
    for biome in biome_types:
        for _patch in range(3):
            var center := Vector2i(rng.randi_range(2, REGION_SPAN - 3), rng.randi_range(2, REGION_SPAN - 3))
            var radius := rng.randi_range(2, 4)
            for y in range(maxi(0, center.y - radius), mini(REGION_SPAN, center.y + radius + 1)):
                for x in range(maxi(0, center.x - radius), mini(REGION_SPAN, center.x + radius + 1)):
                    var tile := Vector2i(x, y)
                    if center.distance_squared_to(tile) <= radius * radius:
                        terrain[tile] = biome
    for site: Vector2i in HAMLETS + LESSER_SITES + CHESTS + [
        Vector2i(REGION_SPAN - 1, HOME.y), Vector2i(HOME.x, REGION_SPAN - 1),
        RELIC_SITE, FRAGMENT_SITE, RECRUITMENT_SITE, IMPROVEMENT, NEUTRAL_ARMY, DRAGON_LAIR, BURIAL_CANDIDATE,
    ]:
        _connect(terrain, site)
    return terrain

static func _connect(terrain: Dictionary, site: Vector2i) -> void:
    for x in range(mini(HOME.x, site.x), maxi(HOME.x, site.x) + 1):
        terrain[Vector2i(x, HOME.y)] = Terrain.ROAD
    for y in range(mini(HOME.y, site.y), maxi(HOME.y, site.y) + 1):
        terrain[Vector2i(site.x, y)] = Terrain.ROAD

static func _place_hamlets(hamlets: Dictionary, region: Vector2i, region_index: int) -> void:
    var names := ["Ford", "Market", "Watch"]
    var defenders := Small.EARLY_HAMLET_GARRISONS
    for index in HAMLETS.size():
        var tile := _region_tile(HAMLETS[index], region)
        var civilization := "Human" if (region_index + index) % 2 == 0 else "Orc"
        var hamlet := Settlement.create(tile, civilization, 0, defenders[(region_index + index) % defenders.size()])
        hamlet.name = "%s %s" % [REGION_NAMES[region_index], names[index]]
        hamlets[tile] = hamlet

static func _place_locations(locations: Dictionary, region: Vector2i, region_index: int) -> void:
    for index in LESSER_SITES.size():
        var relic: String = LESSER_ARTIFACTS[(region_index + index) % LESSER_ARTIFACTS.size()]
        locations[_region_tile(LESSER_SITES[index], region)] = Opening.artifact_site(relic)
    locations[_region_tile(RELIC_SITE, region)] = Opening.artifact_site(
        SURFACE_RELICS[region_index], {"spearmen": 10, "archers": 8})
    locations[_region_tile(FRAGMENT_SITE, region)] = {"name": "Obelisk", "guarded": false, "fragment": true}
    for tile: Vector2i in CHESTS:
        locations[_region_tile(tile, region)] = Opening.chest_site("Medium")
    locations[_region_tile(IMPROVEMENT, region)] = {
        "name": "Library", "guarded": false,
        "improvement": {"attribute": "experience", "bonus": 200, "description": "+200 XP"},
    }
    locations[_region_tile(NEUTRAL_ARMY, region)] = {
        "name": "Neutral Army", "guarded": true, "neutral_encounter": true, "join_offer": "paid",
        "civilization": "Human" if region_index % 2 == 0 else "Orc",
        "guardians": {"spearmen": 5, "archers": 2},
    }
