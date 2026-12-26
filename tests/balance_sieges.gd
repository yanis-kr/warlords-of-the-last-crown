extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")
const ATTACKERS := [[30, 8], [18, 16], [28, 16], [20, 16, 2], [24, 18]]
const DEFENDERS := [[20, 0], [30, 10], [34, 12], [36, 14], [40, 8], [32, 8, 2], [36, 10], [32, 12]]

func _troops(line: Array) -> Dictionary:
    var troops := {"spearmen": line[0]}
    if line[1] > 0:
        troops.archers = line[1]
    if line.size() > 2:
        troops.cavalry = line[2]
    return troops

func _initialize() -> void:
    for power in [10, 5]:
        for kind: String in Game.Heroes.CLASSES:
            var hero := Game.Heroes.create(1, kind, kind)
            hero.attack = power
            hero.defense = power
            for line in DEFENDERS:
                var results := []
                var defender := {"troops": _troops(line), "heroes": []}
                for opening in ATTACKERS:
                    var troops := _troops(opening)
                    if Game.Movement.leadership_used(troops) > hero.leadership:
                        results.append(-1)
                        continue
                    var attacker := {"troops": troops, "heroes": [hero]}
                    var wins := 0
                    for roll in range(100):
                        var result := Game.Battle.resolve(attacker, defender, roll, 0, true)
                        wins += int(result.outcome == Game.Battle.Outcome.ATTACKER_WINS)
                    results.append(wins)
                print(power, " ", kind, " ", line, " ", results)
    quit()
