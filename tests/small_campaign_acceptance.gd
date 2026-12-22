extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Scenario = GameState.SmallScenario
const Movement = GameState.Movement
const RECRUITMENT_STOCK := {
    "Mercenary Camp": ["spearmen", "archers", "cavalry"],
    "Forest Encampment": ["spearmen", "archers", "cavalry"],
    "Eagle Nest": ["giant_eagles"],
    "Eagle Roost": ["giant_eagles"],
    "Dragon Lair": ["dragons"],
}

static func run(check: Callable) -> void:
    var game := GameState.new(1, 42, GameState.SMALL)
    var counts := {"lesser": 0, "surface_relics": 0, "fragments": 0}
    var valid_sites := true
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.has("artifact"):
            var kind := "surface_relics" if GameState.Artifacts.ITEMS[site.artifact].ultimate else "lesser"
            counts[kind] += 1
        counts.fragments += int(site.get("fragment", false))
        valid_sites = valid_sites and not game.hamlets.has(tile) and Movement.is_ground_passable(game.terrain, tile)
    check.call(game.map_size == Vector2i(40, 40) and game.terrain.size() == 1600
        and game.factions.size() == 2 and game.settlements().size() == 6 and game.hamlets.size() == 4
        and counts == {"lesser": 12, "surface_relics": 2, "fragments": 4}
        and game.victory_progress(1).total_relics == 3 and not game.locations.has(Scenario.BURIAL_TILE)
        and Movement.is_ground_passable(game.terrain, Scenario.BURIAL_TILE) and valid_sites,
        "Small has the required terrain, settlement, artifact and fragment counts and valid sites")
    check.call(_valid_recruitment_sites(game) and _all_sites_reachable(game, game.factions[1].capital.tile),
        "handcrafted Small has all five reachable, guarded recruitment sites with the correct stocks and cycles")
    var approach_costs: Array = []
    for first: int in [1, 2]:
        approach_costs.append(_test_opening(first, check))
    check.call(approach_costs[0] == approach_costs[1], "both Small factions have matched terrain-adjusted approaches")
    _test_limits_and_save(game, check)
    _test_generated_maps(check)
    var batch_price := 0
    for line: Dictionary in GameState.Production.LINES.values():
        batch_price += int(line.price) * int(line.batch)
    check.call(batch_price == 1375, "the five-day production batches cost 1,375 gold at baseline prices")

static func _test_opening(first: int, check: Callable) -> Array:
    var sample := GameState.new(first, 42, GameState.SMALL)
    var home: Dictionary = sample.factions[first].capital
    var rival: Dictionary = sample.factions[3 - first].capital
    var capital_cost := _route_cost(sample, home.tile, rival.tile)
    check.call(capital_cost > Movement.allowance({}) and capital_cost > Movement.army_allowance(sample.selected_army(first)),
        "Small opposing capital is beyond the first-day range of faction %d including a lone hero" % first)

    var approaches: Array[Dictionary] = []
    for hamlet: Dictionary in sample.hamlets.values():
        var cost := _route_cost(sample, home.tile, hamlet.tile)
        approaches.append({"tile": hamlet.tile, "cost": cost, "civilization": hamlet.civilization})
    approaches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
    var near: Dictionary = approaches[0]
    var second: Dictionary = approaches[1]
    check.call(near.cost > 0 and second.cost > 0 and near.civilization == "Human" and second.civilization == "Human"
        and near.cost <= Movement.army_allowance(sample.selected_army(first)),
        "Small faction %d can approach two nearby Human hamlets" % first)
    var wins := 0
    for battle_seed in range(1, 25):
        var game := GameState.new(first, battle_seed, GameState.SMALL)
        if _capture_opening_hamlet(game, home.tile, near.tile):
            wins += 1
    check.call(wins >= 23, "Small faction %d meets the reinforced Day 1 hamlet capture target (%d/24)" % [first, wins])
    print("POC 0.6: Starter %d, hamlet approach %.2f/%.2f MP, rival capital %.2f MP" % [
        first, near.cost / float(Movement.UNITS_PER_POINT), second.cost / float(Movement.UNITS_PER_POINT),
        capital_cost / float(Movement.UNITS_PER_POINT),
    ])
    return [near.cost, second.cost, capital_cost]

static func _capture_opening_hamlet(game: GameState, start: Vector2i, target: Vector2i) -> bool:
    if not game.recruit_troops(game.player, start, "spearmen", 12, true):
        return false
    var army := game.selected_army(game.player)
    var route := Movement.route(game.terrain, start, target, {})
    for tile: Vector2i in route:
        if tile == target:
            break
        if not game.move_direction(game.player, tile - army.tile):
            return false
    var battle := game.attack_settlement(game.player, target)
    return battle.get("captured", false) and game.day == 1 and army.troops.get("spearmen", 0) > 0 \
        and game.factions[game.player].capital.garrison == {"spearmen": 10}

static func _route_cost(game: GameState, start: Vector2i, target: Vector2i) -> int:
    var path := Movement.route(game.terrain, start, target, {})
    var cost := 0
    var previous := start
    for tile: Vector2i in path:
        cost += Movement.step_cost(game.terrain, previous, tile)
        previous = tile
    return cost

static func _test_limits_and_save(game: GameState, check: Callable) -> void:
    var home: Vector2i = game.factions[1].capital.tile
    var trio := GameState.Scenario.create_warlord_army(3, home + Vector2i.RIGHT, {})
    trio.heroes.append(GameState.Heroes.create(4, "Ranger", "Ilya"))
    trio.heroes.append(GameState.Heroes.create(5, "Warden", "Aren"))
    var fifth := GameState.Scenario.create_warlord_army(6, home + Vector2i.DOWN, {})
    check.call(game.add_scenario_army(1, trio) and game.active_hero_count(1) == 4
        and game.faction_hero_limit() == 4 and not game.add_scenario_army(1, fifth)
        and not game.merge_with_army(1, game.army_id_at(1, trio.tile)),
        "Small allows four heroes per faction across armies of at most three")
    for tile: Vector2i in Scenario.FRAGMENT_SITES:
        game.factions[1].fragments[tile] = true
    check.call(game.revealed_burial_tile(1) == Scenario.BURIAL_TILE,
        "Small fragment collection points to its own excavation tile")
    var path := "user://small-campaign-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(game, true, path) == OK, "Small saves a campaign in the handoff phase")
    var loaded := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(loaded.error == OK and loaded.awaiting_handoff and loaded.state.snapshot() == game.snapshot()
        and loaded.state.faction_hero_limit() == 4 and loaded.state.revealed_burial_tile(1) == Scenario.BURIAL_TILE,
        "Small resumes its map identity, rules and handoff")
    var legacy := game.snapshot()
    legacy.erase("burial_tile")
    legacy.erase("ai_difficulties")
    var payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": true})
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_32(CampaignSave.MAGIC)
    file.store_32(3)
    file.store_buffer(CampaignSave._digest(payload))
    file.store_buffer(payload)
    file.close()
    var migrated := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(migrated.error == OK and migrated.awaiting_handoff and migrated.state.snapshot() == game.snapshot(),
        "version-three Small saves acquire the fixed scenario's burial tile during migration")


static func _test_generated_maps(check: Callable) -> void:
    var first_seed := GameState.new(1, 42, GameState.SEEDED_SMALL)
    var replay := GameState.new(1, 42, GameState.SEEDED_SMALL)
    var another := GameState.new(1, 43, GameState.SEEDED_SMALL)
    check.call(first_seed.snapshot() == replay.snapshot()
        and first_seed.terrain != another.terrain and first_seed.locations != another.locations,
        "generated Small map is reproducible and distinct seeds change terrain and sites")
    var captures := 0
    for map_seed: int in range(1, 25):
        var game := GameState.new(1, map_seed, GameState.SEEDED_SMALL)
        var start: Vector2i = game.factions[1].capital.tile
        var rival: Vector2i = game.factions[2].capital.tile
        var capital_cost := _route_cost(game, start, rival)
        var counts := {"lower_bridge": 0, "upper_bridge": 0, "fragments": 0, "lesser": 0, "surface_relics": 0}
        var links_ok := _all_sites_reachable(game, start)
        for x in range(game.map_size.x):
            counts.upper_bridge += int(game.terrain[Vector2i(x, 19)] == Movement.Terrain.ROAD)
            counts.lower_bridge += int(game.terrain[Vector2i(x, 20)] == Movement.Terrain.ROAD)
        for site: Dictionary in game.locations.values():
            counts.fragments += int(site.get("fragment", false))
            if site.has("artifact"):
                var kind := "surface_relics" if GameState.Artifacts.ITEMS[site.artifact].ultimate else "lesser"
                counts[kind] += 1
        check.call(links_ok and _valid_recruitment_sites(game)
            and game.hamlets.size() == 4 and not game.locations.has(game.burial_tile)
            and counts == {"lower_bridge": 2, "upper_bridge": 2, "fragments": 4, "lesser": 12, "surface_relics": 2}
            and capital_cost == _route_cost(game, rival, start) and capital_cost > Movement.allowance({}),
            "generated seed %d has connected sites, two crossings, legal counts and fair capital separation" % map_seed)
        var near_hamlet := start + Vector2i(4, 0)
        var near_cost := _route_cost(game, start, near_hamlet)
        var far_cost := _route_cost(game, start, start + Vector2i(1, 8))
        var mirror := GameState.new(2, map_seed, GameState.SEEDED_SMALL)
        check.call(near_cost == _route_cost(mirror, rival, rival - Vector2i(4, 0))
            and far_cost == _route_cost(mirror, rival, rival - Vector2i(1, 8)),
            "generated seed %d matches route costs to both nearby hamlets for each faction" % map_seed)
        captures += int(_capture_opening_hamlet(game, start, near_hamlet))
        captures += int(_capture_opening_hamlet(mirror, rival, rival - Vector2i(4, 0)))
    check.call(captures >= 46, "generated maps meet reinforced Day 1 capture target (%d/48)" % captures)
    var path := "user://seeded-campaign-%d.save" % Time.get_ticks_usec()
    first_seed.end_turn(1)
    check.call(CampaignSave.write(first_seed, true, path) == OK, "generated Small map saves at handoff")
    var saved := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(saved.error == OK and saved.awaiting_handoff and saved.state.snapshot() == first_seed.snapshot(),
        "generated Small reload preserves its seed, layout, burial tile and handoff")

static func _all_sites_reachable(game: GameState, start: Vector2i) -> bool:
    var visited := {start: true}
    var queue: Array[Vector2i] = [start]
    var index := 0
    while index < queue.size():
        var tile := queue[index]
        index += 1
        for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            var next: Vector2i = tile + step
            if not visited.has(next) and Movement.is_ground_passable(game.terrain, next):
                visited[next] = true
                queue.append(next)
    for tile: Vector2i in game.locations:
        if game.hamlets.has(tile) or not visited.has(tile):
            return false
    for tile: Vector2i in game.hamlets:
        if not visited.has(tile):
            return false
    return visited.has(game.burial_tile)

static func _valid_recruitment_sites(game: GameState) -> bool:
    var seen := {}
    for site: Dictionary in game.locations.values():
        if not site.has("production"):
            continue
        if seen.has(site.name) or not RECRUITMENT_STOCK.has(site.name) or not site.guarded \
                or site.guardians.is_empty() or site.production.keys() != RECRUITMENT_STOCK[site.name]:
            return false
        var cycle := 10 if site.name == "Dragon Lair" else 5
        if site.cycle_days != cycle:
            return false
        for stock: Dictionary in site.production.values():
            if stock.days_remaining != cycle or stock.reserve <= 0:
                return false
        seen[site.name] = true
    return seen.size() == RECRUITMENT_STOCK.size()
