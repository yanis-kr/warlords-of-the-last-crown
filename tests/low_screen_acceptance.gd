extends RefCounted

## Low and narrow screens (#862): with the movement dial open no control on the map covers another, a merged army's
## details have a full touch target, a long choice list opens at the chosen row, and words and prices keep to their place.
const GameState = preload("res://scripts/core/game_state.gd")
const Construction = preload("res://scripts/core/construction.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const ALL_FIVE: Array[String] = ["Enter City", "Recruit", "Meet Hero", "Merge", "Collect Loot"]

static func run(check: Callable, tree: SceneTree) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in [Vector2i(844, 390), Vector2i(667, 375), Vector2i(568, 320), Vector2i(390, 844), Vector2i(320, 568)]:
        Exchange._size(tree, window)
        await _crowded(check, tree, window)
        await _city(check, tree, window)
    Exchange._size(tree, Vector2i(844, 390))
    await _long_list(check, tree)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _crowded(check: Callable, tree: SceneTree, window: Vector2i) -> void:
    var main = load("res://scenes/main.tscn").instantiate()
    main.css_window_override = Vector2(window)
    main.campaign_path = "user://low-screen-test.save"
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    await tree.process_frame
    main.start_menu.hide()
    main.board_and_controls.show()
    main.state = GameState.new(1, 42, GameState.LARGE)
    main.board.state = main.state
    var game: GameState = main.state
    var gate: Vector2i = game.factions[1].capital.tile
    game.factions[1].capital.production.spearmen = {"days_remaining": 7, "reserve": 5}
    var army: Dictionary = game.selected_army(1)
    army.tile = gate
    var friend: Dictionary = army.duplicate(true)
    friend.heroes[0].id = 77
    game.factions[1].armies[9] = friend
    var second: Dictionary = army.heroes[0].duplicate(true)
    second.id = 78
    second.name = "Mira"
    army.heroes.append(second)
    game.artifact_bags[gate] = ["iron_helm"]
    game._update_scouting(1)
    main.lists_minimized = false
    main.board.selected = true
    main._refresh()
    main.board.focus_region(gate, true)
    for open: bool in [false, true]:
        main._on_dial_toggled(open)
        main._refresh()
        await Exchange._settle(tree, 6)
        var place: Array = main.place_box.get_children().filter(func(button: Button) -> bool: return button.is_visible_in_tree())
        check.call(place.map(func(button: Button) -> String: return button.text) == ALL_FIVE, "all five place buttons are shown at %s" % window)
        if window.x > window.y:
            _apart(check, main, place, "%s, dial %s" % [window, "open" if open else "closed"])
    if window.x > window.y:
        await _long_words(check, main, tree, window)
    var touch: float = UiStyle.touch_px(main) - 0.5
    var details: Button = main.troop_strip_items.find_child("HeroDetails", true, false)
    if details == null:
        details = main.troop_strip_items.find_child("RibbonDetails", true, false)
    var area := details.get_global_rect()
    var strip: Rect2 = main.troop_strip_scroll.get_global_rect()  # cuts off what stands above or below it
    check.call(area.size.x >= touch and area.size.y >= touch and area.position.y >= strip.position.y and area.end.y <= strip.end.y,
        "a finger fits on the way to a merged army's details at %s: %s" % [window, area])
    details.pressed.emit()
    await tree.process_frame
    check.call(not main.board.is_visible_in_tree() or main.troop_panel.is_visible_in_tree(), "it opens the details at %s" % window)
    main.free()

## A long text makes its column of place buttons wider than the others, as Recruit Dragons does at a Dragon Lair; Map and
## the compass still find room in the empty place of the last row.
static func _long_words(check: Callable, main: Node, tree: SceneTree, window: Vector2i) -> void:
    var buttons: Array = main.place_box.get_children()
    var shown: Array = buttons.map(func(button: Button) -> bool: return button.visible)
    var words: Array = buttons.map(func(button: Button) -> String: return button.text)
    for count: int in range(1, 6):
        for long: int in count:
            var index := 0
            for button: Button in buttons:
                button.visible = index < count
                button.text = "Recruit Dragons" if index == long else "Merge"
                index += 1
            main._sync_dial_dock()
            await Exchange._settle(tree, 2)
            var place: Array = buttons.filter(func(button: Button) -> bool: return button.visible)
            _apart(check, main, place, "%s, %d buttons, the long one is number %d" % [window, count, long + 1])
    for index in buttons.size():
        buttons[index].visible = shown[index]
        buttons[index].text = words[index]
    main._sync_dial_dock()
    await Exchange._settle(tree, 2)

static func _apart(check: Callable, main: Node, place: Array, where: String) -> void:
    var controls: Array = place + [main.dial, main.dial_toggle, main.whole_map_button, main.end_turn_button, main.actions_button,
        main.hero_column, main.city_column, main.minimize_button]
    controls.append_array(main.troop_strip_items.find_children("*", "Button", true, false))
    controls = controls.filter(func(control: Control) -> bool: return control.is_visible_in_tree())
    var screen: Rect2 = main.get_viewport().get_visible_rect()
    for index in controls.size():
        var area: Rect2 = controls[index].get_global_rect()
        check.call(screen.encloses(area), "%s: %s is on the screen %s" % [where, controls[index].name, area])
        for other: Control in controls.slice(index + 1):
            check.call(not area.intersects(other.get_global_rect()), "%s: %s and %s do not cover each other %s %s" % [where, controls[index].name, other.name, area, other.get_global_rect()])

static func _city(check: Callable, tree: SceneTree, window: Vector2i) -> void:
    var main = await Exchange._campaign(tree)
    var city: Dictionary = main.state.factions[1].capital
    main._show_settlement_management(city.tile, true, main.SettlementManagement.TAB_BUILD)
    await Exchange._settle(tree, 6)
    for building: String in Construction.BUILDINGS:
        var card: Control = main.settlement_management.build_tab.cards[building]
        for part: Control in [card.title, card.line, card.footer]:
            check.call(part.get_global_rect().end.x <= card.get_global_rect().end.x - 2.0, "%s: the %s card holds its %s" % [window, building, part.get_class()])
    var sheet: Node = main.settlement_management.find_child("BuildingSheet", true, false)
    for building: String in Construction.BUILDINGS:
        sheet.open(main.state, city, building)
        await tree.process_frame
        await tree.process_frame
        var title: Label = sheet.find_child("BuildingTitle", true, false)
        for word: String in building.split(" "):
            var needed := title.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
            check.call(needed <= title.size.x, "%s: %s fits on one line of the title: %.0f of %.0f" % [window, word, needed, title.size.x])
    main.free()

static func _long_list(check: Callable, tree: SceneTree) -> void:
    var choice := OptionButton.new()
    for number in 11:
        choice.add_item("Choice %d" % number)
    RealmUi.style_button(choice)
    tree.root.add_child(choice)
    for chosen: int in [10, 6, 0]:
        choice.select(chosen)
        choice.show_popup()
        await Exchange._settle(tree, 4)
        var menu := choice.get_popup()
        var scroll: ScrollContainer = _scroll_of(menu)
        var row := scroll.get_v_scroll_bar().max_value / menu.item_count
        var top := scroll.scroll_vertical
        check.call(scroll.get_v_scroll_bar().max_value > scroll.size.y, "eleven rows scroll at 844x390")
        # Godot counts a row as in view when its words are; the empty space around them may be cut off.
        check.call(row * (chosen + 0.33) >= top and row * (chosen + 0.67) <= top + scroll.size.y,
            "the list opens with row %d in view: %d to %d" % [chosen, top, top + scroll.size.y])
        menu.hide()
        await tree.process_frame
    choice.free()

static func _scroll_of(node: Node) -> ScrollContainer:
    for child: Node in node.get_children(true):
        if child is ScrollContainer:
            return child
        var found := _scroll_of(child)
        if found != null:
            return found
    return null
