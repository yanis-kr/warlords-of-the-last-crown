extends RefCounted

## Every window that blocks the game follows one rule (TAD 35.1, #689): what a keyboard or a screen reader can use is
## in the window, and nothing behind it gets a command.
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Menu = preload("res://tests/menu_acceptance.gd")
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    for size: Vector2i in [Vector2i(390, 844), Vector2i(1280, 720)]:
        Exchange._size(tree, size)
        var main = await Exchange._campaign(tree)
        _covers(check, main)
        await _map_windows(check, tree, main, size)
        await _rival(check, tree, main, size)
        await _building(check, tree, main, size)
        main.queue_free()
        await tree.process_frame
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## Everything that covers the whole game and takes its taps is a BlockingWindow, or is known here with its own rule.
static func _covers(check: Callable, main) -> void:
    var others := []
    for parent: Control in [main, main.settlement_management]:
        for child: Node in parent.get_children():
            if child is Control and not child is BlockingWindow and child.anchor_right == 1.0 and child.anchor_bottom == 1.0 \
                    and child.anchor_left == 0.0 and child.anchor_top == 0.0 and child.mouse_filter == Control.MOUSE_FILTER_STOP:
                others.append(child)
    check.call(others.all(func(cover: Control) -> bool: return cover is ColorRect or cover in [main.start_menu, main.campaign_introduction, main.victory_scene, main.confirm_dialog]),
        "a window over the whole game uses blocking_window.gd: %s" % [others.map(func(cover: Control) -> String: return cover.name)])

static func _listed(main) -> Array:
    main._semantic_entries()
    return main.semantic_controls

static func _map_free(main) -> bool:
    return _listed(main).any(func(control: Control) -> bool: return main.screen_margin.is_ancestor_of(control) or main.top_bar.is_ancestor_of(control))

static func _map_windows(check: Callable, tree: SceneTree, main, size: Vector2i) -> void:
    check.call(_map_free(main), "%s: on the free map its controls are in the list" % size)
    main.state.selected_army(1).tile = main.state.burial_tile
    main.state.selected_army(1).movement_spent = Vector2i(1, 1)
    main._show_crown_progress()
    await Exchange._settle(tree)
    await _dialog(check, tree, main, "%s: Crown Relics" % size, 1)
    for fragment: Vector2i in main.state._scenario.FRAGMENT_SITES:
        main.state.factions[1].fragments[fragment] = true
    var before: Dictionary = main.state.snapshot()
    for fragment: Vector2i in main.state._scenario.FRAGMENT_SITES:
        main.board.focus_region(fragment, true)
        main._on_tile_pressed(fragment)
        check.call(main.board.focus_tile == main.state.burial_tile and main.state.snapshot() == before,
            "Each solved obelisk locates the burial tile without moving")
    main._offer_dig_stop(main.state.burial_tile)
    await Exchange._settle(tree)
    await _dialog(check, tree, main, "%s: Excavation Site" % size, 2)
    check.call(main.state.snapshot() == before, "%s: these windows change nothing" % size)
    var army: Dictionary = main.state.selected_army(main.state.player)
    var start: Vector2i = army.tile
    army.tile = main._located_obelisk
    main.board.selected = false
    main._on_tile_pressed(army.tile)
    check.call(main.board.selected, "Returning to an occupied obelisk selects its hero")
    army.tile = start

static func _dialog(check: Callable, tree: SceneTree, main, name: String, answers: int) -> void:
    var dialog: AcceptDialog = main._open_dialog()
    check.call(dialog != null, name + " opens")
    if dialog == null:
        return
    var entries: Array = main._semantic_entries()
    check.call(entries.size() == answers and main.semantic_controls.size() == answers and main.semantic_controls.all(func(control: Control) -> bool: return control.get_window() == dialog),
        "%s: only its answers are in the list: %s" % [name, entries.map(func(entry: Dictionary) -> String: return entry.name)])
    var turn: Vector2i = main.state.turn_scope()
    main._end_turn()
    check.call(main.state.turn_scope() == turn, name + ": End Turn does nothing behind it")
    main.semantic_sync_pending = false
    main._semantic_escape([])
    check.call(main._open_dialog() == null and main.semantic_sync_pending, name + ": Escape in the list closes it, and closing asks for a new list")
    await Exchange._settle(tree)
    check.call(_map_free(main), name + ": closing it gives the map back")

static func _rival(check: Callable, tree: SceneTree, main, size: Vector2i) -> void:
    main.end_turn_button.grab_focus()
    main._show_enemy_banner("Orange Kingdom")
    await Exchange._settle(tree)
    check.call(_listed(main).is_empty(), "%s: in a rival's turn there is no command in the list" % size)
    check.call(tree.root.gui_get_focus_owner() == null, "%s: and none that a key could press" % size)
    var turn: Vector2i = main.state.turn_scope()
    main._end_turn()
    BlockingWindow.front().dismiss()
    check.call(main.enemy_overlay.visible and main.state.turn_scope() == turn, "%s: Escape does not end the rival's turn" % size)
    main._hide_enemy_banner()
    await Exchange._settle(tree)
    check.call(_map_free(main) and BlockingWindow.front() == null, "%s: afterwards the map is free" % size)

static func _click(tree: SceneTree, at: Vector2, to := Vector2.INF) -> void:
    await Menu._mouse(tree, at, MOUSE_BUTTON_LEFT, true)
    await Menu._mouse(tree, to if to.is_finite() else at, MOUSE_BUTTON_LEFT, false)
    await Exchange._settle(tree)

static func _building(check: Callable, tree: SceneTree, main, size: Vector2i) -> void:
    var city = main.settlement_management
    var sheet = city.building_sheet
    main._open_city_from_map(main.state.factions[1].capital.tile, city.TAB_BUILD)
    await Exchange._settle(tree)
    var before: Dictionary = main.state.snapshot()
    var outside: Vector2 = city.tab_strip.get_global_rect().get_center()
    city.open_building("Market")
    await Exchange._settle(tree)
    sheet.opened_at = Time.get_ticks_msec()
    await _click(tree, outside)
    check.call(sheet.visible, "%s: the second tap of a double tap does not close the building sheet" % size)
    check.call(BlockingWindow.front() == sheet and _listed(main).all(func(control: Control) -> bool: return sheet.is_ancestor_of(control)) and not main.semantic_controls.is_empty(),
        "%s: only the building sheet is in the list" % size)
    sheet.opened_at -= sheet.GUARD_MS
    await _click(tree, outside)
    check.call(not sheet.visible and city.visible and city.tabs.current_tab == city.TAB_BUILD, "%s: a tap outside closes the sheet and presses no tab" % size)
    city.open_building("Market")
    await Exchange._settle(tree)
    sheet.opened_at -= sheet.GUARD_MS
    await _click(tree, outside, outside + Vector2(60, 40))
    check.call(not sheet.visible and city.tabs.current_tab == city.TAB_BUILD, "%s: a drag outside does the same" % size)
    city.open_building("Market")
    await Exchange._settle(tree)
    sheet.opened_at -= sheet.GUARD_MS
    await _click(tree, sheet.panel.get_global_rect().get_center())
    check.call(sheet.visible, "%s: a tap inside keeps it" % size)
    var key := InputEventKey.new()
    key.keycode = KEY_ESCAPE
    key.pressed = true
    tree.root.push_input(key)
    await Exchange._settle(tree)
    check.call(not sheet.visible and city.visible and main.state.snapshot() == before, "%s: Escape closes the sheet and nothing else" % size)
    city.back_button.pressed.emit()
