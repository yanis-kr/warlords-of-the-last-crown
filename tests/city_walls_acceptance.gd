extends RefCounted

## City Walls add 30% attack and 30% defense for the troops inside, besides the flat defense for everyone (#926).
const Game = preload("res://scripts/core/game_state.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")
const Sheet = preload("res://scripts/ui/city_building_sheet.gd")
const Guide = preload("res://scripts/ui/game_guide.gd")
const Opponent = preload("res://scripts/core/computer_opponent.gd")
const Tips = preload("res://scripts/ui/daily_tips.gd")
const WALLS := 5
const MIX := {"spearmen": 80, "archers": 40, "cavalry": 20}

static func run(check: Callable, _tree: SceneTree) -> void:
    _battle(check)
    _one_definition(check)
    _report(check)
    _campaign(check)
    _texts(check)
    _sieges(check)

## A computer rival of every difficulty still takes a walled city when its army is strong enough, and leaves it alone when it is not.
## Easy never attacks another kingdom's defended city, so for it the city is a neutral one.
static func _sieges(check: Callable) -> void:
    for difficulty: int in [Game.AiDifficulty.EASY, Game.AiDifficulty.NORMAL, Game.AiDifficulty.HARD]:
        for strong: bool in [true, false]:
            var game := Game.new(1, 7, Game.SEEDED_SMALL)
            game.ai_difficulties[2] = difficulty
            var city: Dictionary = game.factions[1].capital
            if difficulty == Game.AiDifficulty.EASY:
                city = game.hamlets.values().filter(func(town: Dictionary) -> bool: return town.owner == 0)[0]
            city.buildings.append("City Walls")
            city.garrison = {"spearmen": 30, "archers": 10}
            for id: int in game.factions[1].armies.keys():
                game.factions[1].armies.erase(id)
            game.end_turn(1)
            var army := game.selected_army(2)
            army.heroes[0].command = 120
            army.troops = {"cavalry": 40, "archers": 20} if strong else {"spearmen": 18, "archers": 6}
            for step: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
                if not game.preview_route(2, city.tile + step).is_empty() or game.terrain.get(city.tile + step) == Game.Movement.Terrain.ROAD:
                    army.tile = city.tile + step
            game._update_scouting(2)
            check.call(game.can_attack_settlement(2, city.tile), "City Walls: the fixture stands at the gate")
            Opponent.play_turn(game)
            var taken: bool = game.settlement_at(city.tile).owner == 2
            check.call(taken == strong and (strong or city.garrison == {"spearmen": 30, "archers": 10}), "City Walls: difficulty %d %s" % [difficulty, "takes a walled city with a strong army" if strong else "leaves one alone with an army that is too weak"])

static func _fight(attacker: Dictionary, defender: Dictionary, walls: int, settlement := true) -> Dictionary:
    return Battle.resolve(attacker, defender, 7, walls, settlement, true).rounds[0].details

static func _battle(check: Callable) -> void:
    var garrison := {"troops": MIX.duplicate(), "heroes": []}
    var open := _fight(garrison, garrison, 0)
    var walled := _fight(garrison, garrison, WALLS)
    check.call(open.defender_attack.troop_bonus == 0.0 and is_equal_approx(walled.defender_attack.troop_bonus, 0.3)
        and is_equal_approx(walled.defender_defense.troop_bonus, 0.3), "City Walls: a garrison without a hero has both percentages")
    check.call(is_equal_approx(walled.defender_defense.targets.spearmen.durability_factor, 1.0 + (8 * 1.3 + 5) / 20.0),
        "City Walls: the flat +5 comes on top and is not multiplied")
    check.call(walled.attacker_attack == open.attacker_attack and not walled.attacker_defense.has("wall_bonus"), "City Walls: the attacker has nothing from them")
    var hero := Heroes.create(1, "Warlord", "Isolde")
    hero.attack_bonus = 0.10  # +20% with the class
    var led := {"troops": {"spearmen": 60}, "heroes": [hero]}
    walled = _fight(led, led, WALLS)
    check.call(is_equal_approx(walled.defender_attack.troop_bonus, 0.5) and is_equal_approx(walled.attacker_attack.troop_bonus, 0.2),
        "City Walls: they add to the hero's bonus, +20% gives +50%")
    check.call(walled.defender_attack.hero_attack == Battle.HERO_ATTACK
        and is_equal_approx(walled.defender_attack.effective_attack, 60 * 1.5 + Battle.HERO_ATTACK), "City Walls: the hero's own attack has no percentage")
    var alone := {"troops": {}, "heroes": [hero]}
    walled = _fight(led, alone, WALLS)
    check.call(is_equal_approx(walled.defender_defense.targets[1].durability_factor, 1.0 + (Battle.HERO_DEFENSE + 5) / 20.0),
        "City Walls: the hero's own defense keeps the flat +5 only")
    var tower := _fight(garrison, garrison, Game.Watch.DEFENSE, false)
    check.call(tower.defender_attack.troop_bonus == 0.0 and tower.defender_defense.troop_bonus == 0.0 and tower.defender_defense.wall_defense == Game.Watch.DEFENSE,
        "City Walls: a watchtower keeps its flat defense and no percentage")

## The battle, the forecast's word and the city's defense strength use the same numbers.
static func _one_definition(check: Callable) -> void:
    var units := Battle._combatants({"troops": MIX, "heroes": []})
    var ranks := Battle._ranks(units, WALLS, false, true)
    check.call(is_equal_approx(ranks[0][1], 1.3) and is_equal_approx(ranks[0][2], 10 * (1.0 + (8 * 1.3 + 5) / 20.0)), "City Walls: the estimate counts them")
    var plain := Battle._power(units, WALLS, false, false)
    check.call(Battle._power(units, WALLS, false, true) > plain * 1.3, "City Walls: so does the defense strength")
    # The word agrees with what happens: neither a sure word that fails nor a hopeless one that wins.
    var wrong := []
    for size: float in [0.8, 1.0, 1.1, 1.2, 1.27, 1.35, 1.5, 1.8]:
        var army := {"troops": {}, "heroes": []}
        for troop: String in MIX:
            army.troops[troop] = roundi(MIX[troop] * size)
        var word := Battle.estimate(army, {"troops": MIX, "heroes": []}, WALLS, true)
        var wins := 0
        for roll in 40:
            wins += int(Battle.resolve(army, {"troops": MIX, "heroes": []}, roll, WALLS, true).outcome == Battle.Outcome.ATTACKER_WINS)
        if (word == "Favorable" and wins < 32) or (word == "Risky" and wins > 14) or (size == 1.1 and word != "Risky"):
            wrong.append([size, word, wins])
    check.call(wrong.is_empty(), "City Walls: the forecast's word fits the battles: %s" % [wrong])

static func _report(check: Callable) -> void:
    var hero := Heroes.create(1, "Warden", "Rowan")
    var report := Battle.resolve({"troops": MIX, "heroes": []}, {"troops": MIX, "heroes": [hero]}, 7, WALLS, true, true)
    report.report_initial_heroes = [[], [{"id": 1, "name": "Rowan"}]]
    var own := "\n".join(RoundPanel.source_lines(report, 1, 1, true))
    check.call("City Walls: +30% attack and +30% defense for troops, +5 defense for everyone" in own and "Defense: Rowan, class +10%" in own
        and not "Rowan, class +40%" in own, "City Walls: the report names both percentages with the walls, not with the hero: %s" % own)
    var theirs := "\n".join(RoundPanel.source_lines(report, 1, 1, false))
    check.call("City Walls: +30%" in theirs and not "Rowan" in theirs, "City Walls: the attacker's report names them too, and no hero")
    var empty := Battle.resolve({"troops": MIX, "heroes": []}, {"troops": MIX, "heroes": []}, 7, WALLS, true, true)
    check.call(not "no troop bonus" in "\n".join(RoundPanel.source_lines(empty, 1, 1, true)), "City Walls: a garrison without a hero is not said to have no bonus")
    # Written before the percentages existed.
    for round: Dictionary in report.rounds:
        for part: String in ["defender_attack", "defender_defense"]:
            round.details[part].erase("wall_bonus")
            round.details[part].troop_bonus = 0.0 if part == "defender_attack" else 0.1
    var old := "\n".join(RoundPanel.source_lines(report, 1, 1, true))
    check.call("Fortification: +5 defense for everyone" in old and not "30%" in old, "City Walls: an older report shows what it recorded")

static func _campaign(check: Callable) -> void:
    var game := Game.new(1, 42)
    var city: Dictionary = game.factions[1].capital
    var before: int = game.settlement_defense_strength(1, city.tile, 1).value
    var field: int = game.army_strength(1, 1, 1, "field").value
    city.buildings.append("City Walls")
    var after: int = game.settlement_defense_strength(1, city.tile, 1).value
    check.call(after > before * 1.3 and game.army_strength(1, 1, 1, "field").value == field, "City Walls: the city's strength grows, the army's own does not")
    var copy := Game.new()
    check.call(copy.restore_snapshot(game.snapshot()) and copy.settlement_defense_strength(1, city.tile, 1).value == after,
        "City Walls: those of a saved campaign have the bonus")
    # An attack out of a walled city has none.
    game.locations.clear()
    var army := game.selected_army(1)
    var target := Game.NO_TILE
    for way: Vector2i in Game.Movement.DIRECTIONS:
        if Game.Movement.army_step_cost(game.terrain, army.tile, army.tile + way, army, game._wall_access) > 0:
            target = army.tile + way
    game.locations[target] = {"name": "Neutral Army", "guarded": true, "neutral_encounter": true, "guardians": {"spearmen": 5}}
    game._update_scouting(1)
    var result := game.attack_neutral(1, target)
    check.call(not result.is_empty() and not result.rounds[0].details.attacker_attack.has("wall_bonus"), "City Walls: an army that attacks from the city has no bonus")

static func _texts(check: Callable) -> void:
    var city: Dictionary = Game.new().factions[1].capital
    var facts := "\n".join(Sheet.effects(city, "City Walls"))
    check.call("+30% attack and +30% defense" in facts and "+5 defense" in facts and "+20 garrison room" in facts, "City Walls: the building sheet names every bonus: %s" % facts)
    check.call("+30% attack and +30% defense" in str(Guide.topics()), "City Walls: so does the Game Guide")
    check.call(Tips.general(Game.SMALL).any(func(tip: String) -> bool: return "City Walls" in tip and "+30% attack and +30% defense" in tip), "City Walls: and the daily tip")
