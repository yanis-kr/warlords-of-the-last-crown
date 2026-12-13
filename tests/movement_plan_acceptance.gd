extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Movement = Game.Movement
const Terrain = Movement.Terrain
const Guardians = preload("res://tests/guardian_acceptance.gd")
const START := Vector2i(7, 8)
const GOAL := Vector2i(13, 8)
const BAND := Vector2i(10, 7)

static func _field(corridor := false) -> Game:
    var g := Guardians._field()
    g.selected_army(1).tile = START
    for x in range(5, 16):
        for y in range(4, 13):
            var tile := Vector2i(x, y)
            g.terrain[tile] = Terrain.GRASSLAND if not corridor or y == 8 else Terrain.MOUNTAINS
            g._explored[1][tile] = true
    g.locations[BAND] = Guardians._guard()
    g.terrain[BAND] = Terrain.GRASSLAND
    g._update_scouting(1)
    return g

static func run(check: Callable) -> void:
    var g := _field()
    var plan := g.preview_route(1, GOAL)
    var area := g.movement_range(1)
    check.call(plan.cost > 24 and plan.encounters.is_empty() and area.safe.get(GOAL) == plan.cost
        and not plan.path.any(func(tile): return area.zones.has(tile)), "a safe detour beats a shorter known encounter")
    check.call(g.commit_route(1, GOAL).status == "arrived" and g.selected_army(1).tile == GOAL
        and g.movement_left(1) == plan.balances.front() and g.battle_count == 0,
        "range, scheduled costs and execution agree on the detour")
    g = _field(true)
    plan = g.preview_route(1, GOAL)
    area = g.movement_range(1)
    var before := g.snapshot()
    check.call(area.danger.has(GOAL) and not area.safe.has(GOAL) and plan.encounters == [BAND]
        and plan.path.back() == Vector2i(9, 8) and plan.cost == 8 and g.commit_route(1, GOAL).status == "encounter"
        and g.snapshot() == before, "forced danger stops at first contact and requires side-effect-free confirmation")
    g.selected_army(1).movement_spent = Vector2i(1, 4)
    before = g.snapshot()
    check.call(g.commit_route(1, GOAL, plan).status == "stale" and g.snapshot() == before,
        "a changed movement allowance invalidates an uncommitted confirmation")
    plan = g.preview_route(1, GOAL)
    var result := g.commit_route(1, GOAL, plan)
    check.call(result.status == "intercepted" and result.tile == plan.path.back() and result.reports.size() == 1
        and g.movement_left(1) == plan.balances.back() and g.movement_range(1).safe.has(GOAL),
        "one confirmed encounter spends its prefix then refreshes the range")
    _fog(check)
    _terrain(check)
    _flight(check)
    _changed_crossing(check)

static func _fog(check: Callable) -> void:
    var g := _field()
    var other := _field()
    for game in [g, other]:
        game.locations.clear()
        game._update_scouting(1)
    var blocker := GOAL + Vector2i.UP
    other.locations[blocker] = Guardians._guard()
    other.selected_army(2).tile = GOAL
    check.call(g.tile_visibility(1, GOAL) == Game.Visibility.EXPLORED
        and g.movement_range(1) == other.movement_range(1)
        and g.inspect_destination(1, GOAL) == other.inspect_destination(1, GOAL)
        and g.preview_route(1, GOAL) == other.preview_route(1, GOAL),
        "identical observation gives identical range and plans with unseen occupants and guardians")
    var end := other.follow_route(1, GOAL)
    check.call(end == Vector2i(11, 8) and other.movement_left(1) == 16 and other.battle_count == 0
        and other.tile_visibility(1, GOAL) == Game.Visibility.VISIBLE
        and other.inspect_destination(1, GOAL).status == "encounter",
        "a newly observed occupied destination cannot be entered using a stale plan")
    var ally := g.selected_army(1).duplicate(true)
    ally.tile = START + Vector2i.RIGHT
    ally.heroes[0].id = 101
    var proposal := g.preview_route(1, ally.tile)
    check.call(g.add_scenario_army(1, ally) and g.inspect_destination(1, ally.tile).status == "occupied"
        and not g.reachable_tiles(1).has(ally.tile), "new friendly occupancy immediately blocks the destination")
    check.call(g.commit_route(1, ally.tile, proposal).status == "stale" and g.movement_left(1) == 32,
        "a confirmation whose destination has become occupied is stale")

static func _terrain(check: Callable) -> void:
    for kind in Terrain.values():
        var g := _field()
        g.locations.clear()
        var target := START + Vector2i(1, 1)
        g.terrain[target] = kind
        var expected := g.direction_cost(1, Vector2i(1, 1))
        var area := g.movement_range(1)
        if expected == 0:
            check.call(not area.safe.has(target) and g.inspect_destination(1, target).status == "unreachable",
                "ground armies cannot stop on terrain %d" % kind)
        else:
            var plan := g.preview_route(1, target)
            check.call(area.safe[target] == plan.cost and plan.cost <= expected and g.move_hero(1, target)
                and g.movement_left(1) == 32 - plan.cost, "diagonal terrain %d spends its cheapest legal route" % kind)
    var g := _field()
    g.locations.clear()
    g.selected_army(1).movement_spent = Vector2i(7, 8)
    var plan := g.preview_route(1, GOAL)
    check.call(g.inspect_destination(1, GOAL).status == "insufficient" and plan.today == 1
        and plan.stops.size() == 2 and plan.balances == [0, 12]
        and g.commit_route(1, GOAL).status == "day_stop" and g.movement_left(1) == 0
        and g.end_turn(1) and g.end_turn(2) and g.commit_route(1, GOAL).status == "arrived"
        and g.movement_left(1) == plan.balances.back(), "multi-day stops and remaining movement match actual handoffs")

static func _flight(check: Callable) -> void:
    var g := preload("res://tests/footprint_acceptance.gd")._flyer()
    var guard := Vector2i(2, 2)
    g.locations[guard] = Guardians._guard({"giant_eagles": 1})
    g._update_scouting(1)
    Guardians._restrict_crossing(g)
    var landing := Vector2i(5, 3)
    var plan := g.preview_route(1, landing)
    check.call(plan.encounters == [guard] and plan.stops.front().tile == plan.start and plan.today == 1
        and g.commit_route(1, landing, plan).status == "intercepted" and g.movement_left(1) == 76,
        "a predicted wall return can still commit the charged interception")

static func _changed_crossing(check: Callable) -> void:
    var fixture := preload("res://tests/footprint_acceptance.gd")
    var landing := Vector2i(5, 3)
    var g := fixture._flyer()
    var start: Vector2i = g.selected_army(1).tile
    var id := Vector2i(6, 2)
    g.locations[id] = Guardians._guard({"giant_eagles": 1})
    var result := g.commit_route(1, landing)
    check.call(result.status == "blocked" and result.tile == start and g.battle_count == 0
        and g.movement_left(1) == 68 and g.tile_visibility(1, id) == Game.Visibility.EXPLORED
        and g.known_interceptors(1, landing).has(id),
        "mid-flight scouting interrupts before a newly known encounter and restores fallback sight")
    g = fixture._flyer()
    id = Vector2i(2, 2)
    g.locations[id] = Guardians._guard({"giant_eagles": 1})
    g._update_scouting(1)
    Guardians._restrict_crossing(g)
    g._visible[1].erase(id)
    g.locations.erase(id)
    var preview := g.preview_route(1, landing)
    result = g.commit_route(1, landing, preview)
    check.call(preview.encounters == [id] and result.status == "blocked" and result.tile == start
        and g.movement_left(1) == 76 and g.tile_visibility(1, landing) == Game.Visibility.EXPLORED
        and g.battle_count == 0, "vanished interception never leaves a wall observation or a phantom day stop")
