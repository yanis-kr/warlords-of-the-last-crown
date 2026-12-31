extends SceneTree
## What City Walls ask of an attacker (#926): the army, as a percentage of the garrison's size, that wins about half of its
## battles. "Flat" is the +5 defense alone, as before 1.0.0. Run: godot --headless --script res://tests/walls_benchmark.gd

const Battle = preload("res://scripts/core/battle.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const MIX := {"spearmen": 80, "archers": 40, "cavalry": 20}
const GARRISONS := {
    "80 Spearmen, 40 Archers, 20 Cavalry": MIX,
    "120 Archers": {"archers": 120},
}
const ROLLS := 60

func _army(troops: Dictionary, share: float, attack: float, defense: float) -> Dictionary:
    var army := {"troops": {}, "heroes": []}
    for troop: String in troops:
        army.troops[troop] = roundi(troops[troop] * share)
    if attack + defense > 0.0:
        var hero := Heroes.create(1, "Ranger", "Leader")
        hero.attack_bonus = attack
        hero.defense_bonus = defense
        army.heroes.append(hero)
    return army

func _wins(attacker: Dictionary, defender: Dictionary, walls: Array) -> int:
    var wins := 0
    for roll in ROLLS:
        wins += int(Battle.resolve(attacker, defender, roll, walls[0], walls[1]).outcome == Battle.Outcome.ATTACKER_WINS)
    return wins

func _needed(troops: Dictionary, garrison: Dictionary, walls: Array, attack: float, defense: float) -> int:
    var low := 10
    var high := 400
    while high - low > 1:
        var middle := (low + high) >> 1
        if _wins(_army(troops, middle / 100.0, attack, defense), garrison, walls) * 2 >= ROLLS:
            high = middle
        else:
            low = middle
    return high

func _initialize() -> void:
    for name: String in GARRISONS:
        var troops: Dictionary = GARRISONS[name]
        var leadership := 0
        for troop: String in troops:
            leadership += troops[troop] * {"spearmen": 1, "archers": 2, "cavalry": 4}[troop]
        var mix := {}  # the ordinary mix, with the leadership of the garrison
        for troop: String in MIX:
            mix[troop] = MIX[troop] * leadership / 240.0
        for attacker: Array in [["same troops", troops], ["mix of the same leadership", mix]]:
            for bonus: Array in [[0.0, 0.0], [0.3, 0.3], [0.6, 0.0]]:
                var row := [_needed(attacker[1], {"troops": troops, "heroes": []}, [0, true], bonus[0], bonus[1]),
                    _needed(attacker[1], {"troops": troops, "heroes": []}, [5, false], bonus[0], bonus[1]),
                    _needed(attacker[1], {"troops": troops, "heroes": []}, [5, true], bonus[0], bonus[1])]
                print("%s | %s | +%d%%/+%d%% | none %d, flat %d, City Walls %d" % [name, attacker[0], bonus[0] * 100, bonus[1] * 100, row[0], row[1], row[2]])
    quit()
