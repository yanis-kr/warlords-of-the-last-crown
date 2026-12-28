extends RefCounted

## The controls on the map, the world map window and the lesson card wear the look of the management screens (#853).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Windows = preload("res://tests/small_windows_look_acceptance.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const Guided = preload("res://tests/guided_ui_acceptance.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

static func run(check: Callable, tree: SceneTree, shot := Callable(), sizes := Flow.SIZES) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in sizes:
        Exchange._size(tree, window)
        await _walk(check, tree, window, shot)
        await Guided._with_game(tree, Vector2(window), _lesson.bind(check, tree, window, shot))
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var main = await Exchange._campaign(tree)
    var game = main.state
    var see := func(name: String, part: Node, picture := true) -> void:
        await Windows._see(check, tree, main, name, part, window, shot if picture else Callable())
    var army: Dictionary = game.selected_army(1)
    var gate: Vector2i = game.factions[1].capital.tile
    army.tile = gate
    Exchange._fill(army, {"spearmen": 12, "archers": 8, "cavalry": 4})
    Exchange._army(game, "Warden", "Mira", gate, {"spearmen": 2})
    main.board.selected = true
    main._set_lists_minimized(false)
    main._refresh()
    await Exchange._settle(tree, 8)
    await see.call("map-hero", main.board_and_controls)
    await see.call("map-top-bar", main.top_bar, false)
    main._on_dial_toggled(true)
    await see.call("map-dial", main.board_and_controls)
    var open: Array = main.direction_buttons.values().filter(func(key: Button) -> bool:
        return not key.disabled and key != main.direction_buttons[Vector2i.ZERO])
    check.call(not open.is_empty() and open.all(func(key: Button) -> bool: return key.get_theme_stylebox("normal").border_color == RealmUi.GOLD),
        "a step that can be taken has a gold edge at %s" % window)
    main._on_dial_toggled(false)
    main._focus_settlement_from_carousel(gate)
    await see.call("map-city", main.board_and_controls)
    main._set_lists_minimized(true)
    await see.call("map-small-lists", main.board_and_controls)
    main._set_lists_minimized(false)
    main._show_settlement_management(gate, false)
    main._open_world_map()
    await see.call("world-map", main.world_window)
    main.world_window.hide()
    var choice := OptionButton.new()
    for word: String in ["Slow", "Normal", "Fast"]:
        choice.add_item(word)
    RealmUi.style_button(choice)
    main.add_child(choice)
    choice.show_popup()
    await tree.process_frame
    var menu := choice.get_popup()
    check.call(menu.size.y >= menu.item_count * (UiStyle.touch_px(main) - 1.0), "a finger fits on every row of an open list at %s: %s" % [window, menu.size])
    menu.hide()
    main.free()

static func _lesson(main: Node, check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    await Guided._settle(main, tree)
    await Windows._see(check, tree, main, "lesson", main.guided_bar, window, shot)
