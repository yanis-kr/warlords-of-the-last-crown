extends RefCounted

## Previous and Next in City Management (TAD v0.15 9.2, #686).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var instance = await Exchange._campaign(tree)
    var game = instance.state
    var city = instance.settlement_management
    var home: Dictionary = game.factions[1].capital
    instance._open_city_from_map(home.tile)
    await Exchange._settle(tree)
    check.call(not city.previous_city.visible and not city.next_city.visible and not city.info_tier.text.contains("/"), "with one city there are no arrows and no position")
    city.back_button.pressed.emit()

    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    annex.notices_acknowledged = false
    home.buildings = ["Barracks", "Tavern"]
    annex.buildings = ["Barracks"]
    for site: Dictionary in [home, annex]:
        site.production.spearmen = {"days_remaining": 3, "reserve": 5}
        site.occupation_turns = 0
    game.factions[1].gold = 5000
    var order: Array = game.settlement_roster(1, 1)
    check.call(order.size() == 2, "the fixture has two cities")

    await _header(check, tree, instance, home, annex, order)
    await _orders(check, instance, home, annex)
    await _leaving(check, tree, instance, home, annex)
    await _sizes(check, tree, instance, home)
    instance.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _header(check: Callable, tree: SceneTree, instance, home: Dictionary, annex: Dictionary, order: Array) -> void:
    var game = instance.state
    var city = instance.settlement_management
    instance._open_city_from_map(home.tile)
    await Exchange._settle(tree)
    var place := func(site: Dictionary) -> String: return "%d/2" % (order.find(site.tile) + 1)
    check.call(city.previous_city.visible and city.next_city.visible and city.info_tier.text.ends_with(" · " + place.call(home)), "the header shows the position: %s" % city.info_tier.text)
    check.call(city.next_city.accessibility_name == "Next city: " + game.settlement_name(annex)
        and city.previous_city.accessibility_name == "Previous city: " + game.settlement_name(annex), "the arrows say where they lead")
    for tab: int in [city.TAB_CITY, city.TAB_BUILD, city.TAB_RECRUIT]:
        city.tabs.current_tab = tab
        city.next_city.pressed.emit()
        check.call(city.gate == annex.tile and city.tabs.current_tab == tab and city.shell.heading.text == game.settlement_name(annex)
            and city.info_tier.text.ends_with(place.call(annex)), "Next shows the other city on tab %d" % tab)
        city.next_city.pressed.emit()
        check.call(city.gate == home.tile and city.tabs.current_tab == tab, "and wraps around")
        city.previous_city.pressed.emit()
        check.call(city.gate == annex.tile, "Previous wraps around too")
        city.previous_city.pressed.emit()
    check.call(annex.notices_acknowledged, "the news of a city shown this way counts as seen")
    city.tabs.current_tab = city.TAB_TAVERN
    city.next_city.pressed.emit()
    check.call(city.gate == annex.tile and city.tabs.current_tab == city.TAB_CITY and city.scene.visible, "from the Tavern to a city without one: its City tab")
    city.open_building("Market")
    city.next_city.pressed.emit()
    check.call(not city.building_sheet.visible and city.tabs.current_tab == city.TAB_BUILD, "an open building sheet closes")
    city.back_button.pressed.emit()

## An order goes to the city on the screen, however quickly the buttons follow each other.
static func _orders(check: Callable, instance, home: Dictionary, annex: Dictionary) -> void:
    var game = instance.state
    var city = instance.settlement_management
    instance._open_city_from_map(home.tile, city.TAB_RECRUIT)
    city.recruit_tab.rows.spearmen.plus.pressed.emit()
    check.call(not city.recruit_tab.quantities.is_empty(), "a troop is chosen")
    var gold: int = game.factions[1].gold
    var home_before := home.duplicate(true)
    city.next_city.pressed.emit()
    check.call(city.recruit_tab.quantities.is_empty() and city.recruit_tab.recruit_button.disabled and city.recruit_tab.gate == annex.tile, "the choice does not follow to the next city")
    city.recruit_tab.recruit_button.pressed.emit()
    check.call(game.factions[1].gold == gold, "Next and Recruit pressed quickly buy nothing")
    var there: int = annex.garrison.get("spearmen", 0)
    city.recruit_tab.rows.spearmen.plus.pressed.emit()
    city.recruit_tab.recruit_button.pressed.emit()
    check.call(annex.garrison.get("spearmen", 0) == there + 1 and annex.production.spearmen.reserve == 4 and home == home_before
        and game.factions[1].gold < gold, "a purchase goes to the city on the screen only")
    city.lanes.manage_button.pressed.emit()
    check.call(instance.exchange_panel.halves[1].side == annex.tile, "the garrison opened is that of the city on the screen")
    instance.exchange_panel.done_button.pressed.emit()
    city.recruit_tab.rows.spearmen.plus.button_down.emit()
    city.previous_city.pressed.emit()
    check.call(city.recruit_tab._repeat.is_stopped(), "a held + does not count on in the next city")
    city.next_city.pressed.emit()
    city.tabs.current_tab = city.TAB_BUILD
    city.open_building("Market")
    city.building_sheet.opened_at = -100000
    city.building_sheet.action.pressed.emit()
    check.call(annex.get("pending_construction", {}).get("building", "") == "Market" and home == home_before, "so does a building")
    city.back_button.pressed.emit()

static func _leaving(check: Callable, tree: SceneTree, instance, home: Dictionary, annex: Dictionary) -> void:
    var game = instance.state
    var city = instance.settlement_management
    instance._open_city_from_map(home.tile)
    city.next_city.pressed.emit()
    city.back_button.pressed.emit()
    check.call(instance.board_and_controls.visible and instance.map_focus_tile == annex.tile and instance.inspecting_settlement, "on the map the city shown last is selected")
    var army: Dictionary = game.selected_army(1)
    army.tile = home.tile
    instance._focus_hero_from_carousel(game.army_id_at(1, home.tile), army.heroes[0].id)
    instance._open_city_from_map(home.tile)
    city.back_button.pressed.emit()
    check.call(instance.board.selected and instance.map_focus_tile != home.tile, "a look at one city keeps the hero selected")
    # A hero before an unopened chest elsewhere: going back asks for nothing and moves the map to nobody.
    var chest := Vector2i(-1, -1)
    for tile: Vector2i in game.locations:
        if not game.locations[tile].get("chest", {}).is_empty():
            chest = tile
    game.locations[chest].erase("guardians")
    game.locations[chest].guarded = false
    var waiting: int = Exchange._army(game, "Ranger", "Rowan", chest, {"archers": 1})
    check.call(game.actions.status(game, 1, "").blocked != "", "a decision is waiting")
    instance._show_settlement_management(home.tile, false)
    city.next_city.pressed.emit()
    city.back_button.pressed.emit()
    check.call(instance.board_and_controls.visible and game.selected_army(1).tile == home.tile, "Back jumps to no other hero while a decision waits")
    game.factions[1].armies.erase(waiting)
    instance._show_settlement_management(home.tile, true)
    city.next_city.pressed.emit()
    check.call(city.back_button.accessibility_name == "Back to Kingdom", "the way back stays")
    city.back_button.pressed.emit()
    check.call(instance.kingdom_overview.visible and instance.kingdom_overview.targets.get_selected_metadata().tile == annex.tile, "the Kingdom Report shows the city shown last")
    instance._close_kingdom()
    # A city lost while it is on the screen: the arrows lead to those that are left.
    instance._open_city_from_map(annex.tile)
    annex.owner = 2
    city._refresh()
    check.call(city.next_city.visible, "from a lost city there is a way to the next one")
    city.next_city.pressed.emit()
    check.call(city.gate == home.tile and not city.next_city.visible and not city.info_tier.text.contains("/"), "the last city stands alone")
    annex.owner = 1
    city.back_button.pressed.emit()
    await Exchange._settle(tree)

static func _sizes(check: Callable, tree: SceneTree, instance, home: Dictionary) -> void:
    var city = instance.settlement_management
    home.name = "Riverford"
    for occupied: bool in [false, true]:
        home.occupation_turns = 3 if occupied else 0
        await _header_fits(check, tree, instance, home, occupied)

static func _header_fits(check: Callable, tree: SceneTree, instance, home: Dictionary, occupied: bool) -> void:
    var city = instance.settlement_management
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(390, 664), Vector2i(390, 553), Vector2i(430, 932), Vector2i(820, 1180), Vector2i(1180, 820), Vector2i(1280, 720), Vector2i(844, 390)]:
        Exchange._size(tree, size)
        await Exchange._settle(tree)
        instance._open_city_from_map(home.tile)
        await Exchange._settle(tree)
        var points: float = instance.ui_unit
        var page: Rect2 = city.get_global_rect().intersection(instance.get_viewport_rect())
        check.call(city.info_income.accessibility_name.begins_with("No income until Day") == occupied, "%s: the income is said in full" % size)
        var row: Array = [city.back_button, city.previous_city, city.shell.heading, city.next_city, city.info_bar]
        for index in row.size():
            var at: Rect2 = row[index].get_global_rect()
            check.call(page.grow(1).encloses(at), "%s, occupied %s: %s is on the page %s in %s" % [size, occupied, row[index].name, at, page])
            if index > 0:
                check.call(at.position.x >= row[index - 1].get_global_rect().end.x - 0.5, "%s: %s stands clear of its neighbor" % [size, row[index].name])
        for button: Button in [city.back_button, city.previous_city, city.next_city]:
            check.call(minf(button.size.x, button.size.y) >= 43.5 * points, "%s: %s is large enough" % [size, button.name])
        var font: Font = city.shell.heading.get_theme_font("font")
        var wanted := font.get_string_size("Riverford", HORIZONTAL_ALIGNMENT_LEFT, -1, city.shell.heading.get_theme_font_size("font_size")).x
        check.call(city.shell.heading.size.x >= wanted, "%s: a name like Riverford is whole (%.0f of %.0f)" % [size, city.shell.heading.size.x, wanted])
        check.call((city.back_button.text == "Map") == (size.x > 480 and size.y > 500), "%s: the word beside Back needs a large page" % size)
        city.back_button.pressed.emit()
