extends RefCounted

const Small = preload("res://scripts/core/small_scenario.gd")
const Opening = preload("res://scripts/core/extra_small_scenario.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Footprints = preload("res://scripts/core/footprints.gd")
const Terrain = Movement.Terrain

const MAP_SIZE := Small.MAP_SIZE
const FACTION_COUNT := Small.FACTION_COUNT
const NEUTRAL_CITIES := 4
const STARTING_HERO_CLASS := Small.STARTING_HERO_CLASS
const FACTION_HERO_LIMIT := Small.FACTION_HERO_LIMIT
const FRAGMENT_COUNT := Small.FRAGMENT_COUNT
const BURIED_RELIC := Small.BURIED_RELIC
## Gold piles for each kingdom (#745). The river takes the last row of the half.
const GOLD_PILES := {"open": 4, "guarded": 2}
const GOLD_REGION := Vector2i(40, 19)
const TREASURES := Small.TREASURES

static func create_map(seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("small-terrain:%d" % seed)
    var home := Vector2i(rng.randi_range(3, 6), rng.randi_range(3, 6))
    var near := home + Vector2i(4, 0)
    var second := home + Vector2i(1, 8)
    var crossing := rng.randi_range(9, 16)
    var terrain := _terrain(rng, home, near, second, crossing)
    var reserved := {}
    for gate: Vector2i in [home, near, second]:
        var facing := Vector2i.RIGHT if gate == home else Vector2i.LEFT
        for offset in Footprints.centered(facing):
            reserved[gate + offset] = true
    var cells := reserved.duplicate()
    for cell in reserved:
        cells[_opposite(cell)] = true
    Footprints.clear_perimeter(terrain, cells)
    var sites := _site_candidates(terrain, home, reserved)
    sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
    _shuffle(sites, rng)
    var burial: Vector2i = sites.pop_back()
    var locations := _locations(sites, home, terrain, cells, burial)
    return {
        "terrain": terrain, "locations": locations, "burial_tile": burial,
        "factions": {1: Opening.create_faction("Human", home, 1),
            2: Opening.create_faction("Human", _opposite(home), 2)},
        "hamlets": Small.create_hamlets_at(near, second),
    }

static func crown_relics() -> Array:
    return Small.crown_relics()

static func gold_copies(tile: Vector2i) -> Array[Vector2i]:
    return [tile, _opposite(tile)]

static func _opposite(tile: Vector2i) -> Vector2i:
    return MAP_SIZE - Vector2i.ONE - tile

static func _mark(terrain: Dictionary, tile: Vector2i, kind: int) -> void:
    terrain[tile] = kind
    terrain[_opposite(tile)] = kind

static func _terrain(rng: RandomNumberGenerator, home: Vector2i, near: Vector2i,
        second: Vector2i, crossing: int) -> Dictionary:
    var terrain := {}
    for y in range(20):
        for x in range(MAP_SIZE.x):
            _mark(terrain, Vector2i(x, y), Terrain.GRASSLAND)
    var patches := [Terrain.FOREST, Terrain.FOREST, Terrain.HILLS, Terrain.HILLS,
        Terrain.MOUNTAINS, Terrain.SWAMP, Terrain.SNOW]
    for patch in range(28):
        var center := Vector2i(rng.randi_range(2, 37), rng.randi_range(1, 17))
        var radius := rng.randi_range(2, 4)
        for y in range(maxi(0, center.y - radius), mini(19, center.y + radius + 1)):
            for x in range(maxi(0, center.x - radius), mini(MAP_SIZE.x, center.x + radius + 1)):
                var tile := Vector2i(x, y)
                if center.distance_squared_to(tile) <= radius * radius:
                    _mark(terrain, tile, patches[patch % patches.size()])
    var west_bank := Vector2i(crossing, 18)
    var east_bank := Vector2i(MAP_SIZE.x - 1 - crossing, 18)
    for x in range(MAP_SIZE.x):
        _mark(terrain, Vector2i(x, 19), Terrain.ROAD if x in [west_bank.x, east_bank.x] else Terrain.WATER)
    _road(terrain, home, near)
    _road(terrain, home, second)
    _road(terrain, second, west_bank)
    _road(terrain, west_bank, east_bank)
    return terrain

static func _road(terrain: Dictionary, start: Vector2i, finish: Vector2i) -> void:
    var tile := start
    _mark(terrain, tile, Terrain.ROAD)
    while tile.x != finish.x:
        tile.x += signi(finish.x - tile.x)
        _mark(terrain, tile, Terrain.ROAD)
    while tile.y != finish.y:
        tile.y += signi(finish.y - tile.y)
        _mark(terrain, tile, Terrain.ROAD)

static func _site_candidates(terrain: Dictionary, home: Vector2i, reserved: Dictionary) -> Array[Vector2i]:
    var visited := {home: true}
    var queue: Array[Vector2i] = [home]
    var candidates: Array[Vector2i] = []
    var next_tile := 0
    while next_tile < queue.size():
        var tile := queue[next_tile]
        next_tile += 1
        if terrain[tile] != Terrain.ROAD and not reserved.has(tile):
            candidates.append(tile)
        for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            var neighbor: Vector2i = tile + step
            if neighbor.y < 19 and not reserved.has(neighbor) and not visited.has(neighbor) and Movement.is_ground_passable(terrain, neighbor):
                visited[neighbor] = true
                queue.append(neighbor)
    return candidates

static func _shuffle(tiles: Array[Vector2i], rng: RandomNumberGenerator) -> void:
    for index in range(tiles.size() - 1, 0, -1):
        var other := rng.randi_range(0, index)
        var tile := tiles[index]
        tiles[index] = tiles[other]
        tiles[other] = tile

static func _locations(tiles: Array[Vector2i], home: Vector2i, terrain: Dictionary, cells: Dictionary,
        burial: Vector2i) -> Dictionary:
    var sites := {}
    # Guards first: they need room, and every other site keeps out of their reach.
    var quiet: Array[Vector2i] = tiles.filter(func(tile: Vector2i) -> bool: 
        return _quiet(tile, terrain, cells) and mini(_apart(tile, burial), _apart(_opposite(tile), burial)) > 1)
    var dragons := _take_guarded(tiles, quiet, _foothills(quiet, home, terrain))
    var sword := _take_guarded(tiles, quiet, quiet)
    var eagles := _take_guarded(tiles, quiet, quiet)
    var mercenaries := _take_guarded(tiles, quiet, quiet)
    for relic: String in [Artifacts.IRON_HELM, "steel_blade", "guard_shield", "marching_boots", "scout_amulet", "merchant_ring"]:
        var tile: Vector2i = tiles.pop_back()
        sites[tile] = Opening.artifact_site(relic)
        sites[_opposite(tile)] = Opening.artifact_site(relic)
    sites[sword] = Opening.artifact_site(Artifacts.SWORD, {"spearmen": 10, "archers": 8})
    sites[_opposite(sword)] = Opening.artifact_site(Artifacts.RING, {"spearmen": 10, "archers": 8})
    for _pair in range(2):
        var tile: Vector2i = tiles.pop_back()
        var fragment := {"name": "Map Fragment Site", "guarded": false, "fragment": true}
        sites[tile] = fragment
        sites[_opposite(tile)] = fragment.duplicate()
    for _pair in range(4):
        var tile: Vector2i = tiles.pop_back()
        sites[tile] = Opening.chest_site("Medium")
        sites[_opposite(tile)] = Opening.chest_site("Medium")
    sites.merge(Small.recruitment_sites(mercenaries, eagles, _opposite(dragons)))
    for place: String in IMPROVEMENT_DISTANCE:
        var tile := _place_at(tiles, sites, home, IMPROVEMENT_DISTANCE[place])
        sites[tile] = Opening.improvement_site(place)
        sites[_opposite(tile)] = Opening.improvement_site(place)
    return sites

const LAIR_DISTANCE := 9  # from both capitals

## Guards attack on the eight squares around them: no road, gate or castle there, so nobody has to step aside (#864).
static func _quiet(tile: Vector2i, terrain: Dictionary, cells: Dictionary) -> bool:
    for offset: Vector2i in Movement.DIRECTIONS:
        if terrain.get(tile + offset, -1) in [-1, Terrain.ROAD]:
            return false
    for y in range(-2, 3):
        for x in range(-2, 3):  # one more square, for the road that leaves the gate
            if cells.has(tile + Vector2i(x, y)):
                return false
    return true

## Squares for the Dragon Lair: far from both capitals, and beside mountains where there are any.
static func _foothills(quiet: Array[Vector2i], home: Vector2i, terrain: Dictionary) -> Array[Vector2i]:
    var best: Array[Vector2i] = []
    var most := 0
    for tile in quiet:
        if mini(_apart(tile, home), _apart(tile, _opposite(home))) < LAIR_DISTANCE:
            continue
        var mountains := 0
        for offset: Vector2i in Movement.DIRECTIONS:
            mountains += int(terrain[tile + offset] == Terrain.MOUNTAINS)
        mountains = mini(mountains, 3)
        if mountains > most:
            best.clear()
            most = mountains
        if mountains == most:
            best.append(tile)
    return best

## Takes the last of these squares, and out of the lists everything in the guards' reach there or on the mirrored square.
static func _take_guarded(tiles: Array[Vector2i], quiet: Array[Vector2i], choices: Array[Vector2i]) -> Vector2i:
    var chosen: Vector2i = choices.back() if not choices.is_empty() else quiet.back() if not quiet.is_empty() else tiles.back()
    for list: Array[Vector2i] in [tiles, quiet]:
        for index in range(list.size() - 1, -1, -1):
            if mini(_apart(list[index], chosen), _apart(list[index], _opposite(chosen))) <= 1:
                list.remove_at(index)
    return chosen

static func _apart(from: Vector2i, to: Vector2i) -> int:
    return maxi(absi(from.x - to.x), absi(from.y - to.y))

## How far from home a hero finds each place, in squares (#720).
const IMPROVEMENT_DISTANCE := {
    "Library": Vector2i(4, 8), "Warrior's Academy": Vector2i(6, 11),
    "Ranger's Lodge": Vector2i(12, 20), "Fountain of Endurance": Vector2i(16, 30),
    "Raven Shrine": Vector2i(5, 10),
}

## A free tile at that distance and nearer home than the rival, two squares clear of other sites where the map allows it.
static func _place_at(tiles: Array[Vector2i], sites: Dictionary, home: Vector2i, distance: Vector2i) -> Vector2i:
    var apart := func(from: Vector2i, to: Vector2i) -> int: return maxi(absi(from.x - to.x), absi(from.y - to.y))
    var near := tiles.filter(func(tile: Vector2i) -> bool:
        return apart.call(tile, home) in range(distance.x, distance.y + 1) and apart.call(tile, home) < apart.call(tile, _opposite(home)))
    var clear := near.filter(func(tile: Vector2i) -> bool:
        return sites.keys().all(func(site: Vector2i) -> bool: return apart.call(tile, site) > 2))
    var choices: Array = clear if not clear.is_empty() else near if not near.is_empty() else tiles
    var chosen: Vector2i = choices.back()
    tiles.erase(chosen)
    return chosen
