extends RefCounted

## #781: an empty hiring reserve offers nothing, and both kingdoms' banners are equally large on the smallest iPhone.

const GameState = preload("res://scripts/core/game_state.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Menu = preload("res://tests/menu_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    for css: Vector2 in [Vector2(320, 568), Vector2(375, 667), Vector2(390, 844)]:
        var main = await Menu._game(tree, css, GameState.EXTRA_SMALL)
        await _banners(check, tree, main, css)
        main.free()
    var main = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
    await _empty_reserve(check, tree, main)
    main.free()
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _banners(check: Callable, tree: SceneTree, main, css: Vector2) -> void:
    for summary: String in ["", "Day 188 · Normal · Orange Kingdom"]:
        main.start_menu.open_setup(summary)
        await Menu._frames(tree)
        var heights: Array[float] = []
        for color: String in ["Blue", "Orange"]:
            var name: Label = main.start_menu.find_child("Kingdom" + color, true, false).find_child("Color", true, false)
            var points := name.get_theme_font_size("font_size") * UiStyle.canvas_scale(name)
            check.call(name.get_line_count() == 1 and points >= 13.9, "%s Kingdom takes one line at %s (%.1f points)" % [color, css, points])
            heights.append(name.get_parent().get_child(0).size.y)
        check.call(is_equal_approx(heights[0], heights[1]), "both banners are equally large at %s %s" % [css, heights])

static func _empty_reserve(check: Callable, tree: SceneTree, main) -> void:
    var game: GameState = main.state
    var site := {}
    for tile: Vector2i in game.locations:
        if game.locations[tile].get("production", {}).has("dragons"):
            site = game.locations[tile]
            site.guarded = false
            if site.has("guardians"):
                site.guardians.clear()
            game.selected_army(1).tile = tile
            break
    check.call(not site.is_empty(), "the map has a Dragon Lair")
    game.factions[1].gold = 5000
    game.selected_army(1).heroes[0].leadership = 120
    game._update_scouting(1)
    site.production.dragons.reserve = 3
    main._open_neutral_recruitment()
    await Menu._frames(tree)
    var panel = main.recruitment_panel
    check.call(panel.quantity.heading.text == "1 to hire (of 3)" and panel.summary.text.contains("gold total") and not panel.to_army.disabled,
        "a stocked lair offers one of three (%s)" % panel.quantity.heading.text)
    site.production.dragons.reserve = 0
    for most: bool in [false, true]:
        panel.maximum.button_pressed = most
        panel._refresh()
        check.call(panel.quantity.heading.text == "0 to hire (of 0)" and panel.to_army.disabled and not panel.summary.text.contains("total")
            and not panel.summary.text.contains("At most") and panel.restrictions.text == "The recruitment reserve is empty.",
            "an empty reserve offers nothing (%s; %s)" % [panel.quantity.heading.text, panel.summary.text.replace("\n", " | ")])
