extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Movement = Game.Movement

static func run(check: Callable) -> void:
    _layouts(check)
    _map_contract(check)
    _oriented_steps(check)
    _visit(check)
    _flight(check)
    _persistence(check)
    _legacy_occupant(check)
    _incompatible_legacy_occupants(check)

static func _layouts(check: Callable) -> void:
    for scenario: String in Game.SCENARIOS:
        var seeded := scenario in [Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]
        for seed_id in ([1, 17, 23, 42, 8901, 9201] if seeded else [42]):
            var g := Game.new(1, seed_id, scenario)
            var access := g._wall_access.duplicate(true)
            var valid := g.player == 1 and g.footprint_cells.size() == g.settlements().size() * 9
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
    var wall := gate + Vector2i.UP
    check.call(not g.move_direction(1, Vector2i.LEFT) and g.preview_route(1, wall).is_empty()
        and not g.reachable_tiles(1).has(wall) and not g._is_free_army_tile(1, wall, {}),
        "ground armies cannot enter or split onto a wall")
    var corner := gate + Vector2i(1, -1)
    var road: int = g.terrain[gate + Vector2i.RIGHT]
    g.terrain[gate + Vector2i.RIGHT] = Movement.Terrain.WATER
    army.movement_spent = Vector2i(3, 4)
    check.call(g.direction_cost(1, Vector2i(1, -1)) > 0 and g.reachable_tiles(1).has(corner)
        and g.preview_route(1, corner).get("path", []) == [corner],
        "legal outward diagonals bypass water and wall corner blocking")
    g.terrain[gate + Vector2i.RIGHT] = road
    army.movement_spent = Vector2i(0, 1)
    var allowance := g.movement_left(1)
    check.call(g.move_direction(1, Vector2i.RIGHT) and g.visiting_army_id(gate) == 0
        and g.world_army_id_at(1, army.tile) == 1, "a gate departure returns the hero to world occupancy")
    var visit := g.preview_route(1, wall)
    check.call(visit.get("destination") == gate and g.commit_route(1, wall, visit).status == "arrived"
        and g.visiting_army_id(gate) == 1 and g.movement_left(1) == allowance - 4,
        "a route selected on a visible wall visits the gate and preserves ordinary movement cost")
    var enemy: Dictionary = g.factions[2].capital
    g.selected_army(2).tile = enemy.tile + Vector2i(2, 0)
    enemy.garrison.clear()
    army.tile = enemy.tile + Vector2i.LEFT
    g._update_scouting(1)
    var before := g.movement_left(1)
    var visible_wall: Vector2i = enemy.tile + Vector2i.UP
    check.call(not g.can_attack_settlement(1, visible_wall) and g.can_attack_settlement(1, enemy.tile)
        and not g.attack_prediction(1, visible_wall).is_empty()
        and g.attack_prediction(1, visible_wall) == g.attack_prediction(1, enemy.tile),
        "adjacent attack scans use the gate while selected artwork resolves to its prediction")
    check.call(not g.move_hero(1, enemy.tile) and g.attack_settlement(1, enemy.tile + Vector2i.UP).get("captured", false)
        and g.visiting_army_id(enemy.tile) == 1 and g.movement_left(1) < before,
        "hostile gate requires conquest and the surviving attacker becomes its visitor")

static func _oriented_steps(check: Callable) -> void:
    var gate := Vector2i(4, 4)
    for outward: Vector2i in Game.Footprints.SIDES:
        var cells := {}
        var access := {Movement.GATE_FACING: {gate: outward}}
        for offset: Vector2i in Game.Footprints.centered(outward):
            cells[gate + offset] = gate
            access[gate + offset] = Movement.TileAccess.GATE if offset == Vector2i.ZERO else Movement.TileAccess.WALL
        var terrain := {gate: Movement.Terrain.ROAD}
        for direction: Vector2i in Movement.DIRECTIONS:
            terrain[gate + direction] = Movement.Terrain.ROAD
        terrain[gate + outward] = Movement.Terrain.MOUNTAINS
        var tangent := Vector2i(outward.y, outward.x)
        var approaches := [outward, outward + tangent, outward - tangent]
        for direction: Vector2i in Movement.DIRECTIONS:
            var adjacent := gate + direction
            var legal := direction in approaches
            var ground := legal and direction != outward
            check.call((Movement.step_cost(terrain, gate, adjacent, false, 0, access) == 3) == ground
                and (Movement.step_cost(terrain, adjacent, gate, false, 0, access) > 0) == legal
                and (Movement.step_cost(terrain, gate, adjacent, true, 0, access) > 0) == legal
                and (Movement.step_cost(terrain, adjacent, gate, true, 0, access) > 0) == legal,
                "gate %s agrees on entry, exit, flight, and diagonal costs for %s" % [outward, direction])
        check.call(cells.size() == 9 and Game.Footprints.orientations(cells) == {gate: outward},
            "3x3 castle has nine cells and a single centered gate facing %s" % outward)

static func _flight(check: Callable) -> void:
    var g := Game.new()
    var army := g.selected_army(1)
    var gate: Vector2i = g.factions[1].capital.tile
    var facing: Vector2i = g.settlement_gate_facing(gate)
    var tangent := Vector2i(facing.y, facing.x)
    army.tile = gate + facing + tangent
    army.troops = {"giant_eagles": 1}
    var wall := gate + tangent
    g._update_scouting(1)
    check.call(g.is_wall(wall) and not g.move_direction(1, -facing)
        and not g.reachable_tiles(1).has(wall) and not g._is_free_army_tile(1, wall, army.troops),
        "flying armies cannot enter walls with the dial, range, or deployment")
    var target := gate - facing * 3 + tangent
    for x in range(0, 12):
        for y in range(0, 12):
            g._explored[1][Vector2i(x, y)] = true
    var route := g.preview_route(1, target)
    check.call(not route.is_empty() and not route.path.any(func(tile: Vector2i) -> bool: return g.is_wall(tile))
        and g.move_hero(1, target) and army.tile == target,
        "flying routes go around walls even when a straight crossing is cheaper")

static func _persistence(check: Callable) -> void:
    var g := Game.new()
    var original := g.snapshot()
    var invalid := original.duplicate(true)
    invalid.factions[1].armies[1].erase("tile")
    check.call(not g.restore_snapshot(invalid) and g.snapshot() == original,
        "a malformed army position is rejected without changing the running campaign")
    invalid = original.duplicate(true)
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

static func _legacy_occupant(check: Callable) -> void:
    var game := Game.new()
    var gate: Vector2i = game.factions[1].capital.tile
    var old_position := gate + Vector2i.DOWN
    var parking := gate + Vector2i.ONE
    check.call(game.add_scenario_army(1, Game.Scenario.create_warlord_army(3, parking, {})),
        "legacy gate migration fixture contains a second hero")
    var id := game.army_id_at(1, parking)
    if id == 0:
        return
    var legacy := game.snapshot()
    for faction: Dictionary in legacy.factions.values():
        faction.capital.erase("gate_facing")
    legacy.factions[1].armies[id].tile = old_position
    var old_cells := Game.Footprints.build(legacy, game.scenario_id, game.map_size, true)
    var path := "user://legacy-gates-%d.save" % Time.get_ticks_usec()
    _write_legacy(path, legacy, old_cells)
    var restored := Save.read(path)
    check.call(restored.error == OK and restored.awaiting_handoff
        and restored.state.visiting_army_id(gate) == 1
        and restored.state.world_army_id_at(1, old_position) == id
        and restored.state.settlement_gate_facing(gate) != game.settlement_gate_facing(gate),
        "version nine migration finds a compatible centered edge without moving either army")
    if restored.error == OK:
        check.call(Save.write(restored.state, true, path) == OK
            and Save.read(path).state.snapshot() == restored.state.snapshot(),
            "migrated gate orientation survives a current save round trip")
    DirAccess.remove_absolute(path)

static func _incompatible_legacy_occupants(check: Callable) -> void:
    var game := Game.new()
    var gate: Vector2i = game.factions[1].capital.tile
    var parking := gate + Vector2i.ONE
    if not game.add_scenario_army(1, Game.Scenario.create_warlord_army(3, parking, {})) \
            or not game.add_scenario_army(1, Game.Scenario.create_warlord_army(4, gate + Vector2i.RIGHT, {})):
        check.call(false, "conflicting legacy occupancy fixture can place both armies")
        return
    var legacy := game.snapshot()
    for faction: Dictionary in legacy.factions.values():
        faction.capital.erase("gate_facing")
    legacy.factions[1].armies[game.army_id_at(1, parking)].tile = gate + Vector2i.DOWN
    var old_cells := Game.Footprints.build(legacy, game.scenario_id, game.map_size, true)
    var path := "user://legacy-gate-conflict-%d.save" % Time.get_ticks_usec()
    _write_legacy(path, legacy, old_cells)
    var original := FileAccess.get_file_as_bytes(path)
    check.call(Save.read(path).error == ERR_UNAVAILABLE and FileAccess.get_file_as_bytes(path) == original,
        "a valid old campaign with no free centered orientation is rejected without relocating armies or rewriting the file")
    DirAccess.remove_absolute(path)

static func _write_legacy(path: String, data: Dictionary, indexed_cells := {}) -> void:
    var payload_data := {"campaign": data, "awaiting_handoff": true}
    if not indexed_cells.is_empty():
        payload_data.footprint_cells = indexed_cells
    var payload := var_to_bytes(payload_data)
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_32(Save.MAGIC)
    file.store_32(6 if indexed_cells.is_empty() else Save.ARMY_IDENTITY_VERSION)
    file.store_buffer(Save._digest(payload))
    file.store_buffer(payload)
    file.close()

static func _map_contract(check: Callable) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        var game := Game.new(1, 42, scenario)
        var data := game.snapshot()
        var loaded := Game.new()
        check.call(data.generator_version == Game.MAP_GENERATOR_VERSION and loaded.restore_snapshot(data) and loaded.snapshot() == data,
            "%s retains generator version and map" % scenario)
        data.generator_version = 1
        check.call(loaded.restore_snapshot(data) and loaded.snapshot() == data, "%s keeps a map of an older generator" % scenario)
        data.erase("generator_version")
        data.match_seed = 17
        check.call(loaded.restore_snapshot(data) and loaded.generator_version == 0 and loaded.terrain == game.terrain
            and loaded.locations == game.locations and loaded.burial_tile == game.burial_tile,
            "%s legacy terrain and objectives take precedence over the seed" % scenario)
    var opening := Game.new()
    var cells := opening.footprint_cells
    var layout := opening.snapshot()
    layout.terrain[layout.burial_tile] = Movement.Terrain.WATER
    check.call(not Game._valid_opening(layout, cells, Game.EXTRA_SMALL), "reject a submerged dig site")
    layout = opening.snapshot()
    layout.locations[layout.burial_tile] = {"fragment": true}
    check.call(not Game._valid_opening(layout, cells, Game.EXTRA_SMALL), "reject a site over the buried relic")
    layout = opening.snapshot()
    for site: Dictionary in layout.locations.values():
        site.erase("artifact")
    check.call(not Game._valid_opening(layout, cells, Game.EXTRA_SMALL), "reject missing surface relics")
