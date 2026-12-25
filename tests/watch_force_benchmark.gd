extends SceneTree
## Watchtower fights across forces (#763): the neutral guard against the armies that come, and flat tower defense in close
## fights of different kinds and sizes. Each row is 500 battles. Run: godot --headless --script tests/watch_force_benchmark.gd

const Battle = preload("res://scripts/core/battle.gd")
const Heroes = preload("res://scripts/core/game_state.gd").Heroes
const TRIALS := 500

func _initialize() -> void:
    var hero := Heroes.create(1, "Warlord", "Aldric")
    print("Neutral guard, defense 1, against an army with a new Warlord")
    print("| Army | Guard | Estimate | Tower taken | Troops lost, median |")
    for army: Dictionary in [{"spearmen": 10}, {"spearmen": 15}, {"spearmen": 20}, {"spearmen": 30}, {"spearmen": 12, "archers": 4},
            {"spearmen": 16, "archers": 8}, {"cavalry": 5}, {"spearmen": 10, "cavalry": 5}, {"giant_eagles": 4}]:
        for archers: int in [0, 6]:
            var guard := {"spearmen": 20 - archers * 2}
            if archers:
                guard.archers = archers
            var force := {"troops": army, "heroes": [hero]}
            var row := _fight(force, {"troops": guard, "heroes": []}, 1)
            print("| %s | %s | %s | %d%% | %d of %d |" % [_name(army), _name(guard), Battle.estimate(force, {"troops": guard, "heroes": []}, 1),
                row.won * 100 / TRIALS, row.lost, _count(army)])
    print("\nEqual forces without heroes: how often the tower holds, by flat defense")
    print("| Both sides | 0 | 1 | 2 | 3 |")
    for army: Dictionary in [{"spearmen": 5}, {"spearmen": 20}, {"archers": 10}, {"spearmen": 8, "archers": 6}, {"cavalry": 5},
            {"giant_eagles": 3}, {"heavy_shooters": 1, "spearmen": 8}, {"dragons": 1}]:
        var cells := []
        for defense in 4:
            cells.append("%d%%" % (_fight({"troops": army, "heroes": []}, {"troops": army, "heroes": []}, defense).held * 100 / TRIALS))
        print("| %s | %s |" % [_name(army), " | ".join(cells)])
    quit()

func _fight(attacker: Dictionary, defender: Dictionary, defense: int) -> Dictionary:
    var won := 0
    var held := 0
    var losses := []
    for seed_value in TRIALS:
        var result := Battle.resolve(attacker, defender, seed_value, defense)
        won += int(result.outcome == Battle.Outcome.ATTACKER_WINS)
        held += int(result.outcome == Battle.Outcome.DEFENDER_WINS)
        losses.append(_count(attacker.troops) - _count(result.attacker.troops))
    losses.sort()
    return {"won": won, "held": held, "lost": losses[TRIALS >> 1]}

func _count(troops: Dictionary) -> int:
    var total := 0
    for unit: String in troops:
        total += troops[unit]
    return total

func _name(troops: Dictionary) -> String:
    return ", ".join(troops.keys().map(func(unit: String) -> String: return "%d %s" % [troops[unit], unit.replace("_", " ")]))
