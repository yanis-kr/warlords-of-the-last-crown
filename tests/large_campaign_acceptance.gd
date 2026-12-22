extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const SmallAcceptance = preload("res://tests/small_campaign_acceptance.gd")
const StandardAcceptance = preload("res://tests/standard_campaign_acceptance.gd")
const Scenario = GameState.LargeScenario
const Movement = GameState.Movement
const Artifacts = GameState.Artifacts

static func run(check: Callable) -> void:
    var game := GameState.new(1, 42, GameState.LARGE)
    var lesser := 0
    var fragments := 0
    var surface: Array = []
    var camp_types := {}
    var legal := not game.locations.has(game.burial_tile) and not game.hamlets.has(game.burial_tile)
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.has("artifact"):
            if Artifacts.ITEMS[site.artifact].ultimate:
                surface.append(site.artifact)
            else:
                lesser += 1
        if site.has("production"):
            camp_types[site.name] = true
        fragments += int(site.get("fragment", false))
        legal = legal and not game.hamlets.has(tile)
    surface.sort()
    var relics := Scenario.SURFACE_RELICS.duplicate()
    relics.sort()
    check.call(game.map_size == Vector2i(96, 96) and game.terrain.size() == 96 * 96
        and game.factions.size() == 6 and game.hamlets.size() == 24 and game.settlements().size() == 30
        and lesser == 28 and fragments == 4 and camp_types.size() == 5 and surface == relics
        and legal and game.victory_progress(1).total_relics == 7
        and game.faction_hero_limit() == 8 and GameState.ARMY_HERO_LIMIT == 3,
        "Large contains the required map, factions, settlements, all relics and hero limits")
    check.call(game.snapshot() == GameState.new(1, 42, GameState.LARGE).snapshot()
        and game.terrain != GameState.new(1, 43, GameState.LARGE).terrain,
        "Large regenerates the identical campaign for the same seed and varies terrain across seeds")
    _verify_openings(game, check)
    _verify_setup_and_save(check)
    StandardAcceptance.verify_crown(check, GameState.LARGE, 5)
    StandardAcceptance.verify_steel(check, GameState.LARGE, 6)

static func _verify_openings(game: GameState, check: Callable) -> void:
    for faction_id in range(1, Scenario.FACTION_COUNT + 1):
        var home: Vector2i = game.factions[faction_id].capital.tile
        var near := Scenario.region_tile(Scenario.EARLY_HAMLET, Scenario.REGIONS[faction_id - 1])
        var costs := Movement.reachable(game.terrain, home, 1536, {})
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
            "Large seat %d has reachable sites, a 2 MP opening hamlet and no first-day rival rush" % faction_id)
        var wins := 0
        for battle_seed in range(1, 25):
            var opening := GameState.new(faction_id, battle_seed, GameState.LARGE)
            if SmallAcceptance._capture_opening_hamlet(opening, home, near):
                wins += 1
        check.call(wins >= 23, "Large seat %d can conquer its opening hamlet without drawing the garrison (%d/24)" % [
            faction_id, wins,
        ])

static func _verify_setup_and_save(check: Callable) -> void:
    var game := GameState.new(1, 345)
    var settings := [
        {"color": "Blue", "civilization": "Human"},
        {"color": "Orange", "civilization": "Human", "ai_difficulty": GameState.AiDifficulty.EASY},
        {"color": "Purple", "civilization": "Human"},
        {"color": "Green", "civilization": "Random", "ai_difficulty": GameState.AiDifficulty.NORMAL},
        {"color": "Rose", "civilization": "Random"},
        {"color": "Yellow", "civilization": "Human", "ai_difficulty": GameState.AiDifficulty.HARD},
    ]
    check.call(game.reset(5, GameState.LARGE, settings) and game.player == 5 and game.end_turn(5)
        and game.player == 6 and game.is_computer_turn() and game.factions[6].gold == 1000,
        "configured Large starts the fifth human seat and advances to the configured Hard AI seat")
    for faction_id in game.factions:
        for tile: Vector2i in game.terrain:
            game._explored[faction_id][tile] = true
    var path := "user://large-save-%d.save" % Time.get_ticks_usec()
    var saved := CampaignSave.write(game, true, path)
    var length := FileAccess.get_file_as_bytes(path).size()
    check.call(saved == OK and length > 0 and length <= CampaignSave.MAX_BYTES,
        "fully explored Large fits the campaign save limit (%d bytes)" % length)
    var restored := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(restored.error == OK and restored.awaiting_handoff and restored.state.snapshot() == game.snapshot(),
        "Large restores the six resolved factions, fully explored map, and pending turn")
    check.call(restored.error == OK and ComputerOpponent.play_turn(restored.state)
        and restored.state.player == 1 and restored.state.day == 1 and not restored.state.is_computer_turn(),
        "Large resumes the Hard AI seat and advances to the next human in the same day")
