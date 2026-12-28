extends SceneTree

const Game = preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
    var game := Game.new()
    for role: String in ["Warlord", "Warden", "Ranger"]:
        var reached := [0, 0, 0, 0]
        for roll in 100:
            var hero := Game.Heroes.create(1, role, "Leader")
            Game.Heroes.add_experience(hero, Game.Heroes.experience_for_level(20), roll)
            while not hero.level_options.is_empty():
                var choice: String = "leadership" if "leadership" in hero.level_options else hero.level_options[0]
                Game.Heroes.improve(hero, choice, roll)
                if hero.level in [10, 15, 20]:
                    var capacity := game.leadership({"heroes": [hero]})
                    if capacity >= 3 * Game.Movement.TROOPS.dragons.leadership:
                        reached[[10, 15, 20].find(hero.level)] += 1
                    if hero.level == 20 and capacity >= 4 * Game.Movement.TROOPS.dragons.leadership:
                        reached[3] += 1
        print(role, " can lead 3 at level 10, 15, 20 and 4 at 20: ", reached)
    var sites := Game.SmallScenario.recruitment_site_types()
    for force: Dictionary in [{"spearmen": 30, "archers": 15}, {"cavalry": 20}, {"giant_eagles": 15}, {"cavalry": 25},
            {"cavalry": 60}, {"cavalry": 80}, {"cavalry": 100}, {"dragons": 1}, {"dragons": 3}, {"dragons": 4}]:
        var army := Game.Scenario.create_warlord_army(1, Vector2i.ZERO, force)
        var wins := []
        for troops: Dictionary in [sites[0].guardians, sites[2].guardians, sites[4].guardians,
                {"cavalry": 20}, {"cavalry": 60}, {"cavalry": 100}]:
            var count := 0
            for roll in 100:
                var result := Game.Battle.resolve(army, {"troops": troops, "heroes": []}, roll)
                if result.outcome == Game.Battle.Outcome.ATTACKER_WINS:
                    count += 1
            wins.append(count)
        print(force, " vs camp, nest, lair, 20/60/100 cavalry: ", wins)
    quit()
