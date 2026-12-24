extends RefCounted

## Hard rivals keep their armies full and earn more, on every map but Extra Small (#730).
const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

static func run(check: Callable, _tree: SceneTree) -> void:
    for scenario: String in [Game.EXTRA_SMALL, Game.STANDARD]:
        var wide := scenario != Game.EXTRA_SMALL
        var game := Game.new(1, 3, scenario)
        var plain := game.daily_income(1)
        game.ai_difficulties[1] = Game.AiDifficulty.HARD
        var cities := 0
        for city: Dictionary in game.owned_settlements(1):
            cities += Game.Economy.settlement_income(city)
        check.call(game.daily_income(1) - plain == int(cities * (0.75 if wide else 0.25)), "%s: Hard income bonus" % scenario)
        var army: Dictionary = game.selected_army(1)
        var home: Vector2i = game.factions[1].capital.tile
        game.factions[1].capital.garrison = {"spearmen": 40}
        game.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts({"spearmen": 40}, game.factions[1].civilization)
        army.troops = {"spearmen": 4}
        army.troop_origins = Game.TroopRoster.from_counts(army.troops, game.factions[1].civilization)
        army.tile = home + Vector2i(4, 0)
        var goes_home := func() -> bool: return AI._scouted_goals(game).any(func(goal: Dictionary) -> bool: return goal.tile == home)
        check.call(goes_home.call() == wide, "%s: a depleted Hard army %s home for troops" % [scenario, "goes" if wide else "does not go"])
        game.ai_difficulties[1] = Game.AiDifficulty.NORMAL
        check.call(not goes_home.call(), "%s: Normal is unchanged" % scenario)
        game.ai_difficulties[1] = Game.AiDifficulty.HARD
        game.factions[1].capital.garrison = {}
        game.factions[1].gold = 0
        check.call(not goes_home.call(), "%s: an empty city is no reason to return" % scenario)
