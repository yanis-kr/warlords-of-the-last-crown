extends RefCounted

## The exchange screens, the Divide question and Split army wear the look of the management screens (#851).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Garrison = preload("res://tests/garrison_screen_acceptance.gd")
const Windows = preload("res://tests/small_windows_look_acceptance.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func run(check: Callable, tree: SceneTree, shot := Callable(), sizes := Flow.SIZES) -> void:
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
    var see := func(name: String, part: Node) -> void: await Windows._see(check, tree, main, name, part, window, shot)
    var army: Dictionary = game.selected_army(1)
    var gate: Vector2i = game.factions[1].capital.tile
    army.tile = gate
    army.movement_spent = Vector2i(0, 1)
    Exchange._fill(army, {"cavalry": 4, "spearmen": 8, "archers": 4})
    army.heroes[0].equipment = {"boots": "marching_boots"}
    # More than a page, with a Crown relic among them.
    army.heroes[0].backpack.assign([Artifacts.IRON_HELM, "guard_shield", "steel_blade", "guard_shield", "steel_blade", "marching_boots", "guard_shield", "steel_blade"])
    var id: int = game.army_id_at(1, gate)
    var other: int = Exchange._army(game, "Warden", "Mira", gate, {"spearmen": 2})
    var panel = main.exchange_panel
    main._open_exchange(id, other)
    await see.call("exchange", panel)
    check.call(panel.shell.page.get_theme_stylebox("panel") == RealmUi.page_style(), "the exchange stands on the night-blue page at %s" % window)
    panel._choose({"kind": "artifact", "side": id, "hero": army.heroes[0].id, "place": "backpack", "id": "guard_shield"})
    await see.call("exchange-item", panel)
    var green: Array = panel.halves[1].zones.values().filter(func(zone: Control) -> bool: return zone.get_node("mark").visible)
    check.call(not green.is_empty() and green.all(func(zone: Control) -> bool:
        return zone.get_node("mark").get_theme_stylebox("panel").border_color == RealmUi.GOOD), "the places that take the item are green at %s" % window)
    check.call(Windows._contrast(RealmUi.GOOD, RealmUi.PLATE) >= 3.0, "the green frame is seen on its plate")
    var stack := {"kind": "troop", "side": id, "troop": "spearmen"}
    panel._choose(stack)
    await see.call("exchange-troop", panel)
    panel._ask_how_many(stack, {"max": 8, "held": 8})
    await see.call("divide", panel.division)
    panel.division.hide()
    panel.finished.emit()

    game.factions[1].capital.garrison_capacity = 30
    Garrison._garrison(game.factions[1].capital, {"spearmen": 10})
    main._show_settlement_management(gate, false)
    main._open_garrison(gate)
    await see.call("garrison", panel)
    panel.finished.emit()

    army.heroes.append(game.Heroes.create(game._next_hero_id, "Ranger", "Corwin"))
    game._next_hero_id += 1
    main._clear_selection()
    game.select_army(1, id)
    main.settlement_management.hide()
    main.board_and_controls.hide()
    main._begin_split()
    await see.call("split", main.split_panel)
    var leaving: Button = main.split_panel.hero_buttons.values().back()
    check.call(leaving.button_pressed and leaving.get_theme_stylebox("pressed").bg_color == RealmUi.GOLD_FILL,
        "the hero who leaves is gold at %s" % window)
    main.free()
