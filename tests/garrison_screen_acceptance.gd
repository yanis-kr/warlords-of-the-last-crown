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
    check.call(other.troops.get_child_count() == 6 and other.leadership.text == "Capacity 10 / 30"
        and not other.slots.is_visible_in_tree() and not other.backpack.is_visible_in_tree() and not other.movement.is_visible_in_tree(),
        "the garrison shows six places and its capacity, and no equipment")
    var now: Dictionary = game.exchange_quote(game.player, gate, id, "spearmen", 10)
    check.call(panel.message.text.begins_with("10 Spearmen · Attack "), "a chosen stack shows its values: %s" % panel.message.text)
    check.call(now.movement_left < now.movement_now and panel.halves[0].movement.text.contains("then"),
        "slower troops show the movement the army would have left")
    await Items._tap(tree, panel.halves[0].troops.get_child(1))
    check.call(army.troops == {"cavalry": 2, "spearmen": 10} and city.garrison.is_empty() and panel.message.text.contains("went to"),
        "a green place takes the whole stack")
    # Back by drag, with their origins; the city takes no more than its capacity.
    army.troop_origins.spearmen = {"Human": 4, "Orc": 6}
    panel.refresh()
    await Items._drag(tree, Exchange._source(panel.halves[0], "troop", "spearmen"), other, 0.0)
    check.call(city.garrison == {"spearmen": 10} and game.garrison_origins(city).spearmen == {"Human": 4, "Orc": 6}
        and panel.message.text == "10 Spearmen went to the garrison.", "dragged back, the troops keep their origin: %s" % panel.message.text)
    Exchange._fill(army, {"spearmen": 30})
    panel.refresh()
    await Items._drag(tree, Exchange._source(panel.halves[0], "troop", "spearmen"), other, 0.0)
    check.call(city.garrison.spearmen == 30 and army.troops.spearmen == 10 and panel.message.text.contains("20 Spearmen went")
        and panel.message.text.contains("10 stayed: The garrison needs 10 more capacity"), "a full garrison says why the rest stayed: %s" % panel.message.text)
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
    instance._open_troops()
    await Exchange._settle(tree)
    check.call(instance.troop_panel.garrison_button.is_visible_in_tree(), "the hero screen in a city leads to the garrison")
    instance.troop_panel.garrison_button.pressed.emit()
    check.call(panel.visible and not instance.troop_panel.visible and panel.halves[1].is_garrison(), "it opens the same screen")
    panel.done_button.pressed.emit()
    check.call(instance.troop_panel.visible and not instance.board_and_controls.visible, "Done leads back to the hero")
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

## The tutorial's step for the two dragons, by its own words: Garrison, the Dragons, the green row, Done twice.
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
    var ranger: int = Exchange._army(game, "Ranger", "Rowan", map.CAPITAL, {"archers": 1})
    for other: int in game.factions[1].armies:
        if other != ranger and game.factions[1].armies[other].tile == map.CAPITAL:
            game.factions[1].armies[other].tile = map.CAPITAL + Vector2i(3, 0)
    game.select_army(1, ranger)
    instance._open_troops()
    instance._refresh()
    await Exchange._settle(tree)
    check.call(instance.tutorial_hint.text.contains("Press Garrison"), "the tutorial says how to take the dragons: %s" % instance.tutorial_hint.text)
    instance.troop_panel.garrison_button.pressed.emit()
    await Exchange._settle(tree)
    var panel = instance.exchange_panel
    await Items._tap(tree, Exchange._source(panel.halves[1], "troop", "dragons"))
    await Items._tap(tree, panel.halves[0].troops.get_child(1))
    check.call(game.factions[1].armies[ranger].troops.get("dragons") == 2, "two taps bring both dragons: %s" % panel.message.text)
    panel.done_button.pressed.emit()
    instance.troop_panel.finished.emit()
    check.call(instance.board_and_controls.visible and not instance.tutorial_hint.text.contains("Garrison"), "Done twice leads on: %s" % instance.tutorial_hint.text)
    instance.free()
