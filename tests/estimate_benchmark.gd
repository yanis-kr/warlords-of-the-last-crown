extends SceneTree
## Two computer kingdoms on one map, one judging fights with the estimate from before #795 and one with the present one.
## Run: godot --headless --script tests/estimate_benchmark.gd -- <scenario> <difficulty 0-2> <seed> <day cap> <seat with the old estimate, 0 for none>

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

class Rivals extends Game:
    var old_seat := 0
    var fights := {1: [0, 0], 2: [0, 0]}  # attacks made, attacks won
    var rejected := 0
    var hired := {1: 0, 2: 0}  # leadership of troops hired at camps and lairs

    func observed_estimate(acting_player: int, tile: Vector2i) -> String:
        if player != old_seat:
            return super(acting_player, tile)
        var target := _observed_defense(acting_player, tile, true)
        if target.is_empty():
            return ""
        var attack: float = Battle._power(Battle._combatants(selected_army(player)), 0, target.settlement, false)
        var defense: float = Battle._power(Battle._combatants(CombatPrediction.representative(target.known, target.ground)), target.walls, false, target.settlement)
        if defense == 0.0:
            return "Undefended"
        return "Favorable" if attack >= defense * 1.25 else "Risky" if defense >= attack * 1.25 else "Even"

    func _tally(actor: int, result: Dictionary) -> Dictionary:
        rejected += int(result.is_empty())
        if not result.is_empty() and not result.get("rounds", []).is_empty():
            fights[actor][0] += 1
            fights[actor][1] += int(result.outcome == Battle.Outcome.ATTACKER_WINS)
        return result

    func recruit_troops(actor: int, tile: Vector2i, troop: String, quantity: int, into_army: bool) -> bool:
        var done := super(actor, tile, troop, quantity, into_army)
        if done and settlement_at(tile).is_empty():
            hired[actor] += quantity * Movement.TROOPS[troop].leadership
        return done

    func attack_army(actor: int, tile: Vector2i) -> Dictionary:
        return _tally(actor, super(actor, tile))

    func attack_settlement(actor: int, tile: Vector2i) -> Dictionary:
        return _tally(actor, super(actor, tile))

    func attack_neutral(actor: int, tile: Vector2i) -> Dictionary:
        return _tally(actor, super(actor, tile))

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var game := Rivals.new(1, int(args[2]), args[0])
    game.old_seat = int(args[4])
    game.ai_difficulties = {1: int(args[1]), 2: int(args[1])}
    var turns := 0
    var slowest := 0
    var begun := Time.get_ticks_msec()
    while game.day <= int(args[3]) and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
        var from := Time.get_ticks_msec()
        if turns > int(args[3]) * 2 + 2 or not AI.play_turn(game):
            printerr("Turn failure")
            quit(1)
            return
        slowest = maxi(slowest, Time.get_ticks_msec() - from)
        turns += 1
    var strength := {1: 0, 2: 0}
    for actor: int in strength:
        for army: Dictionary in game.factions[actor].armies.values():
            strength[actor] += Game.Battle.army_power(army).total
    print(JSON.stringify({"map": args[0], "difficulty": int(args[1]), "seed": int(args[2]), "old_seat": game.old_seat, "day": game.day, "winner": game.winner,
        "fights": game.fights, "strength": strength, "hired": game.hired, "rejected": game.rejected, "slowest_ms": slowest, "mean_ms": (Time.get_ticks_msec() - begun) / maxi(turns, 1)}))
    quit()
