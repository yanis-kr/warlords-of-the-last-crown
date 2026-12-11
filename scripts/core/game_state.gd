extends RefCounted

const Scenario = preload("res://scripts/core/extra_small_scenario.gd")
const Movement = preload("res://scripts/core/movement.gd")
const TileAccess = Movement.TileAccess

enum Visibility { UNEXPLORED, EXPLORED, VISIBLE }

var map_size := Scenario.MAP_SIZE
var terrain: Dictionary
var locations: Dictionary
var factions: Dictionary
var player: int
var day: int
var _first_player: int
var _visible: Dictionary
var _explored: Dictionary

func _init(first_player: int = 1) -> void:
    reset(first_player)

func end_turn(acting_player: int) -> bool:
    if acting_player != player:
        return false

    player = 3 - player
    factions[player].hero.movement_spent = Vector2i(0, 1)
    if player == _first_player:
        day += 1
    return true

func reset(first_player: int) -> void:
    terrain = Scenario.create_terrain()
    locations = Scenario.create_locations()
    factions = Scenario.create_factions()
    _first_player = first_player if factions.has(first_player) else 1
    player = _first_player
    day = 1
    _visible = {}
    _explored = {1: {}, 2: {}}
    for faction_id: int in factions:
        _update_scouting(faction_id)

func movement_left(faction_id: int) -> int:
    var hero: Dictionary = factions[faction_id].hero
    return Movement.remaining(hero.army, hero.movement_spent)

func can_manage_capital(acting_player: int) -> bool:
    if acting_player != player:
        return false
    var faction: Dictionary = factions[player]
    return faction.hero.tile == faction.capital.tile

func transfer_at_capital(acting_player: int, troop: String, quantity: int,
        to_army: bool) -> bool:
    if not can_manage_capital(acting_player) or quantity <= 0:
        return false
    var faction: Dictionary = factions[player]
    var army: Dictionary = faction.hero.army
    var garrison: Dictionary = faction.capital.garrison
    var source := garrison if to_army else army
    var destination := army if to_army else garrison
    var stock: int = source.get(troop, 0)
    var capacity: int = faction.hero.leadership if to_army else faction.capital.garrison_capacity
    var used := Movement.leadership_used(destination)
    var cost: int = Movement.TROOPS.get(troop, {}).get("leadership", 0)
    if stock < quantity or used < 0 or cost <= 0 or used + quantity * cost > capacity:
        return false
    _remove_troops(source, troop, quantity)
    destination[troop] = destination.get(troop, 0) + quantity
    return true

func disband_troops(acting_player: int, troop: String, quantity: int) -> bool:
    if acting_player != player or quantity <= 0:
        return false
    var hero: Dictionary = factions[player].hero
    var army: Dictionary = hero.army
    if quantity > army.get(troop, 0):
        return false
    if not Movement.is_ground_passable(terrain, hero.tile):
        var reduced := army.duplicate()
        _remove_troops(reduced, troop, quantity)
        if not Movement.can_fly(reduced):
            return false
    _remove_troops(army, troop, quantity)
    return true

func _remove_troops(troops: Dictionary, troop: String, quantity: int) -> void:
    var remaining: int = troops[troop] - quantity
    if remaining == 0:
        troops.erase(troop)
    else:
        troops[troop] = remaining

func reachable_tiles(acting_player: int) -> Dictionary:
    if acting_player != player:
        return {}
    var hero: Dictionary = factions[player].hero
    return Movement.reachable(_known_terrain(player), hero.tile, movement_left(player),
        _known_access(), Movement.can_fly(hero.army))

func move_hero(acting_player: int, destination: Vector2i) -> bool:
    var costs := reachable_tiles(acting_player)
    if not costs.has(destination):
        return false
    var start: Vector2i = factions[player].hero.tile
    return follow_route(acting_player, destination) != start

func direction_cost(acting_player: int, direction: Vector2i) -> int:
    if acting_player != player:
        return 0
    var hero: Dictionary = factions[player].hero
    var next: Vector2i = hero.tile + direction
    return _legal_step(hero.tile, next, movement_left(player), Movement.can_fly(hero.army))

func move_direction(acting_player: int, direction: Vector2i) -> bool:
    var cost := direction_cost(acting_player, direction)
    if cost == 0:
        return false
    var tile: Vector2i = factions[player].hero.tile + direction
    _take_step(tile, cost)
    return true

func preview_route(acting_player: int, destination: Vector2i) -> Dictionary:
    if acting_player != player:
        return {}
    var hero: Dictionary = factions[player].hero
    var known := _known_terrain(player)
    var flies := Movement.can_fly(hero.army)
    var path := Movement.route(known, hero.tile, destination, _known_access(), flies)
    if path.is_empty():
        return {}
    var stops: Array[Dictionary] = []
    var previous: Vector2i = hero.tile
    var remaining := movement_left(player)
    var travel_day := day
    for tile in path:
        var cost := Movement.step_cost(known, previous, tile, flies)
        if cost > remaining:
            stops.append({"tile": previous, "day": travel_day})
            travel_day += 1
            remaining = Movement.allowance(hero.army)
        remaining -= cost
        previous = tile
    stops.append({"tile": destination, "day": travel_day})
    return {"path": path, "stops": stops}

func follow_route(acting_player: int, destination: Vector2i) -> Vector2i:
    if acting_player != player:
        return Vector2i(-1, -1)
    var hero: Dictionary = factions[player].hero
    var flies := Movement.can_fly(hero.army)
    var preview := preview_route(acting_player, destination)
    for tile: Vector2i in preview.get("path", []):
        var cost := _legal_step(hero.tile, tile, movement_left(player), flies)
        if cost == 0:
            break
        _take_step(tile, cost)
        if locations.has(tile):
            break
    return hero.tile

func tile_visibility(faction_id: int, tile: Vector2i) -> int:
    if _visible.get(faction_id, {}).has(tile):
        return Visibility.VISIBLE
    if _explored.get(faction_id, {}).has(tile):
        return Visibility.EXPLORED
    return Visibility.UNEXPLORED

func _take_step(tile: Vector2i, cost: int) -> void:
    var hero: Dictionary = factions[player].hero
    hero.tile = tile
    hero.movement_spent = Movement.spend(hero.army, hero.movement_spent, cost)
    _update_scouting(player)

func _legal_step(from: Vector2i, to: Vector2i, remaining: int, flies: bool) -> int:
    var enemy: Dictionary = factions[3 - player]
    if to == enemy.hero.tile or to == enemy.capital.tile:
        return 0
    if locations.get(to, {}).get("guarded", false):
        return 0
    var cost := Movement.step_cost(terrain, from, to, flies)
    return cost if cost <= remaining else 0

func _known_access() -> Dictionary:
    var enemy: Dictionary = factions[3 - player]
    var access := {}
    for tile: Vector2i in locations:
        if tile_visibility(player, tile) != Visibility.UNEXPLORED:
            access[tile] = TileAccess.BLOCKED if locations[tile].guarded else TileAccess.STOP
    if tile_visibility(player, enemy.capital.tile) != Visibility.UNEXPLORED:
        access[enemy.capital.tile] = TileAccess.BLOCKED
    if tile_visibility(player, enemy.hero.tile) == Visibility.VISIBLE:
        access[enemy.hero.tile] = TileAccess.BLOCKED
    return access

func _known_terrain(faction_id: int) -> Dictionary:
    var result := {}
    for tile: Vector2i in _explored[faction_id]:
        result[tile] = terrain[tile]
    return result

func _update_scouting(faction_id: int) -> void:
    var faction: Dictionary = factions[faction_id]
    var center: Vector2i = faction.hero.tile
    var radius := Scenario.STARTING_SCOUTING_RADIUS
    var visible := {faction.capital.tile: true}
    for y in range(center.y - radius, center.y + radius + 1):
        for x in range(center.x - radius, center.x + radius + 1):
            var tile := Vector2i(x, y)
            if terrain.has(tile):
                visible[tile] = true
    _visible[faction_id] = visible
    _explored[faction_id].merge(visible, true)
