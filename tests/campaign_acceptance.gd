extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Scenario = GameState.Scenario
const Movement = GameState.Movement

static func run(check: Callable) -> void:
    _audit_map(check)
    for faction_id in [1, 2]:
        for scenario_id: String in [GameState.EXTRA_SMALL, GameState.SMALL, GameState.SEEDED_SMALL]:
            _play_steel(faction_id, check, scenario_id)
            _play_crown(faction_id, check, scenario_id)
    _compare_active_rushes(check)

static func _audit_map(check: Callable) -> void:
    var game := GameState.new()
    var counts := {"chest": 0, "fragment": 0, "improvement": 0, "neutral_encounter": 0,
        "production": 0, "artifact": 0, "tome": 0, "guarded": 0}
    for site: Dictionary in game.locations.values():
        for key: String in counts:
            if site.has(key) and (key != "guarded" or site.guarded):
                counts[key] += 1
    check.call(game.map_size == Vector2i(24, 24) and game.factions.size() == 2
        and game.terrain.size() == 576 and Scenario.crown_relics().size() == 3
        and counts == {"chest": 10, "fragment": 4, "improvement": 4, "neutral_encounter": 10,
            "production": 2, "artifact": 8, "tome": 6, "guarded": 14},
        "Extra Small map has the audited location and artifact counts")
    for faction_id in [1, 2]:
        var start: Vector2i = game.factions[faction_id].capital.tile
        var target: Vector2i = game.factions[3 - faction_id].capital.tile
        # A clear map gives a lower bound even before fog, guardians, or defenders.
        var path := Movement.route(game.terrain, start, target, {})
        var cost := 0
        var previous := start
        for tile: Vector2i in path:
            cost += Movement.step_cost(game.terrain, previous, tile)
            previous = tile
        check.call(not path.is_empty() and cost > Movement.allowance({})
            and cost > Movement.army_allowance(game.selected_army(faction_id)),
            "faction %d cannot reach the rival capital on Day 1, even with a lone hero" % faction_id)
        print("M10: Faction %d cheapest unblocked capital approach: %.2f MP" % [
            faction_id, cost / float(Movement.UNITS_PER_POINT),
        ])

static func _play_steel(faction_id: int, check: Callable, scenario_id: String) -> void:
    var clock := Time.get_ticks_msec()
    var game := GameState.new(faction_id, 42, scenario_id)
    var turns := [0]
    var capital: Vector2i = game.factions[faction_id].capital.tile
    var enemy_capital: Vector2i = game.factions[3 - faction_id].capital.tile
    if not _reinforce_opening(game, capital):
        check.call(false, "faction %d can reinforce from the opening Barracks and garrison" % faction_id)
        return
    if scenario_id == GameState.SMALL:
        # Both bridges cross relic aggression zones. Prepare for the forced battle.
        if not game.start_construction(faction_id, capital, "Archery Range") or not _next_turn(game, faction_id, turns) \
                or not game.recruit_troops(faction_id, capital, "archers", 7, true):
            check.call(false, "Small prepares for a guarded crossing")
            return
    var arrived := _travel(game, enemy_capital, true, turns)
    check.call(arrived and game.campaign_outcome == GameState.CampaignOutcome.STEEL
        and game.winner == faction_id, "%s faction %d earns Steel from the normal opening" % [scenario_id, faction_id])
    _report("Steel", faction_id, game, turns, clock)

static func _play_crown(faction_id: int, check: Callable, scenario_id: String) -> void:
    var clock := Time.get_ticks_msec()
    var game := GameState.new(faction_id, 42, scenario_id)
    var turns := [0]
    var capital: Vector2i = game.factions[faction_id].capital.tile
    if not _reinforce_opening(game, capital) or not game.start_construction(faction_id, capital, "Archery Range") \
            or not _next_turn(game, faction_id, turns) or not game.recruit_troops(faction_id, capital, "archers", 7, true):
        check.call(false, "faction %d can prepare a relic expedition using the normal economy" % faction_id)
        return
    var start: Vector2i = game.selected_army(faction_id).tile
    var sites: Array[Vector2i] = []
    var fragments: Array[Vector2i] = []
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.get("fragment", false):
            fragments.append(tile)
        if site.has("artifact") and GameState.Artifacts.ITEMS[site.artifact].ultimate:
            sites.append(tile)
    sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(start) < b.distance_squared_to(start))
    var hero_id: int = game.selected_army(faction_id).heroes[0].id
    for tile: Vector2i in sites:
        if not _travel(game, tile, true, turns) or not game.collect_artifact(faction_id, hero_id):
            check.call(false, "faction %d wins relic guard combat and collects the artifact at %s" % [faction_id, tile])
            return
    while not fragments.is_empty():
        var position: Vector2i = game.selected_army(faction_id).tile
        fragments.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
            return a.distance_squared_to(position) < b.distance_squared_to(position))
        var tile: Vector2i = fragments.pop_front()
        if not game.has_fragment(faction_id, tile) and not _travel(game, tile, false, turns):
            check.call(false, "faction %d can reach fragment site %s" % [faction_id, tile])
            return
    var burial := game.revealed_burial_tile(faction_id)
    if burial != game.burial_tile or not _travel(game, burial, false, turns):
        check.call(false, "faction %d discovers the burial site from all four fragments" % faction_id)
        return
    if not game.can_excavate(faction_id) and not _next_turn(game, faction_id, turns):
        check.call(false, "faction %d can begin a fresh turn at the burial site" % faction_id)
        return
    check.call(game.start_excavation(faction_id, hero_id) and _next_turn(game, faction_id, turns)
        and (game.forge_xs_crown(faction_id) and _next_turn(game, faction_id, turns) if scenario_id == GameState.EXTRA_SMALL else game.forge_crown(faction_id, hero_id, GameState.SCENARIOS[scenario_id].BURIED_RELIC))
        and game.campaign_outcome == GameState.CampaignOutcome.CROWN and game.winner == faction_id,
        "%s faction %d wins Crown from the normal opening" % [scenario_id, faction_id])
    _report("Crown", faction_id, game, turns, clock)

static func _compare_active_rushes(check: Callable) -> void:
    for starter in [1, 2]:
        var results := {"first": 0, "second": 0, "unfinished": 0, "with_battle": 0}
        for battle_seed in range(1, 13):
            var rush := _active_rush(starter, battle_seed)
            var place := "unfinished" if rush.winner == 0 else ("first" if rush.winner == starter else "second")
            results[place] += 1
            results.with_battle += int(rush.battles > 0)
        var replay := _active_rush(starter, 42)
        check.call(replay == _active_rush(starter, 42), "active rushes replay for starter %d" % starter)
        print("M10: Active rushes, starter %d: %s" % [starter, results])
        check.call(results.with_battle > 0,
            "the contested-bridge rushes exercise combat for starter %d" % starter)

static func _active_rush(starter: int, battle_seed: int) -> Dictionary:
    var game := GameState.new(starter, battle_seed)
    for turn in 16:
        var faction_id := game.player
        var army := game.selected_army(faction_id)
        if not army.is_empty():
            if game.day == 1:
                _reinforce_opening(game, game.factions[faction_id].capital.tile)
            var goal := _rush_target(game, faction_id, army.tile)
            if game.terrain.has(goal):
                var other_bridge := 6 if battle_seed % 2 == 0 else 17
                _rush_toward(game, faction_id, goal, other_bridge)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
            break
        game.end_turn(faction_id)
    return {"winner": game.winner, "battles": game.battle_count, "day": game.day}

static func _rush_target(game: GameState, faction_id: int, from: Vector2i) -> Vector2i:
    var rival := 3 - faction_id
    var target := Vector2i(-1, -1)
    for faction: Dictionary in game.factions.values():
        var capital: Dictionary = faction.capital
        if capital.owner == rival and (not game.terrain.has(target)
                or from.distance_squared_to(capital.tile) < from.distance_squared_to(target)):
            target = capital.tile
    if not game.terrain.has(target):
        target = game.selected_army(rival).get("tile", target)
    return target

static func _rush_toward(game: GameState, faction_id: int, goal: Vector2i, other_bridge: int) -> void:
    for step in 16:
        var army := game.selected_army(faction_id)
        if army.is_empty() or game.movement_left(faction_id) == 0:
            return
        if game.can_attack_settlement(faction_id, goal):
            game.attack_settlement(faction_id, goal)
            return
        var enemy := game.selected_army(3 - faction_id)
        if not enemy.is_empty() and game.can_attack_army(faction_id, enemy.tile):
            game.attack_army(faction_id, enemy.tile)
            continue
        var access := _guarded_tiles(game, goal)
        # Both scripts commit to the same crossing, alternating bridges by seed.
        access[Vector2i(other_bridge, 11)] = Movement.TileAccess.BLOCKED
        access[Vector2i(other_bridge, 12)] = Movement.TileAccess.BLOCKED
        if not enemy.is_empty() and enemy.tile != goal:
            access[enemy.tile] = Movement.TileAccess.BLOCKED
        var route := Movement.route(game.terrain, army.tile, goal, access)
        if route.is_empty() or not game.move_direction(faction_id, route.front() - army.tile):
            return

static func _reinforce_opening(game: GameState, capital: Vector2i) -> bool:
    return game.recruit_troops(game.player, capital, "spearmen", 12, true) \
        and game.transfer_at_capital(game.player, "spearmen", 10, true)

static func _travel(game: GameState, goal: Vector2i, attack_goal: bool, turns: Array) -> bool:
    var faction_id := game.player
    var army := game.selected_army(faction_id)
    if army.is_empty():
        return false
    if army.tile == goal:
        return not attack_goal
    var access := _guarded_tiles(game, goal)
    for settlement in game.settlements():
        if settlement.tile != goal and settlement.owner != faction_id:
            access[settlement.tile] = Movement.TileAccess.BLOCKED
    var path := Movement.route(game.terrain, army.tile, goal, access)
    if path.is_empty():
        return false
    for tile in path:
        if tile == goal and attack_goal and (not game.settlement_at(tile).is_empty() or game.locations.get(tile, {}).get("guarded", false)):
            return _attack(game, faction_id, tile, turns)
        var direction: Vector2i = tile - army.tile
        if not game.move_direction(faction_id, direction):
            if not _next_turn(game, faction_id, turns) or not game.move_direction(faction_id, direction):
                return false
    return true

static func _guarded_tiles(game: GameState, goal: Vector2i) -> Dictionary:
    var access := {}
    for cell in game.footprint_cells:
        if game.is_wall(cell):
            access[cell] = Movement.TileAccess.WALL
    for tile: Vector2i in game.locations:
        if tile != goal and game.locations[tile].guarded:
            access[tile] = Movement.TileAccess.BLOCKED
            if GameState.Guardians.hostile(game.locations[tile]) and not (game.scenario_id == GameState.SMALL and tile in GameState.SmallScenario.GUARDED_RELICS):
                for offset in Movement.DIRECTIONS:
                    if tile + offset != goal and not game.is_wall(tile + offset):
                        access[tile + offset] = Movement.TileAccess.BLOCKED
    return access

static func _attack(game: GameState, faction_id: int, tile: Vector2i, turns: Array) -> bool:
    if not game.can_attack_settlement(faction_id, tile) and not game.can_attack_neutral(faction_id, tile):
        if not _next_turn(game, faction_id, turns):
            return false
    if game.can_attack_settlement(faction_id, tile):
        return game.attack_settlement(faction_id, tile).get("captured", false)
    if game.can_attack_neutral(faction_id, tile):
        return game.attack_neutral(faction_id, tile).outcome == GameState.Battle.Outcome.ATTACKER_WINS
    return false

static func _next_turn(game: GameState, faction_id: int, turns: Array) -> bool:
    if not game.end_turn(faction_id) or not game.end_turn(3 - faction_id):
        return false
    turns[0] += 2
    return true

static func _report(path: String, faction_id: int, game: GameState, turns: Array, clock: int) -> void:
    print("Campaign: %s, %s, starter %d: Day %d, %d handoffs, %d ms scripted runtime" % [
        game.scenario_id, path, faction_id, game.day, turns[0], Time.get_ticks_msec() - clock,
    ])
