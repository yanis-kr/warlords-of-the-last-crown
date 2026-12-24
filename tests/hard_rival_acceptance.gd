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
        # Groups too small to leave the garrison would send the army home again and again.
        var few := {"cavalry": 7, "giant_eagles": 4, "heavy_shooters": 2}
        game.factions[1].capital.garrison = few
        game.factions[1].capital.garrison_origins = Game.TroopRoster.from_counts(few, game.factions[1].civilization)
        check.call(not goes_home.call(), "%s: nor are troops the army may not take" % scenario)
    _trip(check)

## A whole turn: the army arrives and is fuller, by what the goal promised or more.
static func _trip(check: Callable) -> void:
    var game := Game.new(1, 3, Game.STANDARD)
    game.ai_difficulties[1] = Game.AiDifficulty.HARD
    var army: Dictionary = game.selected_army(1)
    var capital: Dictionary = game.factions[1].capital
    capital.garrison = {"spearmen": 40}
    capital.garrison_origins = Game.TroopRoster.from_counts(capital.garrison, game.factions[1].civilization)
    army.troops = {"spearmen": 4}
    army.troop_origins = Game.TroopRoster.from_counts(army.troops, game.factions[1].civilization)
    for reach in [2, 3]:
        for side: Vector2i in Game.Movement.DIRECTIONS:
            if army.tile == capital.tile and not game._movement_plan(1).route(capital.tile + side * reach).is_empty():
                army.tile = capital.tile + side * reach
    game._update_scouting(1)
    var id: int = game._selected_armies[1]
    var away: bool = army.tile != capital.tile
    var promised := AI._refill_gain(game, army, capital, AI._visible_rivals(game))
    for day in 3:
        if game.player == 1:
            AI.play_turn(game)
        while game.player != 1:
            game.end_turn(game.player)
    var now: int = Game.Movement.leadership_used(game.factions[1].armies[id].troops)
    check.call(away and promised > 0 and now >= 4 * int(Game.Movement.TROOPS.spearmen.leadership) + promised,
        "a depleted army comes home and leaves fuller: %d promised, %d now" % [promised, now])
