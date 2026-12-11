extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Scenario = GameState.Scenario
const Movement = GameState.Movement

static func run(check: Callable) -> void:
    _audit_map(check)
    for faction_id in [1, 2]:
        _play_steel(faction_id, check)
        _play_crown(faction_id, check)

static func _audit_map(check: Callable) -> void:
    var game := GameState.new()
    var counts := {"chest": 0, "fragment": 0, "improvement": 0, "neutral_encounter": 0,
        "production": 0, "artifact": 0, "guarded": 0}
    for site: Dictionary in game.locations.values():
        for key: String in counts:
            if site.has(key) and (key != "guarded" or site.guarded):
                counts[key] += 1
    check.call(game.map_size == Vector2i(24, 24) and game.factions.size() == 2
        and game.terrain.size() == 576 and Scenario.crown_relics().size() == 3
        and counts == {"chest": 8, "fragment": 4, "improvement": 4, "neutral_encounter": 10,
            "production": 2, "artifact": 8, "guarded": 14},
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

static func _play_steel(faction_id: int, check: Callable) -> void:
    var clock := Time.get_ticks_msec()
    var game := GameState.new(faction_id, 42)
    var turns := [0]
    var capital: Vector2i = game.factions[faction_id].capital.tile
    var enemy_capital: Vector2i = game.factions[3 - faction_id].capital.tile
    if not _reinforce_opening(game, capital):
        check.call(false, "faction %d can reinforce from the opening Barracks and garrison" % faction_id)
        return
    var arrived := _travel(game, enemy_capital, true, turns)
    check.call(arrived and game.campaign_outcome == GameState.CampaignOutcome.STEEL
        and game.winner == faction_id, "faction %d earns Steel from the normal opening" % faction_id)
    _report("Steel", faction_id, game, turns, clock)

static func _play_crown(faction_id: int, check: Callable) -> void:
    var clock := Time.get_ticks_msec()
    var game := GameState.new(faction_id, 42)
    var turns := [0]
    var capital: Vector2i = game.factions[faction_id].capital.tile
    if not _reinforce_opening(game, capital) or not game.start_construction(faction_id, capital, "Archery Range") \
            or not _next_turn(game, faction_id, turns) or not game.recruit_troops(faction_id, capital, "archers", 7, true):
        check.call(false, "faction %d can prepare a relic expedition using the normal economy" % faction_id)
        return
    var start: Vector2i = game.selected_army(faction_id).tile
    var sites: Array = Scenario.GUARDED_RELICS.keys()
    sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(start) < b.distance_squared_to(start))
    var hero_id: int = game.selected_army(faction_id).heroes[0].id
    for tile: Vector2i in sites:
        if not _travel(game, tile, true, turns) or not game.collect_artifact(faction_id, hero_id):
            check.call(false, "faction %d wins relic guard combat and collects the artifact at %s" % [faction_id, tile])
            return
    for tile: Vector2i in Scenario.FRAGMENT_SITES:
        if not _travel(game, tile, false, turns):
            check.call(false, "faction %d can reach fragment site %s" % [faction_id, tile])
            return
    var burial := game.revealed_burial_tile(faction_id)
    if burial != Scenario.BURIAL_TILE or not _travel(game, burial, false, turns):
        check.call(false, "faction %d discovers the burial site from all four fragments" % faction_id)
        return
    if not game.can_excavate(faction_id) and not _next_turn(game, faction_id, turns):
        check.call(false, "faction %d can begin a fresh turn at the burial site" % faction_id)
        return
    check.call(game.start_excavation(faction_id, hero_id) and _next_turn(game, faction_id, turns)
        and game.campaign_outcome == GameState.CampaignOutcome.CROWN and game.winner == faction_id,
        "faction %d wins Crown from the normal opening after recovering all three relics" % faction_id)
    _report("Crown", faction_id, game, turns, clock)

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
    var access := {}
    for tile: Vector2i in game.locations:
        if tile != goal and game.locations[tile].guarded:
            access[tile] = Movement.TileAccess.BLOCKED
    var rival_capital: Vector2i = game.factions[3 - faction_id].capital.tile
    if rival_capital != goal:
        access[rival_capital] = Movement.TileAccess.BLOCKED
    var path := Movement.route(game.terrain, army.tile, goal, access)
    if path.is_empty():
        return false
    for tile in path:
        if tile == goal and attack_goal:
            return _attack(game, faction_id, tile, turns)
        var direction: Vector2i = tile - army.tile
        if not game.move_direction(faction_id, direction):
            if not _next_turn(game, faction_id, turns) or not game.move_direction(faction_id, direction):
                return false
    return true

static func _attack(game: GameState, faction_id: int, tile: Vector2i, turns: Array) -> bool:
    if not game.can_attack_capital(faction_id, tile) and not game.can_attack_neutral(faction_id, tile):
        if not _next_turn(game, faction_id, turns):
            return false
    if game.can_attack_capital(faction_id, tile):
        return game.attack_capital(faction_id, tile).get("captured", false)
    if game.can_attack_neutral(faction_id, tile):
        return game.attack_neutral(faction_id, tile).outcome == GameState.Battle.Outcome.ATTACKER_WINS
    return false

static func _next_turn(game: GameState, faction_id: int, turns: Array) -> bool:
    if not game.end_turn(faction_id) or not game.end_turn(3 - faction_id):
        return false
    turns[0] += 2
    return true

static func _report(path: String, faction_id: int, game: GameState, turns: Array, clock: int) -> void:
    print("M10: %s, starter %d: Day %d, %d handoffs, %d ms scripted runtime" % [
        path, faction_id, game.day, turns[0], Time.get_ticks_msec() - clock,
    ])
