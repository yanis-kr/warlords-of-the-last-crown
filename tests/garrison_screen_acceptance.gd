extends RefCounted

## The garrison on the exchange screen (#661), from the city and from the hero screen, on real input.
const Movement = preload("res://scripts/core/movement.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Items = preload("res://tests/hero_items_acceptance.gd")
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")

static func _garrison(city: Dictionary, troops: Dictionary, origins := {}) -> void:
    city.garrison = troops.duplicate()
    city.garrison_origins = origins.duplicate(true)
    city.garrison_fatigue = {}
    for troop: String in troops:
        if not origins.has(troop):
            city.garrison_origins[troop] = {"Human": troops[troop]}

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var instance = await Exchange._campaign(tree)
    var game = instance.state
    var city: Dictionary = game.factions[game.player].capital
    var gate: Vector2i = city.tile
    var army: Dictionary = game.selected_army(game.player)
    army.tile = gate
    army.movement_spent = Vector2i(0, 1)
    Exchange._fill(army, {"cavalry": 2})
    army.heroes[0].backpack.assign(["guard_shield"])
    city.garrison_capacity = 30
    _garrison(city, {"spearmen": 10})
    var id: int = game.army_id_at(game.player, gate)
    var panel = instance.exchange_panel
    var management = instance.settlement_management
    instance._show_settlement_management(gate, false)
    await Exchange._settle(tree)
    # From the city: a tapped stack is chosen already, and nothing has happened yet.
    var before: Dictionary = game.snapshot()
    await Items._tap(tree, management.strip.tiles.get_child(0))
    check.call(panel.visible and not management.visible and panel.halves[0].side == id and panel.halves[1].is_garrison()
        and panel.chosen.get("troop") == "spearmen" and panel.shell.heading.text == "Garrison" and game.snapshot() == before,
        "a tapped garrison stack opens the garrison beside the visiting army, chosen, and spends nothing")
    var other = panel.halves[1]
    check.call(other.troops.get_child_count() == 6 and other.leadership.text == "Room 10 / 30"
        and not other.slots.is_visible_in_tree() and not other.backpack.is_visible_in_tree() and not other.movement.is_visible_in_tree(),
        "the garrison shows six places and its capacity, and no equipment")
    var now: Dictionary = game.exchange_quote(game.player, gate, id, "spearmen", 10)
    check.call(panel.message.text.begins_with("10 Spearmen · each takes %d leadership · Attack " % Movement.TROOPS.spearmen.leadership), "a chosen stack shows its values: %s" % panel.message.text)
    check.call(now.movement_left < now.movement_now and panel.halves[0].movement.text.contains("then"),
        "slower troops show the movement the army would have left")
    await Items._tap(tree, panel.halves[0].troops.get_child(1))
    check.call(army.troops == {"cavalry": 2, "spearmen": 10} and city.garrison.is_empty() and panel.message.text.contains("went to"),
        "a green place takes the whole stack")
    # Back by drag, with their origins; the city takes no more than its capacity.
    army.troop_origins.spearmen = {"Human": 4, "Neutral": 6}
    panel.refresh()
    await Items._drag(tree, Exchange._source(panel.halves[0], "troop", "spearmen"), other, 0.0)
    check.call(city.garrison == {"spearmen": 10} and game.garrison_origins(city).spearmen == {"Human": 4, "Neutral": 6}
        and panel.message.text == "10 Spearmen went to the garrison.", "dragged back, the troops keep their origin: %s" % panel.message.text)
    Exchange._fill(army, {"spearmen": 30})
    panel.refresh()
    await Items._drag(tree, Exchange._source(panel.halves[0], "troop", "spearmen"), other, 0.0)
    check.call(city.garrison.spearmen == 30 and army.troops.spearmen == 10 and panel.message.text.contains("20 Spearmen went")
        and panel.message.text.contains("10 stayed: The garrison needs 10 more room"), "a full garrison says why the rest stayed: %s" % panel.message.text)
    # Divide asks how many here too.
    var listed: Array[Button] = [panel.divide_button]
    instance.semantic_controls = listed
    instance._activate_semantic_control([0])
    check.call(panel.divide_button.button_pressed, "Divide switches on from the list for assistive tools too")
    await Items._drag(tree, Exchange._source(other, "troop", "spearmen"), panel.halves[0], 0.0)
    check.call(panel.division.visible and city.garrison.spearmen == 30, "Divide asks before troops leave the garrison")
    panel.division_quantity.value = 3
    panel.division.get_ok_button().pressed.emit()
    await Exchange._settle(tree)
    check.call(city.garrison.spearmen == 27 and army.troops.spearmen == 13, "and moves the chosen number")
    # What the hero carries can still be put on, but not given to a garrison.
    await Items._tap(tree, Exchange._source(panel.halves[0], "id", "guard_shield"))
    check.call(not other.zones[["troops", null]].get_node("mark").visible, "a garrison takes no artifact")
    await Items._drag(tree, Exchange._source(panel.halves[0], "id", "guard_shield"), other, 0.0)
    check.call(army.heroes[0].backpack == ["guard_shield"], "one dropped there stays in the backpack")
    check.call(panel.message.text == "Only a hero can carry artifacts.", "and the line says why: %s" % panel.message.text)
    # The engine refuses an offer that has gone stale.
    var batches := {"spearmen": {"Human": 1}}
    var offer: Dictionary = game.preview_garrison_transfer(game.player, id, gate, false, batches)
    city.garrison.spearmen -= 1
    city.garrison_origins.spearmen.Human -= 1
    before = game.snapshot()
    check.call(game.transfer_garrison(game.player, id, gate, false, batches, offer).get("reason") == "state_changed" and game.snapshot() == before,
        "a garrison that changed since the preview refuses the transfer")
    await _sizes(check, tree, instance, game, army, gate)
    await _visitors(check, tree, instance, game, army, id, gate)
    # From the hero screen, and back to it.
    panel.finished.emit()
    instance._close_settlement_management()
    game.select_army(game.player, id)
    instance._refresh()
    instance._open_hero()
    await Exchange._settle(tree)
    var hero_screen = instance.troop_panel
    var ways: Array = hero_screen.shell.actions.get_children().filter(func(way: Control) -> bool: return way.is_visible_in_tree() and way.name != "TroopDone")
    check.call(ways == [hero_screen.city_button] and hero_screen.city_button.text == "Open City", "the hero screen in a city has one way into it: %s" % [ways])
    hero_screen.city_button.pressed.emit()
    check.call(management.visible and not hero_screen.visible and management.gate == gate
        and management.back_button.accessibility_name == "Back to hero", "it opens that city, whose header names the way back")
    management.garrison_requested.emit("")
    check.call(panel.visible and not management.visible and panel.halves[1].is_garrison(), "the garrison is one tap further")
    panel.done_button.pressed.emit()
    check.call(management.visible and not hero_screen.visible and management.back_button.accessibility_name == "Back to hero", "Done leads back to the city")
    management.back_button.pressed.emit()
    check.call(hero_screen.visible and not management.visible and not instance.board_and_controls.visible, "and the city back to the hero")
    # Opened from the Kingdom Report, the hero's Done still leads there after a look at the city.
    hero_screen.finished.emit()
    instance._open_kingdom()
    instance._manage_from_kingdom(id)
    hero_screen.city_button.pressed.emit()
    management.back_button.pressed.emit()
    check.call(hero_screen.visible and not instance.kingdom_overview.visible, "back to the hero, not past the hero screen")
    hero_screen.finished.emit()
    check.call(instance.kingdom_overview.visible and not hero_screen.visible, "the hero's Done leads on to the Kingdom Report")
    instance._close_kingdom()
    # A city opened from the map still leads back to the map.
    instance._open_settlement_from_carousel(gate)
    check.call(management.visible and management.back_button.accessibility_name == "Back to map", "from the map the header says so")
    management.back_button.pressed.emit()
    check.call(instance.board_and_controls.visible and not hero_screen.visible, "and leads there")
    instance._close_troops()
    # From the Kingdom Report the way back leads to the report.
    instance._show_settlement_management(gate, true)
    instance._open_garrison(gate)
    panel.done_button.pressed.emit()
    check.call(management.visible, "Done leads to the city opened from the report")
    management.finished.emit()
    check.call(instance.kingdom_overview.visible and not instance.board_and_controls.visible, "and the city back to the report")
    instance._close_kingdom()
    # Nobody there: to look at only.
    army.tile = gate + Vector2i(0, 3)
    _garrison(city, {"archers": 3})
    instance._show_settlement_management(gate, false)
    await Exchange._settle(tree)
    before = game.snapshot()
    await Items._tap(tree, management.strip.tiles.get_child(0))
    check.call(panel.visible and not panel.halves[0].visible and not panel.divide_button.visible
        and panel.message.text.begins_with("No hero is in the city"), "without a visitor the garrison can be looked at")
    await Items._tap(tree, other.troops.get_child(0))
    await Items._drag(tree, other.troops.get_child(0), panel.message, 0.0)
    check.call(game.snapshot() == before and panel.message.text.begins_with("No hero is in the city"), "and nothing moves")
    # The city falls while it is shown.
    city.owner = 2
    panel.refresh()
    check.call(not panel.visible, "a lost city closes the screen")
    instance.free()
    await _tutorial(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _sizes(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, gate: Vector2i) -> void:
    var panel = instance.exchange_panel
    var troops := {"spearmen": 1, "archers": 1, "cavalry": 1, "giant_eagles": 1, "heavy_shooters": 1, "dragons": 1}
    Exchange._fill(army, troops)
    _garrison(game.settlement_at(gate), troops)
    for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(844, 390)]:
        Exchange._size(tree, size)
        await Exchange._settle(tree)
        panel.finished.emit()
        instance._open_garrison(gate)
        await Exchange._settle(tree, 8)
        var view: Rect2 = instance.get_viewport_rect()
        var bar: VScrollBar = panel.shell.content.get_v_scroll_bar()
        check.call(view.encloses(panel.done_button.get_global_rect()) and view.encloses(panel.message.get_global_rect())
            and bar.max_value <= bar.page + 0.5, "the garrison fits without scrolling at %s" % size)
        var small := []
        for half: Control in panel.halves:
            for button: Button in half.find_children("*", "Button", true, false):
                if button.is_visible_in_tree() and minf(button.size.x, button.size.y) + 0.5 < UiStyle.touch_px(panel):
                    small.append([button.accessibility_name, button.size])
        check.call(small.is_empty(), "every picture is at least 44 pt at %s: %s" % [size, small])
    Exchange._size(tree, Vector2i(390, 844))
    await Exchange._settle(tree)

## Several armies in the city: the portraits choose which one stands beside the garrison. Meet Hero leads from the city to the other.
static func _visitors(check: Callable, tree: SceneTree, instance: Node, game, army: Dictionary, id: int, gate: Vector2i) -> void:
    var panel = instance.exchange_panel
    var management = instance.settlement_management
    var city: Dictionary = game.settlement_at(gate)
    Exchange._fill(army, {"spearmen": 2})
    _garrison(city, {"archers": 3})
    var extra: int = Exchange._army(game, "Ranger", "Rowan", gate, {"cavalry": 1})
    var rowan: Dictionary = game.factions[game.player].armies[extra]
    game.select_army(game.player, id)
    panel.finished.emit()
    check.call(management.visible and not instance.board_and_controls.visible, "Done leads back to the city")
    await Exchange._settle(tree)
    management.hero_tabs.transfer_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(panel.partners.visible and panel._partner_row.get_child_count() == 2 and panel.halves[0].side == id, "two armies in the city stand in the title row")
    for portrait: Button in panel._partner_row.get_children():
        if portrait.accessibility_name == "Exchange with Rowan":
            await Items._tap(tree, portrait)
            break
    check.call(panel.halves[0].side == extra and panel.halves[1].is_garrison(), "a tapped portrait chooses the visiting army")
    await Items._drag(tree, Exchange._source(panel.halves[1], "troop", "archers"), panel.halves[0], 0.0)
    check.call(rowan.troops.get("archers") == 3 and army.troops == {"spearmen": 2}, "the troops go to that army alone")
    panel.done_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(management.hero_tabs.meet_button.is_visible_in_tree(), "Meet Hero stands on the city screen while another hero is in reach")
    management.can_meet = false
    management._refresh()
    check.call(not management.hero_tabs.meet_button.visible, "the tutorials do not offer it")
    management.can_meet = true
    management._refresh()
    management.hero_tabs.meet_button.pressed.emit()
    check.call(panel.visible and not panel.halves[1].is_garrison() and panel.shell.heading.text == "Exchange", "it opens the two heroes")
    panel.done_button.pressed.emit()
    check.call(management.visible and not panel.visible, "and leads back to the city")
    game.factions[game.player].armies.erase(extra)
    management._refresh()
    check.call(not management.hero_tabs.meet_button.visible, "alone in the city there is nobody to meet")

## The tutorial's step for the two dragons, by its own words: Open City, the Dragons, the green row, and back.
static func _tutorial(check: Callable, tree: SceneTree) -> void:
    var instance = await Exchange._campaign(tree)
    instance._start_tutorial()
    await Exchange._settle(tree)
    var game = instance.state
    var map = load("res://scripts/ui/tutorial.gd").Map
    game.locations.erase(map.MONSTERS)
    game.locations.erase(map.RIDERS)
    game.locations.erase(map.INFANTRY)
    game.hamlets[map.HAMLET].owner = 1
    await _ranger_hire(check, tree, instance, game, map)
    var ranger: int = Exchange._army(game, "Ranger", "Rowan", map.CAPITAL, {"archers": 1})
    game.factions[1].armies[ranger].heroes[0].leadership = 160
    for other: int in game.factions[1].armies:
        if other != ranger and game.factions[1].armies[other].tile == map.CAPITAL:
            game.factions[1].armies[other].tile = map.CAPITAL + Vector2i(3, 0)
    game.select_army(1, ranger)
    instance._open_hero()
    instance._refresh()
    await Exchange._settle(tree)
    var city = instance.settlement_management
    check.call(instance.tutorial_hint.text.begins_with("Press Open City"), "the tutorial says how to take the dragons: %s" % instance.tutorial_hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(city.visible and instance.tutorial_hint.text == "Tap the Dragons in the garrison.", "in the city it says what to tap: %s" % instance.tutorial_hint.text)
    city.strip.stack_pressed.emit("dragons")
    await Exchange._settle(tree)
    var panel = instance.exchange_panel
    check.call(panel.visible and panel.chosen.get("troop") == "dragons" and instance.tutorial_hint.text.contains("green row"),
        "beside the garrison the dragons are chosen: %s" % instance.tutorial_hint.text)
    await Items._tap(tree, panel.halves[0].troops.get_child(1))
    check.call(game.factions[1].armies[ranger].troops.get("dragons") == 2, "one more tap brings both dragons: %s" % panel.message.text)
    panel.done_button.pressed.emit()
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    check.call(instance.board_and_controls.visible and not instance.tutorial_hint.text.contains("Dragons"), "the way back leads on: %s" % instance.tutorial_hint.text)
    # Leaving the tutorial from a city opened by the hero leaves no city behind.
    instance._open_hero()
    instance.troop_panel.city_button.pressed.emit()
    check.call(city.visible, "a city is open when the tutorial ends")
    instance._leave_tutorial()
    await Exchange._settle(tree)
    check.call(not city.visible and not instance.troop_panel.visible and not instance.city_from_hero and instance.tutorial == null,
        "leaving the tutorial closes the city and the hero screen")
    instance.free()

## The step that hires the Ranger names the Tavern only in the capital: Roadwatch, where the Warlord stands, has none.
static func _ranger_hire(check: Callable, tree: SceneTree, instance: Node, game, map) -> void:
    var city = instance.settlement_management
    var hint: Label = instance.tutorial_hint
    var warlord: Dictionary = game.selected_army(1)
    var start: Vector2i = warlord.tile
    game.factions[1].gold = 5000
    warlord.tile = map.HAMLET
    instance._open_hero()
    await Exchange._settle(tree)
    check.call(instance.troop_panel.visible and hint.text.begins_with("Open My Kingdom"), "in Roadwatch the hero screen sends the player home: %s" % hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(city.visible and city.gate == map.HAMLET and hint.text.begins_with("Open My Kingdom"), "and so does the city of Roadwatch: %s" % hint.text)
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    warlord.tile = map.CAPITAL
    instance._open_hero()
    await Exchange._settle(tree)
    check.call(hint.text.begins_with("Press Open City"), "in the capital the hero screen names the way: %s" % hint.text)
    instance.troop_panel.city_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(hint.text == "Tap the Tavern to hire a Ranger.", "the capital says what to tap: %s" % hint.text)
    city.back_button.pressed.emit()
    instance.troop_panel.finished.emit()
    # With the Warlord away the Ranger forms an army of its own, as the tutorial wants.
    warlord.tile = map.HAMLET
    instance._show_settlement_management(map.CAPITAL, false)
    city.tabs.current_tab = city.TAB_TAVERN
    check.call(hint.text.begins_with("Choose the Ranger"), "the Tavern's page says what to choose: %s" % hint.text)
    var option = city.tavern_view.option
    for index: int in option.item_count:
        if option.get_item_metadata(index) == "Ranger":
            option.select(index)
    city.tavern_view.recruit_button.pressed.emit()
    var hired: int = game.visiting_army_id(map.CAPITAL)
    check.call(hired != 0 and game.factions[1].armies[hired].heroes[0].class == "Ranger" and hint.text.begins_with("Open the City tab"),
        "after the hire the hint moves on in the same city: %s" % hint.text)
    city.tabs.current_tab = city.TAB_CITY
    check.call(hint.text == "Tap the Dragons in the garrison.", "and follows to the City tab: %s" % hint.text)
    city.back_button.pressed.emit()
    game.factions[1].armies.erase(hired)
    warlord.tile = start
