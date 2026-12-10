extends SceneTree

const GameState = preload("res://scripts/core/game_state.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        printerr("FAIL: ", message)

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    _test_turn_order(1)
    _test_turn_order(2)
    _test_main_scene()
    quit(1 if failures else 0)

func _check_opening(game) -> void:
    check(game.map_size == Vector2i(24, 24), "Extra Small is 24 × 24")
    check(game.factions.size() == 2 and game.factions.has(1) and game.factions.has(2),
        "scenario starts with exactly two player factions")
    var human: Dictionary = game.factions[1]
    var orc: Dictionary = game.factions[2]
    check(human.civilization == "Human" and orc.civilization == "Orc",
        "scenario has Human and Orc capitals")
    check(human.capital.tile != orc.capital.tile, "capital positions are distinct")
    for faction: Dictionary in [human, orc]:
        var capital: Dictionary = faction.capital
        var hero: Dictionary = faction.hero
        var bounds := Rect2i(Vector2i.ZERO, game.map_size)
        check(bounds.has_point(capital.tile) and hero.tile == capital.tile,
            "%s hero starts at its capital on the map" % faction.civilization)
        check(hero.class == "Warlord" and hero.level == 1,
            "%s starts with a level-1 Warlord" % faction.civilization)
        check(hero.army == {"spearmen": 8, "archers": 8} and faction.gold == 400,
            "%s opening army and gold" % faction.civilization)
        check(capital.buildings == ["Tavern", "Barracks"] and capital.garrison == {"spearmen": 10},
            "%s opening capital and garrison" % faction.civilization)
        check(capital.barracks == {"spearmen_reserve": 12, "days_remaining": 5},
            "%s opening Barracks reserve and countdown" % faction.civilization)

func _test_turn_order(first: int) -> void:
    var game = GameState.new(first)
    var other := 3 - first
    check(game.player == first and game.day == 1, "starts on Day 1 with Player %d" % first)
    _check_opening(game)
    var opening: Dictionary = game.factions.duplicate(true)
    check(not game.end_turn(other), "inactive player cannot end the first turn")
    check(game.player == first and game.day == 1, "rejected command leaves turn intact")
    check(game.end_turn(first), "starting player can end the turn")
    check(game.player == other and game.day == 1, "other player takes a turn on Day 1")
    check(game.factions == opening, "Day 1 handoff grants no additional income or production")
    check(not game.end_turn(first), "previous player cannot end the next turn")
    check(game.end_turn(other), "other player can end the turn")
    check(game.player == first and game.day == 2, "Day 2 starts after both players act")
    for i in range(6):
        game.end_turn(game.player)
    check(game.player == first and game.day == 5, "turn order repeats over multiple days")
    game.factions[first].capital.barracks.spearmen_reserve = 0
    check(game.factions[other].capital.barracks.spearmen_reserve == 12,
        "players do not share mutable reserve data")
    game.reset(first)
    check(game.player == first and game.day == 1 and game.factions == opening,
        "reset recreates the opening state and chosen starter")

func _test_main_scene() -> void:
    var scene = load("res://scenes/main.tscn")
    check(scene is PackedScene, "main scene loads")
    if not scene is PackedScene:
        return
    var instance = scene.instantiate()
    root.add_child(instance)
    var end_button: Button = instance.find_child("EndTurn", true, false)
    var reset_button: Button = instance.find_child("ResetGame", true, false)
    check(instance.player_label.text == "Player 1 · Human" and instance.day_label.text == "Day 1",
        "UI starts with the Human faction on Day 1")
    instance.first_player_option.select(1)
    reset_button.pressed.emit()
    check(instance.player_label.text == "Player 2 · Orc" and instance.day_label.text == "Day 1",
        "UI can start the Orc faction first on reset")
    end_button.pressed.emit()
    check(instance.player_label.text == "Player 1 · Human" and instance.day_label.text == "Day 1",
        "UI hands off to the Human faction")
    end_button.pressed.emit()
    check(instance.player_label.text == "Player 2 · Orc" and instance.day_label.text == "Day 2",
        "UI shows the next day with the Orc faction first")
    instance.free()
