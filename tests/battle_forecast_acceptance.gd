extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Prediction = Game.CombatPrediction
const Sites = Game.Scenario
const Settlement = preload("res://scripts/core/settlement.gd")
const Start := Vector2i(10, 8)
const Near := Vector2i(11, 8)
const Far := Vector2i(13, 8)

# #562: one read-only query answers "how would this fight go" for every kind of enemy, from what the player knows.
static func run(check: Callable) -> void:
    _categories(check)
    _power(check)
    _power_orders(check)
    _calibrate_power(check)
    _estimates(check)
    _targets(check)
    _fog(check)
    _threats(check)
    _refreshes(check)
    _read_only(check)
    _leaders(check)

static func _fixture(troops: Dictionary) -> Game:
    var game := Game.new(1, 42)
    game.locations.clear()
    game.factions[1].scouted_landmarks.clear()
    for x in range(4, 20):
        for y in range(4, 13):
            game.terrain[Vector2i(x, y)] = Game.Movement.Terrain.GRASSLAND
    var army := game.selected_army(1)
    army.tile = Start
    army.troops = troops
    army.heroes[0].scouting = 5
    game._update_scouting(1)
    return game

static func _guard(game: Game, tile: Vector2i, troops: Dictionary, extra := {}) -> void:
    var site := {"name": "Guard", "guarded": true, "guardians": troops, "neutral_encounter": true}
    site.merge(extra)
    game.locations[tile] = site
    game._update_scouting(1)

static func _category(game: Game, tile: Vector2i) -> String:
    return game.battle_forecast(1, tile).get("category", "")

static func _categories(check: Callable) -> void:
    var expected := {"trivial": "decisive_victory", "easy": "likely_victory", "moderate": "close_battle",
        "hard": "likely_defeat", "deadly": "crushing_defeat"}
    for difficulty: String in expected:
        check.call(Prediction.category({"tier": Prediction.Tier.BASIC, "difficulty": difficulty}) == expected[difficulty],
            "a %s fight is called %s" % [difficulty, expected[difficulty]])
    check.call(Prediction.category({}) == "unknown"
        and Prediction.category({"tier": Prediction.Tier.POOR, "difficulty": "trivial"}) == "unknown",
        "no prediction, or one from out of scouting range, is Unknown")
    check.call(Prediction.DIFFICULTIES.values().all(func(name: String) -> bool: return Prediction.CATEGORIES.has(name)),
        "every difficulty has a category")

static func _targets(check: Callable) -> void:
    var game := _fixture({"cavalry": 20})
    for tile: Vector2i in [Near, Far]:
        _guard(game, tile, {"spearmen": 1})
        check.call(game.battle_forecast(1, tile) == {"tile": tile, "kind": "neutral", "offer": false,
            "category": "decisive_victory"}, "a hostile neutral army has a forecast from %s" % tile)
        game.locations.erase(tile)
    _guard(game, Far, {"dragons": 40}, {"artifact": Game.Artifacts.SWORD, "neutral_encounter": false})
    check.call(_category(game, Far) == "crushing_defeat", "a guarded site has a forecast")
    _guard(game, Far, {"dragons": 40}, {"join_offer": "paid"})
    check.call(game.battle_forecast(1, Far) == {"tile": Far, "kind": "neutral", "offer": true, "category": "crushing_defeat"}
        and game.attack_prediction(1, Far).is_empty(), "an army that offers to join has a forecast, marked as an offer")
    game.locations.clear()

    game.selected_army(2).tile = Far
    game.selected_army(2).troops = {"spearmen": 1}
    check.call(game.known_army_power(1, Far).is_empty(), "scouting cannot price hidden enemy equipment")
    game._update_scouting(1)
    var field := game.battle_forecast(1, Far)
    check.call(field.kind == "field" and field.category == "decisive_victory"
        and Prediction.category(game.preview_targeted_attack(1, Far).prediction) == field.category,
        "an enemy army has the same forecast as its attack confirmation")
    game.selected_army(2).tile = Vector2i(5, 5)

    var data := game.snapshot()
    data.hamlets[Near] = Settlement.create(Near, "Human", 2, {"spearmen": 40})
    check.call(game.restore_snapshot(data), "a rival hamlet stands next to the hero")
    game._update_scouting(1)
    game.selected_army(1).troops = {"spearmen": 1}
    check.call(game.battle_forecast(1, Near).kind == "settlement" and _category(game, Near) == "crushing_defeat",
        "a defended settlement has a forecast")
    for wall: Vector2i in game.footprint_cells:
        if game.footprint_cells[wall] == Near:
            check.call(game.battle_forecast(1, wall) == game.battle_forecast(1, Near),
                "every known square of a settlement gives the same forecast")
    game.selected_army(1).troops = {"spearmen": 45}
    var open := game.engagement_prediction(1, Near)
    game.settlement_at(Near).buildings.append("City Walls")
    var walled := game.engagement_prediction(1, Near)
    check.call(open.wall_defense == 0 and walled.wall_defense > 0 and open != walled, "walls count in the forecast")
    game.settlement_at(Near).owner = 1
    game._update_scouting(1)
    check.call(game.battle_forecast(1, Near).is_empty() and game.battle_forecast(1, Start).is_empty()
        and game.battle_forecast(1, Vector2i(12, 11)).is_empty() and game.battle_forecast(2, Near).is_empty(),
        "own settlements, own armies, empty land and the waiting side have no forecast")

static func _fog(check: Callable) -> void:
    var game := _fixture({"cavalry": 20})
    _guard(game, Far, {"spearmen": 1})
    game._visible[1].erase(Far)
    check.call(_category(game, Far) == "unknown", "a remembered neutral army is Unknown")
    check.call(game.known_army_power(1, Far).is_empty(), "memory cannot price current guards")
    game.locations[Far].guardians = {"dragons": 40}
    check.call(game.battle_forecast(1, Far) == {"tile": Far, "kind": "neutral", "offer": false, "category": "unknown"},
        "an unseen change stays hidden")
    game.locations.erase(Far)
    check.call(_category(game, Far) == "unknown", "an unseen departure stays hidden")
    game._explored[1].erase(Far)
    game.factions[1].scouted_landmarks.erase(Far)
    _guard_unseen(game, Far)
    check.call(game.battle_forecast(1, Far).is_empty() and game.battle_forecasts(1, Far + Vector2i.LEFT).is_empty(),
        "an enemy nobody has scouted has no forecast and no warning")

    game = _fixture({"cavalry": 20})
    game.selected_army(2).tile = Far
    game._update_scouting(1)
    game._visible[1].erase(Far)
    check.call(game.battle_forecast(1, Far).is_empty(), "a moving army is not remembered")

    game = _fixture({"cavalry": 20})
    game.selected_army(1).heroes[0].scouting = 2
    game.add_scenario_army(1, Sites.create_warlord_army(3, Far + Vector2i.DOWN, {}))
    _guard(game, Far, {"spearmen": 1})
    check.call(game.tile_visibility(1, Far) == Game.Visibility.VISIBLE and _category(game, Far) == "unknown",
        "an army seen only by another hero, beyond this hero's scouting, is Unknown")

static func _guard_unseen(game: Game, tile: Vector2i) -> void:
    game.locations[tile] = {"name": "Hidden", "guarded": true, "guardians": {"dragons": 40}, "neutral_encounter": true}

static func _threats(check: Callable) -> void:
    var game := _fixture({"cavalry": 20})
    var step := Far + Vector2i.LEFT
    _guard(game, Far, {"dragons": 40})
    _guard(game, step + Vector2i(0, 2), {"spearmen": 1})
    _guard(game, step + Vector2i(-1, -1), {"spearmen": 1}, {"join_offer": "paid"})
    var threats := game.battle_forecasts(1, step)
    check.call(threats.size() == 1 and threats[0].tile == Far and threats[0].category == "crushing_defeat",
        "a square next to an enemy names that enemy, but no farther one and no army that would join")
    check.call(game.battle_forecasts(1, Far).map(func(entry: Dictionary) -> Dictionary: return entry) == [game.battle_forecast(1, Far)],
        "a tapped enemy is the only forecast")
    game.selected_army(2).tile = step + Vector2i(1, 1)
    game.selected_army(2).troops = {"spearmen": 1}
    check.call(game.known_army_power(1, step + Vector2i(1, 1)).is_empty(), "scouting cannot price hidden enemy equipment")
    game._update_scouting(1)
    var tiles: Array = game.battle_forecasts(1, step).map(func(forecast: Dictionary) -> Vector2i: return forecast.tile)
    check.call(tiles == [Far, step + Vector2i(1, 1)], "several neighbors are all listed in a fixed order")
    check.call(game.battle_forecasts(1, Vector2i(7, 8)).is_empty(), "a safe square has no warning")
    check.call(game.battle_forecasts(2, step).is_empty(), "the waiting side cannot ask")

static func _same_as_fresh(game: Game, tile: Vector2i) -> bool:
    var fresh := Game.new()
    return fresh.restore_snapshot(game.snapshot()) and fresh.engagement_prediction(1, tile) == game.engagement_prediction(1, tile) \
        and fresh.battle_forecast(1, tile) == game.battle_forecast(1, tile)

static func _refreshes(check: Callable) -> void:
    var game := _fixture({"spearmen": 1})
    _guard(game, Far, {"archers": 12})
    check.call(_category(game, Far) == "crushing_defeat", "a lone spearman has no chance")
    var second := Start + Vector2i.UP
    var strong := Sites.create_warlord_army(3, second, {"cavalry": 40})
    strong.heroes[0].scouting = 5
    strong.heroes[0].leadership = 400
    check.call(game.add_scenario_army(1, strong), "a second, stronger hero stands nearby")
    game._update_scouting(1)
    var weak_id := game.army_id_at(1, Start)
    var strong_id := game.army_id_at(1, second)
    game.select_army(1, strong_id)
    check.call(_category(game, Far) == "decisive_victory" and _same_as_fresh(game, Far), "selecting another hero refreshes the forecast")
    game.select_army(1, weak_id)
    check.call(_category(game, Far) == "crushing_defeat", "and selecting the first one brings it back")

    game.selected_army(1).troops.spearmen = 200
    check.call(_category(game, Far) == "decisive_victory" and _same_as_fresh(game, Far), "new troops refresh the forecast")
    game.selected_army(1).troops.spearmen = 40
    var bare := game.engagement_prediction(1, Far)
    Game.Artifacts.receive(game.selected_army(1).heroes[0], Game.Artifacts.SWORD)
    check.call(game.engagement_prediction(1, Far) != bare and _same_as_fresh(game, Far), "an artifact refreshes the forecast")
    game.locations[Far].guardians = {"spearmen": 1}
    check.call(_category(game, Far) == "decisive_victory" and _same_as_fresh(game, Far), "enemy losses refresh the forecast")
    game.locations[Far].guardians = {"archers": 12}

    check.call(game.merge_with_army(1, strong_id), "the two heroes merge")
    var merged := game.engagement_prediction(1, Far)
    check.call(_same_as_fresh(game, Far) and game.selected_army(1).heroes.size() == 2, "merging refreshes the forecast")
    var leaver: int = game.selected_army(1).heroes[1].id
    check.call(game.split_army(1, leaver, {"spearmen": 1}, game.selected_army(1).tile + Vector2i.UP), "the two heroes split")
    check.call(game.engagement_prediction(1, Far) != merged and _same_as_fresh(game, Far), "splitting refreshes the forecast")

    game = _fixture({"spearmen": 30})
    game.selected_army(1).heroes[0].scouting = 2
    game.add_scenario_army(1, Sites.create_warlord_army(3, Far + Vector2i.DOWN, {}))
    _guard(game, Far, {"spearmen": 1})
    check.call(_category(game, Far) == "unknown" and game.move_direction(1, Vector2i.RIGHT), "the hero walks closer")
    check.call(_same_as_fresh(game, Far), "each step uses the new distance")
    game.selected_army(1).heroes[0].scouting = 5
    check.call(_category(game, Far) == "decisive_victory" and _same_as_fresh(game, Far), "movement into scouting range refreshes the forecast")

    game = _fixture({"spearmen": 30})
    var later := Start + Vector2i(1, 3)
    _guard(game, Near, {"archers": 14})
    _guard(game, later, {"archers": 40})
    var before := game.engagement_prediction(1, later)
    var troops: int = game.selected_army(1).troops.spearmen
    check.call(not game.attack_neutral(1, Near).is_empty() and game.selected_army(1).troops.get("spearmen", 0) < troops,
        "a real battle costs troops")
    check.call(game.engagement_prediction(1, later) != before and _same_as_fresh(game, later), "casualties refresh the forecast")

static func _read_only(check: Callable) -> void:
    var game := _fixture({"cavalry": 6})
    _guard(game, Near, {"archers": 8})
    _guard(game, Start + Vector2i(0, 3), {"spearmen": 4})
    var control := Game.new()
    check.call(control.restore_snapshot(game.snapshot()), "a control campaign exists")
    var before := game.snapshot()
    game.army_power(1, game._selected_armies[1]).clear()
    game.known_army_power(1, Near).clear()
    for x in range(6, 15):
        for y in range(5, 12):
            game.battle_forecast(1, Vector2i(x, y))
            game.battle_forecasts(1, Vector2i(x, y))
    var answer := game.engagement_prediction(1, Near)
    answer.difficulty = "changed"
    check.call(game.engagement_prediction(1, Near).difficulty != "changed", "a caller cannot alter a later answer")
    check.call(game.snapshot() == before and game.battle_count == 0, "asking about every square changes nothing and starts no battle")
    check.call(game.attack_neutral(1, Near) == control.attack_neutral(1, Near) and game.snapshot() == control.snapshot(),
        "the battle afterwards has the same result as without any forecast")

static func _leaders(check: Callable) -> void:
    var order := ["dragons", "heavy_shooters", "giant_eagles", "cavalry", "archers", "spearmen"]
    var group := {}
    for index in range(order.size() - 1, -1, -1):
        group[order[index]] = 1
        check.call(Game.Guardians.leader({"guardians": group}) == order[index],
            "%s lead every lower troop" % order[index])
    group.dragons = 0
    check.call(Game.Guardians.leader({"guardians": group}) == "heavy_shooters", "a fallen troop no longer leads")
    check.call(Game.Guardians.leader({}) == "" and Game.Guardians.leader({"guardians": {"wyverns": 2}}) == "",
        "an empty group or a troop from an old campaign has no leader")

    var game := _fixture({"cavalry": 20})
    _guard(game, Far, {"spearmen": 9, "cavalry": 1})
    _guard(game, Near, {"archers": 3}, {"join_offer": "paid"})
    var seen := game.scouted_landmarks(1)
    check.call(seen[Far].leader == "cavalry" and seen[Near].leader == "archers", "the map knows who leads each visible group")
    game.locations[Far].guardians = {"dragons": 1}
    game._visible[1].erase(Far)
    check.call(game.scouted_landmarks(1)[Far].leader == "cavalry", "a remembered group keeps the leader that was seen")
    var restored := Game.new()
    check.call(restored.restore_snapshot(game.snapshot()) and restored.scouted_landmarks(1).get(Far, {}).has("leader"),
        "the remembered leader is saved")
    var old := game.snapshot()
    for tile: Vector2i in old.factions[1].scouted_landmarks:
        old.factions[1].scouted_landmarks[tile].erase("leader")
    check.call(Game.new().restore_snapshot(old), "a campaign saved before leaders were stored still loads")

static func _power(check: Callable) -> void:
    var game := _fixture({"archers": 10})
    var id: int = game._selected_armies[1]
    var army := game.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    hero["class"] = "Warlord"
    hero.attack_bonus = 0.0
    hero.equipment = {}
    var base := game.army_power(1, id)
    check.call(is_equal_approx(base.by_troop.archers.attack, 44.0), "class affects only ordinary attack")
    hero.equipment.weapon = Game.Battle.Artifacts.SWORD
    var equipped := game.army_power(1, id)
    check.call(equipped.total > base.total and is_equal_approx(equipped.attack - base.attack, 8.0),
        "equipping the Sword adds exactly twenty percent of ordinary attack")
    var second := hero.duplicate(true)
    second.id = 99
    army.heroes.append(second)
    var merged := game.army_power(1, id)
    check.call(merged.heroes.size() == 2 and merged.by_troop == equipped.by_troop and merged.total > equipped.total,
        "merged heroes each fight but only one commands")
    army.heroes.pop_back()
    army.troops.archers = 5
    check.call(game.army_power(1, id).total < equipped.total, "losses immediately reduce power")
    var city: Dictionary = game.factions[1].capital
    city.garrison = {"dragons": 1}
    check.call(game.garrison_power(1, city.tile).total == roundi(sqrt(145.0 * 800.0)), "dragon garrison without walls")
    check.call(game.army_power(2, id).is_empty() and game.garrison_power(1, game.factions[2].capital.tile).is_empty(),
        "no rival breakdown")
    _guard(game, Near, {"archers": 8})
    var exact := game.known_army_power(1, Near)
    check.call(exact.get("exact", false) and exact.low == roundi(sqrt(32.0 * 67.2)), "excellent sees exact neutral power")
    hero.scouting = 3
    var band := game.known_army_power(1, Near)
    game.locations[Near].guardians.archers = 10
    check.call(not band.get("exact", true) and game.known_army_power(1, Near) == band, "same band hides exact strength")
    hero.scouting = 2
    check.call(game.known_army_power(1, Near).is_empty(), "poor scouting hides strength")

static func _calibrate_power(check: Callable) -> void:
    var forces := []
    for troops: Dictionary in [{"spearmen": 24}, {"archers": 14}, {"cavalry": 8}, {"giant_eagles": 6},
            {"heavy_shooters": 3}, {"dragons": 1}, {"spearmen": 10, "archers": 7}, {"cavalry": 3, "archers": 6}]:
        forces.append({"troops": troops, "heroes": []})
    var wins := 0
    var fights := 0
    for left: Dictionary in forces:
        for right: Dictionary in forces:
            if Game.Battle.army_power(left).total <= Game.Battle.army_power(right).total:
                continue
            for seed_index in range(16):
                var result := Game.Battle.resolve(left, right, seed_index)
                fights += 1
                if result.outcome == Game.Battle.Outcome.ATTACKER_WINS:
                    wins += 1
    print("Higher Army Power won %d/%d field battles" % [wins, fights])
    check.call(wins * 2 > fights, "higher field strength wins a majority across troop compositions")

## The computer kingdoms' one word for a fight has to match how such fights end (#795): armies of a few strong units lose their
## attack early, which total strength does not show.
static func _estimates(check: Callable) -> void:
    var warlord := Game.Heroes.create(1, "Warlord", "Aldric")
    var armies := []
    for troops: Dictionary in [{"spearmen": 10}, {"spearmen": 24}, {"archers": 10}, {"cavalry": 5}, {"giant_eagles": 4}, {"heavy_shooters": 2},
            {"dragons": 1}, {"spearmen": 8, "archers": 6}, {"spearmen": 10, "cavalry": 5}, {"cavalry": 3, "archers": 6}]:
        armies.append({"troops": troops, "heroes": []})
        armies.append({"troops": troops, "heroes": [warlord]})
    var least := {"Favorable": 100, "Even": 100, "Risky": 100}
    var most := {"Favorable": 0, "Even": 0, "Risky": 0}
    var seen := {"Favorable": 0, "Even": 0, "Risky": 0}
    for left: Dictionary in armies:
        for right: Dictionary in armies:
            for walls: int in [0, 3]:
                var word := Game.Battle.estimate(left, right, walls)
                var wins := 0
                for seed_index in 20:
                    wins += int(Game.Battle.resolve(left, right, seed_index, walls).outcome == Game.Battle.Outcome.ATTACKER_WINS)
                seen[word] += 1
                least[word] = mini(least[word], wins * 5)
                most[word] = maxi(most[word], wins * 5)
    print("Estimates %s, fights won from %s to %s percent" % [seen, least, most])
    check.call(seen.values().min() > 0 and least.Favorable >= 75, "a Favorable fight is won at least three times in four")
    check.call(most.Risky <= 25, "a Risky fight is lost at least three times in four")
    var guard := {"troops": {"spearmen": 8, "archers": 6}, "heroes": []}
    # One full batch still risks defeat. An additional rider now changes the forecast.
    for count in [4, 5]:
        var riders := {"troops": {"cavalry": count}, "heroes": [warlord]}
        var wins := 0
        for roll in 128:
            wins += int(Game.Battle.resolve(riders, guard, roll, 1).outcome == Game.Battle.Outcome.ATTACKER_WINS)
        var favorable := Game.Battle.estimate(riders, guard, 1) == "Favorable"
        check.call(favorable == (count == 5) and (wins >= 96 if favorable else wins < 96),
            "%d Cavalry versus tower guards: favorable=%s, %d/128 wins" % [count, favorable, wins])
    check.call(Game.Battle.estimate({"troops": {}, "heroes": [warlord]}, {"troops": {}, "heroes": []}) == "Undefended",
        "an empty garrison is undefended")

static func _power_orders(check: Callable) -> void:
    var game := Game.new(1, 42)
    var gate: Vector2i = game.factions[1].capital.tile
    var id: int = game.army_roster(1, 1).front()
    var before := game.army_power(1, id)
    check.call(game.recruit_troops(1, gate, "spearmen", 2, true) and game.army_power(1, id).total > before.total,
        "actual recruitment increases field power")
    var stationed := game.garrison_power(1, gate)
    var batches := {"spearmen": {"Human": 2}}
    var deposit := game.preview_garrison_transfer(1, id, gate, false, batches)
    check.call(game.transfer_garrison(1, id, gate, false, batches, deposit).success
        and game.army_power(1, id) == before and game.garrison_power(1, gate).total > stationed.total,
        "deposit restores original field score and increases stationed power")
    var hero: Dictionary = game.selected_army(1).heroes.front()
    Game.Heroes.add_experience(hero, Game.Heroes.experience_for_level(2), game.match_seed)
    check.call(game.army_power(1, id) == before, "unspent XP grants no combat stats")
    var choice: String = hero.level_options.front()
    var expected: float = before.attack_detail.troop_bonus + (0.05 if choice == "attack_bonus" else 0.0)
    check.call(game.level_up_hero(1, hero.id, 2, choice)
        and is_equal_approx(game.army_power(1, id).attack_detail.troop_bonus, expected),
        "level choice applies only the selected benefit")
    hero.level = 10
    var general := game.army_power(1, id)
    hero.level = 15
    var marshal := game.army_power(1, id)
    check.call(is_equal_approx(general.attack_detail.troop_bonus, expected + 0.25)
        and is_equal_approx(marshal.attack_detail.troop_bonus, expected + 0.45), "field ranks count once and the siege part of a rank stays situational")
