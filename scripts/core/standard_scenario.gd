extends RefCounted

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Small = preload("res://scripts/core/small_scenario.gd")
const RegionalTerrain = preload("res://scripts/core/regional_terrain.gd")
const Settlement = Opening.Settlement
const Artifacts = Opening.Artifacts
const Terrain = Opening.Terrain

const MAP_SIZE := Vector2i(64, 64)
const FACTION_COUNT := 4
const NEUTRAL_CITIES := 12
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
const LESSER_SITES := [Vector2i(9, 11), Vector2i(12, 14), Vector2i(18, 5), Vector2i(21, 19), Vector2i(26, 15)]
const LESSER_ARTIFACTS := [Artifacts.IRON_HELM, "steel_blade", "guard_shield", "marching_boots",
    "scout_amulet", "merchant_ring"]
const RELIC_SITE := Vector2i(27, 24)
const FRAGMENT_SITE := Vector2i(20, 21)
const RECRUITMENT_SITE := Vector2i(14, 22)
const CHESTS := [Vector2i(4, 12), Vector2i(18, 16)]
## Where a hero improves: three near home, two farther out (#720, #729).
const IMPROVEMENTS := {
    "Library": Vector2i(14, 4), "Ranger's Lodge": Vector2i(4, 16),
    "Warrior's Academy": Vector2i(23, 10), "Fountain of Endurance": Vector2i(17, 27),
    "Raven Shrine": Vector2i(10, 2),
}
const NEUTRAL_ARMY := Vector2i(11, 21)
const DRAGON_LAIR := Vector2i(31, 25)
const BURIAL_CANDIDATE := Vector2i(28, 29)
## Gold piles for each kingdom (#745).
const GOLD_PILES := {"open": 12, "guarded": 6}
const GOLD_REGION := Vector2i(REGION_SPAN, REGION_SPAN)
## More chests and Ancient Tomes for each kingdom, placed in one half or region and mirrored (#892).
const TREASURES := {"chests": 3, "tomes": 3}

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
        var civilization := "Human"
        factions[index + 1] = Opening.create_faction(civilization, home, index + 1)
        _place_hamlets(hamlets, region, index)
        _place_locations(locations, region, index)
        locations[_region_tile(RECRUITMENT_SITE, region)] = camps[index]
    locations[DRAGON_LAIR] = camps.back()
    var burial := _region_tile(BURIAL_CANDIDATE, REGIONS[rng.randi_range(0, FACTION_COUNT - 1)])
    return {"terrain": terrain, "factions": factions, "hamlets": hamlets, "locations": locations, "burial_tile": burial}

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    var copies: Array[Vector2i] = []
    for region: Vector2i in REGIONS:
        copies.append(_region_tile(tile, region))
    return copies

static func _region_tile(tile: Vector2i, region: Vector2i) -> Vector2i:
    return Vector2i(tile.x if region.x == 0 else MAP_SIZE.x - 1 - tile.x,
        tile.y if region.y == 0 else MAP_SIZE.y - 1 - tile.y)

static func _region_terrain(rng: RandomNumberGenerator) -> Dictionary:
    var sites := HAMLETS + LESSER_SITES + CHESTS + IMPROVEMENTS.values() + [
        Vector2i(REGION_SPAN - 1, HOME.y), Vector2i(HOME.x, REGION_SPAN - 1),
        RELIC_SITE, FRAGMENT_SITE, RECRUITMENT_SITE, NEUTRAL_ARMY, DRAGON_LAIR, BURIAL_CANDIDATE,
    ]
    return RegionalTerrain.create(Vector2i(REGION_SPAN, REGION_SPAN), rng, HOME, sites, HAMLETS,
        [RELIC_SITE, RECRUITMENT_SITE, DRAGON_LAIR])

static func _place_hamlets(hamlets: Dictionary, region: Vector2i, region_index: int) -> void:
    var names := ["Ford", "Market", "Watch"]
    var defenders := Small.EARLY_HAMLET_GARRISONS
    for index in HAMLETS.size():
        var tile := _region_tile(HAMLETS[index], region)
        var civilization := "Human"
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
    for place: String in IMPROVEMENTS:
        locations[_region_tile(IMPROVEMENTS[place], region)] = Opening.improvement_site(place)
    locations[_region_tile(NEUTRAL_ARMY, region)] = {
        "name": "Neutral Army", "guarded": true, "neutral_encounter": true, "join_offer": "paid",
        "civilization": "Human",
        "guardians": {"spearmen": 5, "archers": 2},
    }
