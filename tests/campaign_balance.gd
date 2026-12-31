extends SceneTree
## Whole campaigns between computer kingdoms: how long they last, who wins, which cities and guarded camps fall and when.
## It uses only rules that exist since 0.28.0, so the same file measures an older version for comparison (#935).
## Run: godot --headless --script res://tests/campaign_balance.gd -- <scenario> <EASY|NORMAL|HARD> <seed> [day cap]

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")
const CAMPS := ["Mercenary Camp", "Forest Encampment"]

class Watched extends Game:
    var sieges := {"open": [0, 0], "walled": [0, 0], "empty": 0}  # attacks and captures of defended cities; undefended ones
    var rival_captures := 0  # cities taken from another kingdom
    var idle := {"day": 0}

    func attack_settlement(actor: int, tile: Vector2i) -> Dictionary:
        var city := settlement_at(tile)
        var kind := "walled" if city.get("buildings", []).has("City Walls") else "open"
        var owner: int = city.get("owner", 0)
        var defended: bool = not city.get("garrison", {}).is_empty() or (owner != 0 and defending_army_id(owner, tile) != 0)
        var result := super(actor, tile)
        if result.is_empty():
            return result
        if defended:
            sieges[kind][0] += 1
            sieges[kind][1] += int(result.get("captured", false))
        else:
            sieges.empty += 1
        if result.get("captured", false):
            rival_captures += int(owner != 0)
            idle.day = day
        return result

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var cap := int(args[3]) if args.size() > 3 else 60
    var game := Watched.new(1, int(args[2]), args[0])
    var difficulty: int = Game.AiDifficulty[args[1]]
    for id: int in game.factions:
        game.ai_difficulties[id] = difficulty
    var camps := {}
    for tile: Vector2i in game.locations:
        if game.locations[tile].get("name", "") in CAMPS and game.locations[tile].get("guarded", false):
            camps[tile] = 0
    var begun := Time.get_ticks_msec()
    var turns := 0
    while game.day <= cap and game.campaign_outcome == Game.CampaignOutcome.ONGOING:
        turns += 1
        if turns > (cap + 1) * game.factions.size() or not AI.play_turn(game):
            printerr("Turn failure ", args, " ", turns)
            quit(1)
            return
        for tile: Vector2i in camps:
            if camps[tile] == 0 and not game.locations.get(tile, {}).get("guarded", false):
                camps[tile] = game.day
    var walled := 0
    for city: Dictionary in game.settlements():
        walled += int(city.buildings.has("City Walls"))
    var alive := game.factions.keys().filter(func(id: int) -> bool: return game._faction_survives(id))
    var days: Array = camps.values().filter(func(day: int) -> bool: return day > 0)
    days.sort()
    print("RESULT ", JSON.stringify({"map": args[0], "difficulty": args[1], "seed": int(args[2]), "day": mini(game.day, cap),
        "outcome": Game.CampaignOutcome.keys()[game.campaign_outcome], "winner": game.winner, "alive": alive.size(), "sieges": game.sieges,
        "from_rivals": game.rival_captures, "last_capture": game.idle.day, "walled_cities": walled, "battles": game.battle_count,
        "camps": camps.size(), "camp_days": days, "ms": Time.get_ticks_msec() - begun}))
    quit()
