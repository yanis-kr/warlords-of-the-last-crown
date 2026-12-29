extends SceneTree

const Battle = preload("res://scripts/core/battle.gd")
const Prediction = preload("res://scripts/core/combat_prediction.gd")

func _initialize() -> void:
    var army := {"troops": {"spearmen": 39, "archers": 78, "giant_eagles": 6}, "heroes": []}
    for level: int in [10, 7, 8]:
        army.heroes.append({"id": level, "class": "Ranger" if level == 7 else "Warlord",
            "level": level, "attack": level, "defense": level, "hp": 55})
    for count: int in [1, 3]:
        for lair: bool in [false, true]:
            var enemy := {"troops": {"dragons": count}, "heroes": [], "lair": lair}
            var observed := Prediction.observe(enemy, Prediction.Tier.EXCELLENT)
            assert(Prediction.representative(observed, true).get("lair", false) == lair)
            var weak := {"troops": {"spearmen": 10}, "heroes": []}
            assert(Battle.resolve(weak, enemy, 1).outcome == Battle.Outcome.DEFENDER_WINS)
            var wins := 0
            var troops := 0
            for seed_value in range(100):
                var result := Battle.resolve(army, enemy, seed_value)
                if result.outcome == Battle.Outcome.ATTACKER_WINS:
                    wins += 1
                for number: int in result.attacker.troops.values():
                    troops += number
            assert(wins == (100 if lair or count == 1 else 0))
            if lair:
                assert(troops > (11000 if count == 1 else 6000) and troops < 12300)
            print(count, " lair=", lair, " wins=", wins, " mean survivors=", troops / 100.0)
    quit()
