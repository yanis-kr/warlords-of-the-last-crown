extends SceneTree
## Compare the same seeded campaigns on either side of a recruitment change.

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const COLORS := ["Blue", "Orange", "Purple", "Green", "Rose", "Yellow"]
const DAY_CAP := 20

func _initialize() -> void:
    for seat_count: int in [4, 6]:
        for seed_value: int in [8901, 8902, 8903]:
            if not _campaign(seat_count, seed_value):
                quit(1)
                return
    quit()

func _campaign(seat_count: int, seed_value: int) -> bool:
    var start := Time.get_ticks_msec()
    var scenario: String = Game.STANDARD if seat_count == 4 else Game.LARGE
    var seats: Array[Dictionary] = []
    for index in seat_count:
        var seat := {"color": COLORS[index], "civilization": ["Human", "Orc"][index % 2]}
        if index > 0:
            seat.ai_difficulty = Game.AiDifficulty.NORMAL
        seats.append(seat)
    var game := Game.new(1, seed_value)
    if not game.reset(1, scenario, seats) or game.ai_difficulties.has(1):
        printerr("Benchmark setup failed: %s/%d" % [scenario, seed_value])
        return false
    # The production setup requires a human starter. Only the harness changes
    # the starter to Normal once all opening state has been initialized.
    game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    var checkpoints := {}
    var turns := 0
    while game.day <= DAY_CAP and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
        var day := game.day
        turns += 1
        if turns > DAY_CAP * seat_count or not AI.play_turn(game):
            printerr("Benchmark turn failed: %s/%d day %d seat %d" % [scenario, seed_value, day, game.player])
            return false
        if (day != game.day and day % 5 == 0) or game.campaign_outcome != Game.CampaignOutcome.ONGOING:
            checkpoints[day] = _checkpoint(game, seat_count)
    print(JSON.stringify({"map": scenario, "seed": seed_value, "checkpoints": checkpoints,
        "outcome": Game.CampaignOutcome.keys()[game.campaign_outcome], "winner": game.winner,
        "turns": turns, "milliseconds": Time.get_ticks_msec() - start}))
    return true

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
        results.append([game.active_hero_count(seat), owned,
            rival_capitals, game._faction_survives(seat)])
    return results
