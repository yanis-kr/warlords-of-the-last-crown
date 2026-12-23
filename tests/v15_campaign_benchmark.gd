extends "res://tests/v08_campaign_benchmark.gd"

# One process per layout. Print each finished case immediately for checkpointing.
class AuditGame extends Game:
    var rejected := {}
    var commands := {}

    func record(kind: String, success: bool) -> void:
        commands[kind] = commands.get(kind, 0) + 1
        if not success:
            rejected[kind] = rejected.get(kind, 0) + 1

    func recruit_troops(actor: int, tile: Vector2i, troop: String, quantity: int, into_army: bool) -> bool:
        var ok := super(actor, tile, troop, quantity, into_army)
        record(troop, ok)
        return ok

    func recruit_hero(actor: int, tile: Vector2i, candidate: int) -> bool:
        var ok := super(actor, tile, candidate)
        record("hire", ok)
        return ok

    func start_construction(actor: int, tile: Vector2i, building: String) -> bool:
        var ok := super(actor, tile, building)
        record("build", ok)
        return ok

    func attack_army(actor: int, tile: Vector2i) -> Dictionary:
        var result := super(actor, tile)
        record("field", not result.is_empty())
        return result

    func attack_settlement(actor: int, tile: Vector2i) -> Dictionary:
        var result := super(actor, tile)
        record("siege", not result.is_empty())
        return result

    func attack_neutral(actor: int, tile: Vector2i) -> Dictionary:
        var result := super(actor, tile)
        record("neutral", not result.is_empty())
        return result

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() not in [1, 2] or (args.size() == 2 and args[1] not in Game.AiDifficulty.keys()) or not Game.SCENARIOS.has(args[0]) or args[0] == Game.TUTORIAL:
        printerr("Supply a scenario ID and optional difficulty after --")
        quit(1)
        return
    var scenario := args[0]
    for seed_value in [8901, 9201]:
        for difficulty: int in Game.AiDifficulty.values():
            if args.size() == 2 and Game.AiDifficulty.keys()[difficulty] != args[1]:
                continue
            var game := AuditGame.new(1, seed_value, scenario)
            var seats: Array[Dictionary] = []
            for index in game.factions.size():
                var seat := {"color": COLORS[index], "civilization": "Human"}
                if index > 0:
                    seat.ai_difficulty = difficulty
                seats.append(seat)
            if not game.reset(1, scenario, seats):
                printerr("Invalid campaign setup")
                quit(1)
                return
            game.ai_difficulties[1] = difficulty
            var turns := 0
            var checkpoints := {}
            while game.day <= DAY_CAP and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
                var day := game.day
                turns += 1
                if turns > DAY_CAP * seats.size() or not AI.play_turn(game):
                    printerr("Turn failure %s %d %d %d" % [scenario, seed_value, difficulty, turns])
                    quit(1)
                    return
                if day != game.day and day % 10 == 0:
                    checkpoints[day] = _checkpoint(game, seats.size())
            print(JSON.stringify({"map": scenario, "seed": seed_value, "difficulty": difficulty,
                "turns": turns, "day": mini(game.day, DAY_CAP), "winner": game.winner,
                "outcome": Game.CampaignOutcome.keys()[game.campaign_outcome], "battles": game.battle_count,
                "commands": game.commands, "rejected": game.rejected, "checkpoints": checkpoints,
                "end": _checkpoint(game, seats.size())}))
    quit()
