extends RefCounted

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Small = preload("res://scripts/core/small_scenario.gd")
const RegionalTerrain = preload("res://scripts/core/regional_terrain.gd")
const Settlement = Opening.Settlement
const Artifacts = Opening.Artifacts

const MAP_SIZE := Vector2i(96, 96)
const FACTION_COUNT := 6
const NEUTRAL_CITIES := 24
const FACTION_HERO_LIMIT := 8
const STARTING_HERO_CLASS := Opening.STARTING_HERO_CLASS
const FRAGMENT_COUNT := 4
const BURIED_RELIC := Artifacts.HELM
const SURFACE_RELICS := [Artifacts.SWORD, Artifacts.RING, Artifacts.SHIELD,
    Artifacts.BOOTS, Artifacts.ARMOR, Artifacts.AMULET]

const REGION_SIZE := Vector2i(32, 48)
const REGIONS := [
    Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
    Vector2i(2, 1), Vector2i(1, 1), Vector2i(0, 1),
]
const REGION_NAMES := ["Northwest", "North", "Northeast", "Southeast", "South", "Southwest"]
const HOME := Vector2i(11, 11)
const EARLY_HAMLET := Vector2i(15, 11)
const HAMLETS := [EARLY_HAMLET, Vector2i(11, 21), Vector2i(21, 24), Vector2i(11, 35)]
const LESSER_SITES := [Vector2i(7, 11), Vector2i(16, 18), Vector2i(20, 8), Vector2i(24, 30)]
const LESSER_ARTIFACTS := [Artifacts.IRON_HELM, "steel_blade", "guard_shield", "marching_boots",
    "scout_amulet", "merchant_ring"]
const SHARED_ARTIFACT := Vector2i(16, 39)
const RELIC_SITE := Vector2i(27, 37)
const FRAGMENT_SITE := Vector2i(24, 32)
const RECRUITMENT_SITE := Vector2i(20, 27)
const CAMP_TYPES := [0, 2, 1, 0, 3, 1]
const CHESTS := [Vector2i(5, 16), Vector2i(18, 31)]
## Where a hero improves: three near home, two farther out (#720, #729).
const IMPROVEMENTS := {
    "Library": Vector2i(15, 6), "Ranger's Lodge": Vector2i(5, 24),
    "Warrior's Academy": Vector2i(21, 12), "Fountain of Endurance": Vector2i(25, 20),
    "Raven Shrine": Vector2i(8, 17),
}
const NEUTRAL_ARMY := Vector2i(12, 29)
const DRAGON_LAIR := Vector2i(18, 45)
const BURIAL_CANDIDATE := Vector2i(26, 42)
## Gold piles for each kingdom (#745).
const GOLD_PILES := {"open": 16, "guarded": 8}
const GOLD_REGION := REGION_SIZE
## More chests and Ancient Tomes for each kingdom, placed in one half or region and mirrored (#892).
const TREASURES := {"chests": 2, "tomes": 2}

static func crown_relics() -> Array:
    return SURFACE_RELICS + [BURIED_RELIC]

static func create_map(seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("large-terrain:%d" % seed)
    var sites := HAMLETS + LESSER_SITES + CHESTS + IMPROVEMENTS.values() + [
        Vector2i(0, HOME.y), Vector2i(REGION_SIZE.x - 1, HOME.y), Vector2i(HOME.x, REGION_SIZE.y - 1),
        SHARED_ARTIFACT, RELIC_SITE, FRAGMENT_SITE, RECRUITMENT_SITE, NEUTRAL_ARMY,
        DRAGON_LAIR, BURIAL_CANDIDATE,
    ]
    var region_terrain := RegionalTerrain.create(REGION_SIZE, rng, HOME, sites, HAMLETS,
        [RELIC_SITE, RECRUITMENT_SITE, DRAGON_LAIR])
    var terrain := {}
    var factions := {}
    var hamlets := {}
    var locations := {}
    var camps := Small.recruitment_site_types()
    for index in range(FACTION_COUNT):
        var region: Vector2i = REGIONS[index]
        for tile: Vector2i in region_terrain:
            terrain[region_tile(tile, region)] = region_terrain[tile]
        var civilization := "Human"
        factions[index + 1] = Opening.create_faction(civilization, region_tile(HOME, region), index + 1)
        _place_hamlets(hamlets, region, index)
        _place_locations(locations, region, index)
        locations[region_tile(RECRUITMENT_SITE, region)] = camps[CAMP_TYPES[index]].duplicate(true)
    locations[region_tile(DRAGON_LAIR, Vector2i(1, 0))] = camps.back()
    var burial := region_tile(BURIAL_CANDIDATE, REGIONS[rng.randi_range(0, FACTION_COUNT - 1)])
    return {"terrain": terrain, "factions": factions, "hamlets": hamlets, "locations": locations, "burial_tile": burial}

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    var copies: Array[Vector2i] = []
    for region: Vector2i in REGIONS:
        copies.append(region_tile(tile, region))
    return copies

static func region_tile(tile: Vector2i, region: Vector2i) -> Vector2i:
    return Vector2i(tile.x + region.x * REGION_SIZE.x, tile.y if region.y == 0 else MAP_SIZE.y - 1 - tile.y)

static func _place_hamlets(hamlets: Dictionary, region: Vector2i, region_index: int) -> void:
    var names := ["Ford", "Market", "Watch", "Crossing"]
    var defenders := Small.EARLY_HAMLET_GARRISONS
    for index in HAMLETS.size():
        var tile := region_tile(HAMLETS[index], region)
        var civilization := "Human"
        var hamlet := Settlement.create(tile, civilization, 0, defenders[(region_index + index) % defenders.size()])
        hamlet.name = "%s %s" % [REGION_NAMES[region_index], names[index]]
        hamlets[tile] = hamlet

static func _place_locations(locations: Dictionary, region: Vector2i, region_index: int) -> void:
    for index in LESSER_SITES.size():
        var item: String = LESSER_ARTIFACTS[(region_index + index) % LESSER_ARTIFACTS.size()]
        locations[region_tile(LESSER_SITES[index], region)] = Opening.artifact_site(item)
    if region.x != 1:
        locations[region_tile(SHARED_ARTIFACT, region)] = Opening.artifact_site("merchant_ring")
        locations[region_tile(FRAGMENT_SITE, region)] = {"name": "Obelisk", "guarded": false, "fragment": true}
    locations[region_tile(RELIC_SITE, region)] = Opening.artifact_site(
        SURFACE_RELICS[region_index], {"spearmen": 10, "archers": 8})
    for tile: Vector2i in CHESTS:
        locations[region_tile(tile, region)] = Opening.chest_site("Medium")
    for place: String in IMPROVEMENTS:
        locations[region_tile(IMPROVEMENTS[place], region)] = Opening.improvement_site(place)
    locations[region_tile(NEUTRAL_ARMY, region)] = {
        "name": "Neutral Army", "guarded": true, "neutral_encounter": true, "join_offer": "paid",
        "civilization": "Human",
        "guardians": {"spearmen": 5, "archers": 2},
    }
