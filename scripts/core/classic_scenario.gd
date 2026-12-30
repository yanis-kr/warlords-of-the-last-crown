extends RefCounted

## The Classic map (#917, TAD 4.6): one tall, hand-drawn continent for six kingdoms, with many neutral cities and uneven land,
## in the manner of the old warlord games. Coast, cities, roads and sites are the same in every campaign. Only the buried
## relic, the gold piles and the extra treasures move with the seed. The land and its names are our own.

const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Small = preload("res://scripts/core/small_scenario.gd")
const Footprints = preload("res://scripts/core/footprints.gd")
const GoldPiles = preload("res://scripts/core/gold_piles.gd")
const Settlement = Opening.Settlement
const Artifacts = Opening.Artifacts
const Movement = Opening.Movement
const Terrain = Opening.Terrain

const MAP_SIZE := Vector2i(80, 120)
const FACTION_COUNT := 6
const NEUTRAL_CITIES := 42
const FACTION_HERO_LIMIT := 8
const STARTING_HERO_CLASS := Opening.STARTING_HERO_CLASS
const FRAGMENT_COUNT := 4
const BURIED_RELIC := Artifacts.HELM
const SURFACE_RELICS := [Artifacts.SWORD, Artifacts.RING, Artifacts.SHIELD,
    Artifacts.BOOTS, Artifacts.ARMOR, Artifacts.AMULET]
const LESSER_ARTIFACTS := [Artifacts.IRON_HELM, "steel_blade", "guard_shield", "marching_boots",
    "scout_amulet", "merchant_ring"]

## The land at half scale: one letter is two by two squares.
## ~ water, = water with a bridge, . grass, f forest, h hills, m mountains, s swamp, * snow
const SCALE := 2
const LAND := [
    "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~****~~~~~~~~*****~~~~~~~~~~~~~~~~~",
    "~~~~********~~~~********~~~~****~~~~~~~~",
    "~~~***..*****~~***...*****~~******~~~~~~",
    "~~***.....***~~**.....***~~***..***~~~~~",
    "~~**.......*.~~*.......mm~~**.....**~~~~",
    "~~..........f~~........mmm~*.......*.~~~",
    "~~..........ff~~......mmm...........hh~~",
    "~~...........f~~.....hmmm...........hh~~",
    "~~...........f.~~....mmmh..............~",
    "~~............f......mmh...............~",
    "~~~...........ff....................f.~~",
    "~~~~.....h.....f......h............ff.~~",
    "~~~.....hhh..........mmm...........fff~~",
    "~~......hh..........mmmmh.........ffff~~",
    "~~ff................hmmmmh.........ff.~~",
    "~~ffff...............hmmmm...........~~~",
    "~~fffff................hmmh....hh...~~~~",
    "~~.fffff.......s........hh....hhhh...~~~",
    "~~..ffff......sss..............hhhh..~~~",
    "~~..fffff....ssss...............hh....~~",
    "~~...fff......ss.......................~",
    "~~~...f.........~~~....................~",
    "~~~~~==~~~.....~~~~~~..................~",
    "~~~~~~=~~~~=~~=~~~~~~~.................~",
    "~~........~=~~=~~~~~~~~...........f...~~",
    "~~.............~~~~~~~~~.........fff..~~",
    "~~.............~~~~~~~~~........ffff.~~~",
    "~~h.............~~~~~~~~.........ff..~~~",
    "~~hh.............~~~~~~...............~~",
    "~~hh..............~~~~.................~",
    "~~h................~~..................~",
    "~~.........ff......~~..................~",
    "~~........ffff......=.........h........~",
    "~~~......fffff......=........hhh......~~",
    "~~~.......fff.......~~........hh......~~",
    "~~~~.........m.......~...............~~~",
    "~~~.........mmm......~....s..........~~~",
    "~~.........mmmmh.....=...sss..........~~",
    "~~.........hmmmm.....=....ssss........~~",
    "~~..........mmmmh....~~....sss.........~",
    "~~...........hmm......~.....s..........~",
    "~~.....................~...............~",
    "~~.....................~~~==~~~~~......~",
    "~~....f................~~~==~~~~~~==~~~~",
    "~~...fff..............~~.......~~~==~~~~",
    "~~..ffff..............~~...............~",
    "~~...ff...............=................~",
    "~~....................=....ff..........~",
    "~~~...................~~..ffff.........~",
    "~~~....................~.ffffff.......~~",
    "~~......................=.fffff......~~~",
    "~~......hh..............=..ff........~~~",
    "~~.....hhhh.............~~............~~",
    "~~~.....hh...............~......hh....~~",
    "~~~~.....................~.....hhhh..~~~",
    "~~~~~..........~~~......~~......hh..~~~~",
    "~~~~~~~......~~~~~~~...~~~~........~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
    "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]
const GROUND := {"~": Terrain.WATER, "=": Terrain.WATER, ".": Terrain.GRASSLAND, "f": Terrain.FOREST,
    "h": Terrain.HILLS, "m": Terrain.MOUNTAINS, "s": Terrain.SWAMP, "*": Terrain.SNOW}

## Three kingdoms in the west and three in the east. Seats run clockwise from the northwest, so the seat across is half the way round (#915).
const HOMES := [Vector2i(16, 18), Vector2i(62, 16), Vector2i(62, 60), Vector2i(62, 102), Vector2i(16, 104), Vector2i(16, 58)]
## Every kingdom has one city four steps from its gate, for the first day; the others lie where the land puts them.
const FIRST_CITY := Vector2i(4, 0)
const FIRST_CITIES := ["Fernhollow", "Coldwater", "Larkspur", "Saltmarsh", "Millbrook", "Oakrest"]
const CITIES := {
    "Whitecap": Vector2i(20, 8), "Greywood": Vector2i(7, 14), "Ashford": Vector2i(28, 23), "Stagmoor": Vector2i(12, 30),
    "Thornfield": Vector2i(28, 34), "Greenholt": Vector2i(20, 42), "Frostgate": Vector2i(38, 10),
    "Ravenscar": Vector2i(36, 24), "Hollin": Vector2i(66, 8), "Eastreach": Vector2i(74, 24), "Highpass": Vector2i(54, 28),
    "Merrow": Vector2i(70, 40), "Kingsrest": Vector2i(38, 38), "Amberfield": Vector2i(56, 42),
    "Fenwatch": Vector2i(74, 50), "Lakewatch": Vector2i(50, 54), "Harrowgate": Vector2i(56, 68),
    "Sunmeadow": Vector2i(74, 70), "Westering": Vector2i(10, 54), "Longbarrow": Vector2i(28, 56),
    "Dunmere": Vector2i(30, 66), "Oldmere": Vector2i(10, 73), "Briarwick": Vector2i(18, 76),
    "Middlemarch": Vector2i(46, 74), "Blackfen": Vector2i(66, 82), "Barrow": Vector2i(50, 82),
    "Tidewell": Vector2i(72, 94), "Willowby": Vector2i(36, 82), "Copperhill": Vector2i(54, 94),
    "Southmark": Vector2i(72, 107), "Elmsworth": Vector2i(38, 94), "Stonebridge": Vector2i(24, 90),
    "Westfold": Vector2i(8, 86), "Reedham": Vector2i(30, 104), "Farhaven": Vector2i(18, 113),
    "Seagate": Vector2i(56, 110),
}
## The king's roads. They cross the rivers and make rings, so an army always has a second way round.
const ROADS := [
    ["Fernhollow", "Whitecap"], ["Fernhollow", "Greywood"], ["Fernhollow", "Ashford"], ["Fernhollow", "Stagmoor"],
    ["Ashford", "Thornfield"], ["Ashford", "Ravenscar"], ["Stagmoor", "Greenholt"], ["Thornfield", "Greenholt"],
    ["Frostgate", "Ravenscar"], ["Ravenscar", "Highpass"], ["Ravenscar", "Kingsrest"], ["Thornfield", "Kingsrest"],
    ["Coldwater", "Hollin"], ["Coldwater", "Eastreach"], ["Coldwater", "Highpass"], ["Eastreach", "Merrow"],
    ["Highpass", "Amberfield"], ["Merrow", "Amberfield"], ["Kingsrest", "Amberfield"], ["Merrow", "Fenwatch"],
    ["Amberfield", "Lakewatch"], ["Fenwatch", "Larkspur"], ["Lakewatch", "Larkspur"], ["Larkspur", "Sunmeadow"],
    ["Larkspur", "Harrowgate"], ["Lakewatch", "Harrowgate"], ["Harrowgate", "Middlemarch"], ["Greenholt", "Longbarrow"],
    ["Stagmoor", "Westering"], ["Westering", "Oakrest"], ["Oakrest", "Longbarrow"], ["Longbarrow", "Dunmere"],
    ["Oakrest", "Oldmere"], ["Oldmere", "Briarwick"], ["Dunmere", "Briarwick"], ["Dunmere", "Middlemarch"],
    ["Harrowgate", "Blackfen"], ["Sunmeadow", "Blackfen"], ["Middlemarch", "Barrow"], ["Blackfen", "Barrow"],
    ["Blackfen", "Tidewell"], ["Barrow", "Copperhill"], ["Barrow", "Willowby"], ["Dunmere", "Willowby"],
    ["Willowby", "Elmsworth"], ["Elmsworth", "Copperhill"], ["Copperhill", "Saltmarsh"], ["Tidewell", "Saltmarsh"],
    ["Saltmarsh", "Southmark"], ["Saltmarsh", "Seagate"], ["Seagate", "Reedham"], ["Briarwick", "Westfold"],
    ["Briarwick", "Stonebridge"], ["Stonebridge", "Elmsworth"], ["Stonebridge", "Millbrook"], ["Westfold", "Millbrook"],
    ["Millbrook", "Farhaven"], ["Millbrook", "Reedham"], ["Reedham", "Elmsworth"],
]

const DRAGON_LAIR := Vector2i(46, 36)
const CAMP_TYPES := [0, 2, 1, 0, 3, 1]
## What each kingdom has in its part of the land, and how far from its gate (nearest, farthest), in the order it is placed.
const RELIC_RING := Vector2i(16, 26)
const CAMP_RING := Vector2i(14, 26)
const NEUTRAL_RING := Vector2i(9, 18)
const FAR_RING := Vector2i(14, 26)  # obelisks and the places where the last relic may lie
const IMPROVEMENT_RINGS := {
    "Library": Vector2i(5, 11), "Raven Shrine": Vector2i(5, 11), "Ranger's Lodge": Vector2i(7, 14),
    "Warrior's Academy": Vector2i(10, 18), "Fountain of Endurance": Vector2i(14, 24),
}
const LESSER_RINGS := [Vector2i(4, 9), Vector2i(7, 13), Vector2i(10, 18), Vector2i(16, 26)]
const CHEST_RINGS := [Vector2i(5, 11), Vector2i(13, 24)]
const SITE_SEED := 917
const GUARD_ROOM := 4
const SITE_ROOM := 3

## The land is not mirrored, so these are numbers for the whole map (#745, #892).
const GOLD_PILES := {"open": 60, "guarded": 30}
const GOLD_REGION := MAP_SIZE
const TREASURES := {"chests": 12, "tomes": 12}

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    return [tile]

static func crown_relics() -> Array:
    return SURFACE_RELICS + [BURIED_RELIC]

static func create_map(seed: int) -> Dictionary:
    var layout := {"terrain": _draw_land(), "factions": {}, "hamlets": {}, "locations": {}, "burial_tile": Vector2i(-1, -1)}
    for index in FACTION_COUNT:
        layout.factions[index + 1] = Opening.create_faction("Human", HOMES[index], index + 1)
        layout.factions[index + 1].capital.gate_facing = Vector2i.RIGHT
        _found_city(layout, FIRST_CITIES[index], HOMES[index] + FIRST_CITY, Vector2i.LEFT)
    for city: String in CITIES:
        _found_city(layout, city, CITIES[city], Vector2i.DOWN)
    var cells := Footprints.build(layout, "classic", MAP_SIZE)
    for gate: Vector2i in cells.values():  # a gate stands on firm ground
        layout.terrain[gate] = Terrain.ROAD
    Footprints.clear_perimeter(layout.terrain, cells)
    _lay_roads(layout, cells)
    Footprints.connect_roads(layout.terrain, cells)
    var burials := _place_sites(layout, cells)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("classic-burial:%d" % seed)
    layout.burial_tile = burials[rng.randi_range(0, burials.size() - 1)]
    return layout

static func _found_city(layout: Dictionary, name: String, tile: Vector2i, facing: Vector2i) -> void:
    var defenders := Small.EARLY_HAMLET_GARRISONS
    var city := Settlement.create(tile, "Human", 0, defenders[layout.hamlets.size() % defenders.size()])
    city.name = name
    city.gate_facing = facing
    layout.hamlets[tile] = city

static func _letter(x: int, y: int) -> String:
    return LAND[clampi(y, 0, LAND.size() - 1)][clampi(x, 0, LAND[0].length() - 1)]

## Doubles the drawing. A corner takes the ground of its two sides where they agree, which turns steps into slopes.
static func _draw_land() -> Dictionary:
    var terrain := {}
    for y in MAP_SIZE.y:
        for x in MAP_SIZE.x:
            @warning_ignore("integer_division")
            var at := Vector2i(x / SCALE, y / SCALE)
            var letter := _letter(at.x, at.y)
            var beside := _letter(at.x + (1 if x % SCALE else -1), at.y)
            var above := _letter(at.x, at.y + (1 if y % SCALE else -1))
            var across := _letter(at.x + (-1 if x % SCALE else 1), at.y)
            var below := _letter(at.x, at.y + (-1 if y % SCALE else 1))
            if beside == above and across != beside and below != above and letter != "=" and beside != "=":
                letter = beside
            terrain[Vector2i(x, y)] = GROUND[letter]
    return terrain

static func _lay_roads(layout: Dictionary, cells: Dictionary) -> void:
    var terrain: Dictionary = layout.terrain
    var facing := Footprints.orientations(cells)
    var named := {}
    for tile: Vector2i in layout.hamlets:
        named[layout.hamlets[tile].name] = tile
    var grid := AStarGrid2D.new()
    grid.region = Rect2i(Vector2i.ZERO, MAP_SIZE)
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
    grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
    grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
    grid.update()
    for tile: Vector2i in terrain:
        @warning_ignore("integer_division")
        var bridge := _letter(tile.x / SCALE, tile.y / SCALE) == "="
        grid.set_point_solid(tile, cells.has(tile) or not (bridge or Movement.is_ground_passable(terrain, tile)))
        grid.set_point_weight_scale(tile, 1.6 if terrain[tile] == Terrain.GRASSLAND else 2.4)
    for ends: Array in ROADS:
        var from: Vector2i = named[ends[0]]
        var to: Vector2i = named[ends[1]]
        for tile: Vector2i in grid.get_id_path(from + facing[from], to + facing[to]):
            terrain[tile] = Terrain.ROAD
            grid.set_point_weight_scale(tile, 1.0)

## Every kingdom gets the same things at the same distances, spread over its own part of the land. Returns the squares
## where the last relic may lie, one for each kingdom.
static func _place_sites(layout: Dictionary, cells: Dictionary) -> Array[Vector2i]:
    var rng := RandomNumberGenerator.new()
    rng.seed = SITE_SEED
    var parts := _parts(layout, cells)
    var taken: Array[Vector2i] = [DRAGON_LAIR]
    for gate: Vector2i in HOMES + layout.hamlets.keys():
        taken.append(gate)
    var camps := Small.recruitment_site_types()
    layout.locations[DRAGON_LAIR] = camps.back()
    var put := func(seat: int, ring: Vector2i, site: Dictionary) -> Vector2i:
        var tile := _spot(layout, cells, parts[seat], seat, ring, taken, not site.get("guardians", {}).is_empty(), rng)
        taken.append(tile)
        if not site.is_empty():
            layout.locations[tile] = site
        return tile
    var burials: Array[Vector2i] = []
    for seat in FACTION_COUNT:
        put.call(seat, RELIC_RING, Opening.artifact_site(SURFACE_RELICS[seat], {"spearmen": 10, "archers": 8}))
    for seat in FACTION_COUNT:
        put.call(seat, CAMP_RING, camps[CAMP_TYPES[seat]].duplicate(true))
        put.call(seat, NEUTRAL_RING, {"name": "Neutral Army", "guarded": true, "neutral_encounter": true,
            "join_offer": "paid", "civilization": "Human", "guardians": {"spearmen": 5, "archers": 2}})
    for seat in FACTION_COUNT:
        burials.append(put.call(seat, FAR_RING, {}))
        if seat not in [1, 4]:  # four obelisks, for the kingdoms at the corners
            put.call(seat, FAR_RING, {"name": "Obelisk", "guarded": false, "fragment": true})
        for place: String in IMPROVEMENT_RINGS:
            put.call(seat, IMPROVEMENT_RINGS[place], Opening.improvement_site(place))
        for index in LESSER_RINGS.size():
            put.call(seat, LESSER_RINGS[index], Opening.artifact_site(LESSER_ARTIFACTS[(seat + index) % LESSER_ARTIFACTS.size()]))
        for ring: Vector2i in CHEST_RINGS:
            put.call(seat, ring, Opening.chest_site("Medium"))
    return burials

static func _apart(a: Vector2i, b: Vector2i) -> int:
    var delta := (a - b).abs()
    return maxi(delta.x, delta.y)

## The open ground nearest to each capital that can be walked to and has no road.
static func _parts(layout: Dictionary, cells: Dictionary) -> Array:
    var parts := []
    for seat in FACTION_COUNT:
        parts.append([])
    var walked := GoldPiles._walked(layout, cells)
    for tile: Vector2i in layout.terrain:
        if not walked.has(tile) or layout.terrain[tile] == Terrain.ROAD:
            continue
        var nearest := 0
        for seat in FACTION_COUNT:
            if HOMES[seat].distance_squared_to(tile) < HOMES[nearest].distance_squared_to(tile):
                nearest = seat
        parts[nearest].append(tile)
    return parts

## The emptiest of a few squares in the ring; a crowded ring grows outward until something fits.
static func _spot(layout: Dictionary, cells: Dictionary, part: Array, seat: int, ring: Vector2i, taken: Array[Vector2i],
        guarded: bool, rng: RandomNumberGenerator) -> Vector2i:
    var room := GUARD_ROOM if guarded else SITE_ROOM
    for farther in range(0, MAP_SIZE.x, 4):
        var squares := part.filter(func(tile: Vector2i) -> bool:
            var far := _apart(tile, HOMES[seat])
            return far >= ring.x and far <= ring.y + farther and (not guarded or GoldPiles._harmless(layout, cells, tile)))
        var best := GoldPiles._emptiest(squares.map(func(tile: Vector2i) -> Array: return [tile]), taken, room, rng)
        if not best.is_empty():
            return best[0]
    push_error("The Classic map has no room for a site of kingdom %d" % (seat + 1))
    return Vector2i(-1, -1)
