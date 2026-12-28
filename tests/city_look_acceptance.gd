extends RefCounted

## The city, its building sheet, the tavern, Kingdom and the hero screen wear one look, and so does every control that no
## screen styles itself: the default theme has no painted plate (#854).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Windows = preload("res://tests/small_windows_look_acceptance.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")

static func run(check: Callable, tree: SceneTree, shot := Callable(), sizes := Flow.SIZES) -> void:
    var theme := RealmUi.theme()
    for kind: String in theme.get_stylebox_type_list():
        for style_name: String in theme.get_stylebox_list(kind):
            check.call(theme.get_stylebox(style_name, kind) is StyleBoxFlat, "the default %s of a %s is a flat plate" % [style_name, kind])
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in sizes:
        Exchange._size(tree, window)
        await _walk(check, tree, window, shot)
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var main = await Exchange._campaign(tree)
    var game = main.state
    var army: Dictionary = game.selected_army(1)
    var capital: Dictionary = game.factions[1].capital
    var gate: Vector2i = capital.tile
    army.tile = gate
    Exchange._fill(army, {"spearmen": 12, "archers": 8})
    game.factions[1].gold = 1500
    for building: String in ["Tavern"]:
        if not capital.buildings.has(building):
            capital.buildings.append(building)
    main._refresh()
    var city = main.settlement_management
    var see := func(name: String, part: Node, golds := 1) -> void:
        await Windows._see(check, tree, main, name, part, window, shot, golds)
    for entry: Array in [["city", city.TAB_CITY], ["city-build", city.TAB_BUILD], ["city-recruit", city.TAB_RECRUIT], ["city-tavern", city.TAB_TAVERN]]:
        main._show_settlement_management(gate, false)
        city.open(game, gate, entry[1])
        await Exchange._settle(tree, 8)
        await see.call(entry[0], city, 3)  # the open tab, Choose, and Hire or Recruit
    city.open(game, gate, city.TAB_BUILD)
    for building: String in ["Tavern", "Stables", "City Hall"]:
        city.open_building(building)
        await Exchange._settle(tree, 6)
        await see.call("sheet-" + building.to_lower().replace(" ", "-"), city.building_sheet)
    city.building_sheet.hide()
    city.hide()
    main._open_kingdom()
    await Exchange._settle(tree, 8)
    await see.call("kingdom", main.kingdom_overview)
    main.kingdom_overview.hide()
    main._open_hero()
    await Exchange._settle(tree, 8)
    await see.call("hero", main.troop_panel)
    main.free()
