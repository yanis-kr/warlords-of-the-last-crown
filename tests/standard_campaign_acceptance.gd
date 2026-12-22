extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const SmallAcceptance = preload("res://tests/small_campaign_acceptance.gd")
const Scenario = GameState.StandardScenario
const Movement = GameState.Movement
const Artifacts = GameState.Artifacts

static func run(check: Callable) -> void:
    var game := GameState.new(1, 42, GameState.STANDARD)
    var counts := {"lesser": 0, "fragments": 0, "camps": 0}
    var surface_relics: Array = []
    var valid_sites := not game.locations.has(game.burial_tile) and not game.hamlets.has(game.burial_tile)
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.has("artifact"):
            if Artifacts.ITEMS[site.artifact].ultimate:
                surface_relics.append(site.artifact)
            else:
                counts.lesser += 1
        counts.fragments += int(site.get("fragment", false))
        counts.camps += int(site.has("production"))
        valid_sites = valid_sites and not game.hamlets.has(tile)
    surface_relics.sort()
    var expected_relics := Scenario.SURFACE_RELICS.duplicate()
    expected_relics.sort()
    check.call(game.map_size == Vector2i(64, 64) and game.terrain.size() == 64 * 64
        and game.factions.size() == 4 and game.hamlets.size() == 12 and game.settlements().size() == 16
        and counts == {"lesser": 20, "fragments": 4, "camps": 5} and surface_relics == expected_relics
        and valid_sites and game.victory_progress(1).total_relics == 5
        and game.faction_hero_limit() == 6 and GameState.ARMY_HERO_LIMIT == 3,
        "Standard contains the required map, faction, settlement and artifact counts")
    check.call(game.snapshot() == GameState.new(1, 42, GameState.STANDARD).snapshot()
        and game.terrain != GameState.new(1, 43, GameState.STANDARD).terrain,
        "Standard regenerates the identical campaign for the same seed and varies terrain across seeds")
    _verify_openings(game, check)
    _verify_setup_and_save(check)
    verify_crown(check, GameState.STANDARD, 2)
    verify_steel(check, GameState.STANDARD, 1)

static func _verify_openings(game: GameState, check: Callable) -> void:
    for faction_id in range(1, Scenario.FACTION_COUNT + 1):
        var home: Vector2i = game.factions[faction_id].capital.tile
        var near := Scenario._region_tile(Scenario.EARLY_HAMLET, Scenario.REGIONS[faction_id - 1])
        # 1,024 movement units cover all map-spanning road routes.
        var costs := Movement.reachable(game.terrain, home, 1024, {})
        var all_reachable := costs.has(game.burial_tile)
        for tile: Vector2i in game.locations:
            all_reachable = all_reachable and costs.has(tile)
        for tile: Vector2i in game.hamlets:
            all_reachable = all_reachable and costs.has(tile)
        for other in range(1, Scenario.FACTION_COUNT + 1):
            if other == faction_id:
                continue
            var capital: Vector2i = game.factions[other].capital.tile
            all_reachable = all_reachable and costs.get(capital, 0) > Movement.allowance({})
        check.call(all_reachable and costs.get(near, 0) == 2 * Movement.UNITS_PER_POINT,
            "Standard seat %d has a matched 2 MP opening hamlet and no first-day rival capital rush" % faction_id)
        var wins := 0
        for battle_seed in range(1, 25):
            var opening := GameState.new(faction_id, battle_seed, GameState.STANDARD)
            if SmallAcceptance._capture_opening_hamlet(opening, home, near):
                wins += 1
        check.call(wins >= 23,
            "Standard seat %d can conquer its nearest hamlet on Day 1 with purchased troops (%d/24)" % [faction_id, wins])

static func _verify_setup_and_save(check: Callable) -> void:
    var game := GameState.new(1, 456)
    var seats := [
        {"color": "Purple", "civilization": "Human"},
        {"color": "Green", "civilization": "Human"},
        {"color": "Blue", "civilization": "Random", "ai_difficulty": GameState.AiDifficulty.NORMAL},
        {"color": "Orange", "civilization": "Human"},
    ]
    check.call(game.reset(2, GameState.STANDARD, seats) and game.faction_label(2) == "Green Kingdom"
        and game.faction_label(1) == "Purple Kingdom" and game.end_turn(2) and game.player == 3 and game.is_computer_turn(),
        "configured Standard starts the chosen faction and advances to the correct AI seat")
    var path := "user://standard-save-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(game, true, path) == OK, "Standard saves a pending computer handoff")
    var restored := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(restored.error == OK and restored.awaiting_handoff and restored.state.snapshot() == game.snapshot(),
        "Standard restores the resolved setup, terrain and pending AI turn")
    check.call(restored.error == OK and ComputerOpponent.play_turn(restored.state)
        and restored.state.player == 4 and restored.state.day == 1 and not restored.state.is_computer_turn(),
        "a resumed Standard computer turn returns control to the next human faction")

static func verify_crown(check: Callable, scenario_id: String, starter: int) -> void:
    var scenario = GameState.SCENARIOS[scenario_id]
    var label := scenario_id.capitalize()
    var game := GameState.new(starter, 23, scenario_id)
    var army := game.selected_army(starter)
    var hero: Dictionary = army.heroes[0]
    army.tile = game.burial_tile
    game._update_scouting(starter)
    for relic: String in scenario.SURFACE_RELICS:
        Artifacts.receive(hero, relic)
    check.call(not game.can_forge_crown(starter, hero.id, Artifacts.SWORD) and game.start_excavation(starter, hero.id),
        "%s surface relics cannot forge before excavating the last relic" % label)
    for _turn in range(scenario.FACTION_COUNT):
        game.end_turn(game.player)
    var other := GameState.Heroes.create(scenario.FACTION_COUNT + 1, "Warden", "Rook")
    army.heroes.append(other)
    check.call(game.exchange_artifact(starter, hero.id, other.id, Artifacts.SWORD)
        and not game.can_forge_crown(starter, hero.id, Artifacts.SHIELD)
        and game.exchange_artifact(starter, other.id, hero.id, Artifacts.SWORD),
        "%s cannot forge with relics split between two heroes" % label)
    army.tile = game.burial_tile + Vector2i.LEFT
    check.call(not game.can_forge_crown(starter, hero.id, Artifacts.SHIELD),
        "%s cannot forge away from the excavated site" % label)
    army.tile = game.burial_tile
    check.call(game.buried_relic_recovered and game.known_forge_tile(starter) == game.burial_tile
        and game.campaign_outcome == GameState.CampaignOutcome.ONGOING
        and game.forge_crown(starter, hero.id, Artifacts.SHIELD) and game.winner == starter
        and game.campaign_outcome == GameState.CampaignOutcome.CROWN,
        "%s crowns the hero after excavation and explicit confirmation at the forge" % label)

static func verify_steel(check: Callable, scenario_id: String, starter: int) -> void:
    var scenario = GameState.SCENARIOS[scenario_id]
    var game := GameState.new(starter, 17, scenario_id)
    var attacker := game.selected_army(starter)
    attacker.heroes[0].attack = 500
    var correct := true
    var remaining: int = scenario.FACTION_COUNT - 1
    for rival in range(1, scenario.FACTION_COUNT + 1):
        if rival == starter:
            continue
        var capital: Dictionary = game.factions[rival].capital
        var defender := game.selected_army(rival)
        defender.troops = {}
        defender.heroes[0].hp = 1
        var approach: Vector2i = capital.tile + game.settlement_gate_facing(capital.tile)
        game.terrain[approach] = Scenario.Terrain.ROAD
        attacker.tile = approach
        attacker.movement_spent = Vector2i(0, 1)
        game._update_scouting(starter)
        var result := game.attack_settlement(starter, capital.tile)
        correct = correct and result.get("captured", false) and result.get("defender_faction") == rival
        remaining -= 1
        if remaining != 0:
            correct = correct and game.campaign_outcome == GameState.CampaignOutcome.ONGOING
    check.call(correct and game.campaign_outcome == GameState.CampaignOutcome.STEEL and game.winner == starter,
        "%s awards Steel only after all %d rival factions are defeated" % [
            scenario_id.capitalize(), scenario.FACTION_COUNT - 1,
        ])
