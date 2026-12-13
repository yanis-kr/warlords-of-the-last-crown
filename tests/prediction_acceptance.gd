extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Prediction = Game.CombatPrediction

static func run(check: Callable) -> void:
    _verify_quick_estimates(check)
    var game := Game.new(1, 42)
    var army := game.selected_army(1)
    var enemy := game.selected_army(2)
    var tile: Vector2i = army.tile + Vector2i.RIGHT
    game.terrain[tile] = Game.Movement.Terrain.ROAD
    enemy.tile = tile
    enemy.troops = {"spearmen": 7}
    var hero: Dictionary = army.heroes.front()
    check.call(game.attack_prediction(2, tile).is_empty()
        and game.attack_prediction(1, game.factions[2].capital.tile).is_empty()
        and game.attack_prediction(1, army.tile).is_empty(), "predictions require a visible rival and active seat")
    for tier in range(4):
        hero.scouting = 2 + tier
        game._update_scouting(1)
        var start := Time.get_ticks_usec()
        var forecast := game.attack_prediction(1, tile, 17)
        var elapsed := Time.get_ticks_usec() - start
        print("Prediction tier %d, %d simulations, %d us" % [tier, Prediction.SIMULATIONS, elapsed])
        var budget := OS.get_environment("PREDICTION_BUDGET_US").to_int()
        if budget > 0:
            check.call(elapsed <= budget, "tier %d prediction within %d us" % [tier, budget])
        check.call(forecast.tier == tier and forecast.estimate and forecast.simulations == 200
            and forecast.has("mutual") and forecast.has("defeat") and forecast.hero_survival.has(hero.id)
            and forecast.has("losses_by_type") == (tier >= Prediction.Tier.GOOD)
            and forecast.has("loss_risk") == (tier == Prediction.Tier.POOR)
            and forecast.enemy.heroes[0].has("class") == (tier >= Prediction.Tier.GOOD)
            and forecast.enemy.heroes[0].has("level") == (tier == Prediction.Tier.EXCELLENT),
            "tier %d controls casualty and hero disclosures" % tier)
        var rival: Dictionary = enemy.heroes.front()
        rival.equipment.shield = Game.Artifacts.SHIELD
        rival.defense = 90
        if tier < Prediction.Tier.EXCELLENT:
            enemy.troops = {"archers": 8} if tier == Prediction.Tier.POOR else {"spearmen": 8}
        check.call(game.attack_prediction(1, tile, 17) == forecast,
            "tier %d does not leak hidden equipment, stats or composition within knowledge bands" % tier)
        rival.equipment.clear()
        rival.erase("defense")
        enemy.troops = {"spearmen": 7}
    var exact := game.attack_prediction(1, tile)
    enemy.troops.spearmen += 1
    check.call(exact.enemy.troops.spearmen == [7,7] and game.attack_prediction(1, tile).enemy.troops.spearmen == [8,8],
        "new visible observations refresh an Excellent prediction")
    hero.scouting = 3
    Game.Artifacts.receive(hero, Game.Artifacts.AMULET)
    check.call(Prediction.tier_for(army.heroes) == Prediction.Tier.EXCELLENT,
        "effective scouting includes equipped bonuses")
    var before := game.snapshot()
    var control := Game.new()
    check.call(control.restore_snapshot(before), "the forecast fixture restores")
    var first := game.attack_prediction(1, tile, 17)
    game.attack_prediction(1, tile, 22)
    check.call(game.snapshot() == before and game.attack_prediction(1, tile, 17) == first
        and control.attack_prediction(1, tile, 17) == first, "preview seeds and restoration leave the campaign untouched")
    var result := game.attack_army(1, tile)
    check.call(not result.is_empty() and result == control.attack_army(1, tile)
        and game.snapshot() == control.snapshot(), "previews do not reroll combat or campaign rewards")

    game = Game.new()
    tile = game.selected_army(1).tile + Vector2i.RIGHT
    game.locations[tile] = {"name": "Guard", "guarded": true, "guardians": {"spearmen": 4}, "artifact": Game.Artifacts.SWORD}
    var guard := game.attack_prediction(1, tile)
    game.locations[tile].artifact = Game.Artifacts.RING
    check.call(not guard.is_empty() and game.attack_prediction(1, tile) == guard, "a guarded reward stays private")
    game.locations[tile].join_offer = "paid"
    check.call(game.attack_prediction(1, tile).is_empty(), "nonhostile offers do not produce attack forecasts")
    var capital: Dictionary = game.factions[2].capital
    game.selected_army(1).tile = capital.tile + Vector2i.LEFT
    game._update_scouting(1)
    capital.buildings.append("City Walls")
    check.call(game.attack_prediction(1, capital.tile).wall_defense == 5, "settlement prediction includes walls")

static func _verify_quick_estimates(check: Callable) -> void:
    var labels := []
    var decisions := []
    for size in [1, 5]:
        var game := Game.new()
        game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
        var army := game.selected_army(1)
        var enemy := game.selected_army(2)
        army.troops = {"spearmen": 4}
        enemy.troops = {"spearmen": size}
        enemy.tile = army.tile + Vector2i.RIGHT
        game.terrain[enemy.tile] = Game.Movement.Terrain.ROAD
        if size == 5:
            Game.Artifacts.receive(enemy.heroes[0], Game.Artifacts.ARMOR)
        game._update_scouting(1)
        labels.append(game.attack_estimate(1, enemy.tile))
        decisions.append(preload("res://scripts/core/computer_opponent.gd")._engage_neighbor(game, army.tile))
    check.call(labels[0] != "" and labels[0] == labels[1] and decisions[0] == decisions[1],
        "Basic scouting hides exact quantities and armor from the live hint and AI decision")
