extends "res://tests/v08_campaign_benchmark.gd"

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var scenario := args[0]
    var difficulty: int = Game.AiDifficulty[args[1]]
    for match_seed in [8901, 9201, 1103]:
        var game := Game.new(1, match_seed, scenario)
        var seats: Array[Dictionary] = []
        for index in game.factions.size():
            var seat := {"color": COLORS[index], "civilization": "Human"}
            if index > 0:
                seat.ai_difficulty = difficulty
            seats.append(seat)
        if not game.reset(1, scenario, seats):
            quit(1)
            return
        var idle := args.size() > 2
        if not idle:
            game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
        var samples := 0
        var empty := 0
        var weak := 0
        var strength := 0
        var advanced := 0
        var field := 0
        var field_empty := 0
        var field_weak := 0
        var taken := 0
        while game.day <= DAY_CAP and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
            var p := game.player
            if not (game.end_turn(p) if idle and p == 1 else AI.play_turn(game)):
                printerr("Turn failed ", game.day, " ", p)
                quit(1)
                return
            if p == 1:
                continue
            for army: Dictionary in game.factions[p].armies.values():
                var used := Game.Movement.leadership_used(army.troops)
                samples += 1
                strength += used
                empty += int(used == 0)
                weak += int(used < 12)
                if game.settlement_at(army.tile).get("owner") != p:
                    field += 1
                    field_empty += int(used == 0)
                    field_weak += int(used < 12)
                advanced += int(army.troops.has("cavalry") or army.troops.has("giant_eagles") or army.troops.has("heavy_shooters"))
            if taken == 0 and game.factions[1].capital.owner != 1:
                taken = game.day
        print(JSON.stringify([scenario, args[1], idle, match_seed, game.day, game.winner,
            Game.CampaignOutcome.keys()[game.campaign_outcome], samples, empty, weak, strength, advanced, taken, game.battle_count,
            field, field_empty, field_weak]))
    quit()
