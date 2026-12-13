extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Movement = Game.Movement

static func run(check: Callable) -> void:
    _layouts(check)
    _visit(check)
    _flight(check)
    _persistence(check)

static func _layouts(check: Callable) -> void:
    for scenario: String in Game.SCENARIOS:
        var seeded := scenario in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]
        for seed_id in ([1, 17, 23, 42, 8901, 9201] if seeded else [42]):
            var g := Game.new(1, seed_id, scenario)
            var access := {}
            var valid := g.player == 1 and g.footprint_cells.size() == g.settlements().size() * 6
            if not valid:
                check.call(false, "%s seed %d loads all footprints" % [scenario, seed_id])
                continue
            for tile: Vector2i in g.footprint_cells:
                access[tile] = Movement.TileAccess.WALL if g.is_wall(tile) else Movement.TileAccess.GATE
                valid = valid and not g.locations.has(tile) and tile != g.burial_tile
            var start: Vector2i = g.factions[1].capital.tile
            var costs := Movement.reachable(g.terrain, start, 2048, access)
            for site: Vector2i in g.locations.keys() + [g.burial_tile]:
                valid = valid and costs.has(site)
            for settlement in g.settlements():
                valid = valid and (settlement.tile == start or costs.has(settlement.tile))
            check.call(valid, "%s seed %d ground routes reach sites and gates around walls" % [scenario, seed_id])
            if seeded:
                for id in g.factions:
                    var home: Vector2i = g.factions[id].capital.tile
                    var nearby := Movement.reachable(g.terrain, home, Movement.allowance({}), access)
                    var nearest := 999
                    for tile in g.hamlets:
                        nearest = mini(nearest, nearby.get(tile, 999))
                    var safe := true
                    for rival in g.factions:
                        if rival != id and nearby.has(g.factions[rival].capital.tile):
                            safe = false
                    check.call(nearest == 2 * Movement.UNITS_PER_POINT and safe,
                        "%s seed %d seat %d retains a 2 MP hamlet and no rival rush" % [scenario, seed_id, id])

static func _visit(check: Callable) -> void:
    var g := Game.new()
    var army := g.selected_army(1)
    var gate: Vector2i = army.tile
    check.call(g.visiting_army_id(gate) == 1 and g.world_army_id_at(1, gate) == 0,
        "a starting visitor is inside the gate, not a second map occupant")
    var wall := gate + Vector2i.LEFT
    check.call(not g.move_direction(1, Vector2i.LEFT) and g.preview_route(1, wall).is_empty()
        and not g.reachable_tiles(1).has(wall) and not g._is_free_army_tile(1, wall, {}),
        "ground armies cannot enter or split onto a wall")
    var corner := gate + Vector2i(1, -1)
    var road: int = g.terrain[gate + Vector2i.RIGHT]
    g.terrain[gate + Vector2i.RIGHT] = Movement.Terrain.WATER
    army.movement_spent = Vector2i(3, 4)
    check.call(not g.move_direction(1, Vector2i(1, -1)) and not g.reachable_tiles(1).has(corner)
        and g.preview_route(1, corner).get("path", []) != [corner],
        "water and a castle wall close the ground diagonal for commands and routes")
    g.terrain[gate + Vector2i.RIGHT] = road
    army.movement_spent = Vector2i(0, 1)
    var allowance := g.movement_left(1)
    check.call(g.move_direction(1, Vector2i.RIGHT) and g.visiting_army_id(gate) == 0
        and g.world_army_id_at(1, army.tile) == 1 and g.move_hero(1, gate)
        and g.visiting_army_id(gate) == 1 and g.movement_left(1) == allowance - 4,
        "departure and re-entry spend the two road steps without restoring movement")
    var enemy: Dictionary = g.factions[2].capital
    g.selected_army(2).tile = enemy.tile + Vector2i.UP
    enemy.garrison.clear()
    army.tile = enemy.tile + Vector2i.LEFT
    g._update_scouting(1)
    var before := g.movement_left(1)
    check.call(not g.move_hero(1, enemy.tile) and g.attack_settlement(1, enemy.tile).get("captured", false)
        and g.visiting_army_id(enemy.tile) == 1 and g.movement_left(1) < before,
        "hostile gate requires conquest and the surviving attacker becomes its visitor")

static func _flyer() -> Game:
    var g := Game.new()
    var army := g.selected_army(1)
    army.tile = Vector2i(1, 3)
    army.troops = {"giant_eagles": 1}
    g._update_scouting(1)
    g._explored[1][Vector2i(5, 3)] = true
    return g

static func _flight(check: Callable) -> void:
    var g := _flyer()
    var army := g.selected_army(1)
    var landing := Vector2i(5, 3)
    var fallback: Vector2i = army.tile
    var wall := fallback + Vector2i.RIGHT
    check.call(g.is_wall(wall) and not g.move_direction(1, Vector2i.RIGHT)
        and not g.reachable_tiles(1).has(wall) and g.preview_route(1, wall).is_empty()
        and not g.move_hero(1, wall) and not g._is_free_army_tile(1, wall, army.troops),
        "flight never offers a wall as an endpoint")
    army.movement_spent = Vector2i(17, 20)
    var route := g.preview_route(1, landing)
    check.call(not route.is_empty() and route.stops.front().tile == fallback
        and not g.reachable_tiles(1).has(landing) and g.follow_route(1, landing) == fallback
        and g.movement_left(1) == 12, "flight waits before crossing if the landing is unaffordable")
    army.movement_spent = Vector2i(0, 1)
    check.call(g.reachable_tiles(1).get(landing) == 16 and g.move_hero(1, landing)
        and army.tile == landing and g.movement_left(1) == 64, "flight pays for all three walls and landing")
    g = _flyer()
    g.selected_army(2).tile = landing
    g.artifact_bags[fallback] = [Game.Artifacts.SWORD]
    check.call(g.tile_visibility(1, landing) == Game.Visibility.EXPLORED
        and g.follow_route(1, landing) == fallback and g.movement_left(1) == 68
        and g.artifact_bags.has(fallback) and g.tile_visibility(1, landing) == Game.Visibility.EXPLORED,
        "a newly detected blocker returns the flyer to the reserved fallback without pickup or refund")
    var restored := Game.new()
    check.call(restored.restore_snapshot(g.snapshot()) and restored.selected_army(1).tile == fallback
        and restored.movement_left(1) == 68, "only the resolved flight position survives reload")

static func _persistence(check: Callable) -> void:
    var g := Game.new()
    var original := g.snapshot()
    var invalid := original.duplicate(true)
    invalid.factions[1].capital.tile = Vector2i.ZERO
    check.call(not g.restore_snapshot(invalid), "reject an out-of-bounds plot")
    invalid = original.duplicate(true)
    invalid.factions[2].capital.tile = Vector2i(4, 4)
    check.call(not g.restore_snapshot(invalid), "reject overlapping anchors")
    invalid = original.duplicate(true)
    for direction in Movement.DIRECTIONS:
        invalid.terrain[Vector2i(4, 4) + direction] = Movement.Terrain.WATER
    check.call(not g.restore_snapshot(invalid) and g.snapshot() == original,
        "reject blocked gates without replacing the running campaign")
    invalid.terrain[Vector2i(5, 4)] = Movement.Terrain.ROAD
    for y in range(3, 6):
        invalid.terrain[Vector2i(6, y)] = Movement.Terrain.WATER
    check.call(not g.restore_snapshot(invalid), "an isolated gate pocket is not a connected approach")
    var path := "user://wall-%d.save" % Time.get_ticks_usec()
    check.call(Save.write(g, true, path) == OK, "save the gate visitor")
    g.terrain = invalid.terrain
    check.call(Save.write(g, false, path) == ERR_INVALID_DATA and Save.read(path).state.snapshot() == original,
        "an isolated gate cannot overwrite a valid save")
    g.terrain = original.terrain.duplicate()
    g.selected_army(1).tile = Vector2i(3, 4)
    check.call(Save.write(g, false, path) == ERR_INVALID_DATA and Save.read(path).state.snapshot() == original,
        "an invalid wall position cannot replace a valid disk save")
    for field in ["artifact_bags", "fallen_heroes"]:
        var data := original.duplicate(true)
        var wall := Vector2i(3, 4)
        if field == "artifact_bags":
            data.artifact_bags[wall] = [Game.Artifacts.SWORD]
        else:
            data.fallen_heroes[99] = {"tile": wall, "faction": 1}
        _write_legacy(path, data)
        var bytes := FileAccess.get_file_as_bytes(path)
        check.call(Save.read(path).error == ERR_UNAVAILABLE and FileAccess.get_file_as_bytes(path) == bytes,
            "v6 wall conflict for %s is rejected without rewriting the save" % field)
    for name in [Game.SEEDED_SMALL, Game.TUTORIAL]:
        var legacy := Game.new(1, 23, name)
        var data := legacy.snapshot()
        var gate: Vector2i = legacy.factions[1].capital.tile
        _write_legacy(path, data)
        var loaded := Save.read(path)
        check.call(loaded.error == OK and loaded.state.visiting_army_id(gate) == 1
            and loaded.state.footprint_cells == legacy.footprint_cells, "%s compatible v6 save rebuilds gates" % name)
        var blocked := gate
        for cell in legacy.footprint_cells:
            if legacy.is_wall(cell):
                blocked = cell
                break
        data.locations[blocked] = {"fragment":true}
        check.call(not legacy.restore_snapshot(data), "%s legacy landmark under a wall is rejected" % name)
    DirAccess.remove_absolute(path)

static func _write_legacy(path: String, data: Dictionary) -> void:
    var payload := var_to_bytes({"campaign":data, "awaiting_handoff":true})
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_32(Save.MAGIC)
    file.store_32(6)
    file.store_buffer(Save._digest(payload))
    file.store_buffer(payload)
    file.close()
