extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")
const Battle = Game.Battle

func _initialize() -> void:
    var forces := []
    for troops: Dictionary in [{"spearmen": 15, "archers": 8}, {"cavalry": 5, "archers": 4},
            {"heavy_shooters": 2, "spearmen": 6}, {"giant_eagles": 5}, {"dragons": 1}]:
        for variant in 3:
            var army := Game.Scenario.create_warlord_army(2 * forces.size() + 1, Vector2i.ZERO, troops)
            var hero: Dictionary = army.heroes.front()
            if variant == 1:
                hero.equipment.weapon = Game.Artifacts.SWORD
            elif variant == 2:
                army.heroes.append(Game.Battle.Heroes.create(hero.id + 1, "Warden", "Guard"))
            forces.append({"army": army, "power": Battle.army_power(army).total})
    var counts := {"close": [0, 0, 0], "clear": [0, 0, 0]}
    for left: Dictionary in forces:
        for right: Dictionary in forces:
            if left.power == right.power:
                continue
            var high: int = maxi(left.power, right.power)
            var low: int = mini(left.power, right.power)
            var bucket: Array = counts.close if high * 10 < low * 11 else counts.clear
            for roll in range(16):
                var result := Battle.resolve(left.army, right.army, roll)
                if result.outcome == Battle.Outcome.MUTUAL_ELIMINATION:
                    bucket[2] += 1
                elif (result.outcome == Battle.Outcome.ATTACKER_WINS) == (left.power > right.power):
                    bucket[0] += 1
                else:
                    bucket[1] += 1
    print(JSON.stringify(counts))
    quit()
