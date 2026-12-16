extends SceneTree
## Bounded deterministic campaigns; compare JSON checkpoints across revisions.

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const COLORS := ["Blue", "Orange", "Purple", "Green", "Rose", "Yellow"]
const DAY_CAP := 40

func _initialize() -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.SMALL, Game.SEEDED_SMALL, Game.STANDARD, Game.LARGE]:
        for difficulty: int in [Game.AiDifficulty.EASY, Game.AiDifficulty.NORMAL, Game.AiDifficulty.HARD]:
            var first := _campaign(scenario, 8901, difficulty)
            var repeat := _campaign(scenario, 8901, difficulty)
            if first.is_empty() or first != repeat:
                printerr("Campaign replay mismatch: %s/%d" % [scenario, difficulty])
                quit(1)
                return
            print(JSON.stringify(first))
    quit()

func _campaign(scenario: String, seed_value: int, difficulty: int) -> Dictionary:
    var start := Time.get_ticks_msec()
    var seat_count := 4 if scenario == Game.STANDARD else (6 if scenario == Game.LARGE else 2)
    var seats: Array[Dictionary] = []
    for index in seat_count:
        var seat := {"color": COLORS[index], "civilization": ["Human", "Orc"][index % 2]}
        if index > 0:
            seat.ai_difficulty = difficulty
        seats.append(seat)
    var game := Game.new(1, seed_value)
    if not game.reset(1, scenario, seats) or game.ai_difficulties.has(1):
        printerr("Benchmark setup failed: %s/%d" % [scenario, seed_value])
        return {}
    # The production setup requires a human starter. Only the harness changes
    # the starter to the requested difficulty after opening state is initialized.
    game.ai_difficulties[1] = difficulty
    var checkpoints := {}
    var turns := 0
    var reload_days: Array[int] = []
    var longest_turn_ms := 0
    while game.day <= DAY_CAP and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
        var day := game.day
        if day in [2, 10] and not reload_days.has(day):
            const PATH := "user://v08-campaign-benchmark.save"
            var written := Save.write(game, false, PATH)
            var read := Save.read(PATH)
            DirAccess.remove_absolute(PATH)
            if written != OK or read.error != OK:
                printerr("Save failed: %s/%d" % [scenario, difficulty])
                return {}
            var restored: Game = read.state
            if restored.snapshot() != game.snapshot():
                printerr("Snapshot mismatch: %s/%d" % [scenario, difficulty])
                return {}
            var turn_start := Time.get_ticks_msec()
            var played := AI.play_turn(game)
            longest_turn_ms = maxi(longest_turn_ms, Time.get_ticks_msec() - turn_start)
            if not played or not AI.play_turn(restored) or restored.snapshot() != game.snapshot():
                printerr("Replay mismatch: %s/%d" % [scenario, difficulty])
                return {}
            reload_days.append(day)
            turns += 1
            if game.campaign_outcome != Game.CampaignOutcome.ONGOING:
                checkpoints[day] = _checkpoint(game, seat_count)
            continue
        turns += 1
        var turn_start := Time.get_ticks_msec()
        if turns > DAY_CAP * seat_count or not AI.play_turn(game):
            printerr("Benchmark turn failed: %s/%d day %d seat %d" % [scenario, seed_value, day, game.player])
            return {}
        longest_turn_ms = maxi(longest_turn_ms, Time.get_ticks_msec() - turn_start)
        if (day != game.day and day % 5 == 0) or game.campaign_outcome != Game.CampaignOutcome.ONGOING:
            checkpoints[day] = _checkpoint(game, seat_count)
    if not reload_days.has(2):
        printerr("Campaign ended before save/replay checkpoint: %s/%d" % [scenario, difficulty])
        return {}
    print("Timing %s/%d: %d ms total, %d ms longest turn" % [scenario, difficulty,
        Time.get_ticks_msec() - start, longest_turn_ms])
    return {"map": scenario, "difficulty": difficulty, "seed": seed_value, "checkpoints": checkpoints,
        "starter_opening": "human_setup_then_ai", "replay_days": reload_days,
        "capped": game.campaign_outcome == Game.CampaignOutcome.ONGOING,
        "outcome": Game.CampaignOutcome.keys()[game.campaign_outcome], "winner": game.winner,
        "turns": turns}

func _checkpoint(game: Game, seat_count: int) -> Array:
    var results := []
    var settlements := game.settlements()
    for seat in range(1, seat_count + 1):
        var rival_capitals := 0
        var owned := 0
        for settlement: Dictionary in settlements:
            owned += int(settlement.owner == seat)
        for rival: int in game.factions:
            if rival != seat and game.factions[rival].capital.owner == seat:
                rival_capitals += 1
        var army_strength := 0
        for army: Dictionary in game.factions[seat].armies.values():
            army_strength += Game.Movement.leadership_used(army.troops)
        var fallen := 0
        for marker: Dictionary in game.fallen_heroes.values():
            fallen += int(marker.faction == seat)
        results.append({"heroes": game.active_hero_count(seat), "fallen": fallen, "settlements": owned,
            "rival_capitals": rival_capitals, "alive": game._faction_survives(seat),
            "gold": game.factions[seat].gold, "army_troop_leadership": army_strength})
    return results
