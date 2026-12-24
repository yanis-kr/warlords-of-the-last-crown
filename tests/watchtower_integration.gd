extends SceneTree
var failures := 0
func _initialize() -> void:
    run.call_deferred()
func check(ok: bool, message: String) -> void:
    print(("PASS: " if ok else "FAIL: ") + message)
    if not ok:
        failures += 1
func run() -> void:
    var island = load("res://scripts/core/game_state.gd").new()
    var island_tile := Vector2i(3, 11)
    var island_site: Dictionary = island._towers[island_tile]
    var near: Vector2i = island_tile + island_site.approach
    var far: Vector2i = island_tile + island_site.approach * 2
    island._visible[1] = {island_tile: true, near: true}
    island._explored[1] = {}
    var partial: Dictionary = island.known_towers(1)[island_tile]
    check(island_site.variant == "island" and partial.bridge_tiles == [near] and far not in partial.bridge_tiles,
        "island approach exposes only individually explored bridge squares")
    island._visible[1] = {}
    island._explored[1] = {island_tile: true, near: true, far: true}
    var remembered: Dictionary = island.known_towers(1)[island_tile]
    check(remembered.bridge_tiles == [near, far] and remembered.owner == -1 and not remembered.staffed,
        "remembered island bridge remains known without leaking tower ownership or staffing")
    island._explored[1] = {near: true}
    check(not island.known_towers(1).has(island_tile), "unexplored tower exposes no island approach")
    var scene = load("res://scenes/main.tscn").instantiate()
    scene.campaign_path = "user://tower-ui-test.save"
    root.add_child(scene)
    await process_frame
    scene._hide_start_menu()
    scene._close_reward()
    var game = scene.state
    check(scene.board._watchtower_colors()[1] == scene.board.banner_color(game.faction_color(1))
        and scene.board._watchtower_colors()[1] != Color.WHITE_SMOKE,
        "tower banner uses default kingdom color when the save has no explicit color")
    game.factions[1].color = "Orange"
    check(scene.board._watchtower_colors()[1] == scene.board.banner_color(game.faction_color(1)),
        "tower banner follows an explicitly configured kingdom color")
    game.factions[1].erase("color")
    var mountain = load("res://scripts/core/game_state.gd").new(1, 42, "standard")
    var summit: Vector2i = mountain._towers.keys().front()
    var site: Dictionary = mountain._towers[summit]
    var spur: Vector2i = summit + site.approach
    var junction: Vector2i = summit + site.approach * site.length
    mountain._visible[1] = {summit: true, spur: true}
    mountain._explored[1] = {}
    scene.board.state = mountain
    scene.board.ground._read_knowledge()
    check(scene.board._known_road_tile(spur) and not scene.board._known_road_tile(junction)
        and scene.board._known_road_connections(spur).has(-site.approach)
        and not scene.board._known_road_connections(spur).has(site.approach),
        "visible mountain spur uses road rendering without connecting into unexplored junction")
    mountain._explored[1][junction] = true
    scene.board.ground._read_knowledge()
    check(scene.board._known_road_connections(spur).has(site.approach)
        and scene.board._known_road_connections(junction).has(-site.approach),
        "explored mountain spur joins the known main road in both directions")
    scene.board.state = game
    scene.board.ground._read_knowledge()
    var tile := Vector2i(3, 11)
    var army: Dictionary = game.selected_army(1)
    army.tile = tile
    game._arrival(tile)
    game._update_scouting(1)
    scene.board.selected = true
    scene._refresh()
    check(scene.place_buttons.watchtower.visible, "tower action appears for a visiting hero")
    scene.place_buttons.watchtower.pressed.emit()
    await process_frame
    check(scene.watchtower_shell.visible and scene.watchtower_panel.capacity.text.contains(str(game.tower_garrison(1, tile).maximum)), "panel shows engine capacity")
    var n: int = army.troops.spearmen
    var changes := []
    scene.watchtower_panel.presentation_changed.connect(func() -> void: changes.append(true))
    var button: Button = scene.watchtower_panel.roster.find_children("*", "Button", true, false)[0]
    button.pressed.emit()
    var semantic: Array = scene._semantic_entries()
    check(not changes.is_empty() and semantic.any(func(entry): return entry.name == "Station" and not entry.disabled)
        and semantic.any(func(entry): return entry.name == "Move all"), "selection publishes enabled transfer and quantity controls")
    scene.watchtower_panel.action.pressed.emit()
    check(army.troops.spearmen == n - 1 and game.tower_garrison(1, tile).stationed.spearmen == 1, "station uses engine transfer and refreshes")
    scene.watchtower_panel.back.pressed.emit()
    check(scene.board_and_controls.visible and not scene.watchtower_shell.visible, "back returns to map")
    var event := {"day": 3, "faction": 2, "size": "small", "direction": Vector2i.LEFT, "tile": Vector2i(6, 8), "troop": ""}
    scene.new_day_report.open({"turn":Vector2i(1, 4), "sightings":[event]}, "Blue Kingdom", {}, {}, {"factions":{2:"Orange Kingdom"}})
    scene.board_and_controls.hide()
    var warning = scene.new_day_report.rows.find_children("*", "Button", true, false).filter(func(item): return item.text == "Show last sighting")
    check(warning.size() == 1, "daily report presents historical warning")
    if warning.size() == 1:
        check(warning[0].accessibility_name.contains("Orange Kingdom") and warning[0].accessibility_name.contains("7, 9"),
            "sighting control identifies kingdom and observed location")
    if warning.size() == 1:
        warning[0].pressed.emit()
    check(scene.board_and_controls.visible and scene.board.focus_tile == event.tile, "daily warning centers observed tile")
    scene.report_history.open([{"kind":"daily", "payload":{"turn":Vector2i(1,4), "sightings":[event]}}], 1, {}, {2:"Orange Kingdom"})
    scene.board_and_controls.hide()
    warning = scene.report_history.entries.find_children("*", "Button", true, false).filter(func(item): return item.text == "Show last sighting")
    check(warning.size() == 1 and scene.report_history.visible_text().contains("Orange Kingdom"), "journal retains public sighting")
    if warning.size() == 1:
        warning[0].pressed.emit()
    check(scene.board_and_controls.visible and scene.board.focus_tile == event.tile, "journal warning centers observed tile")
    scene._open_watchtower()
    scene._show_handoff()
    scene._transfer_watchtower("spearmen", 1, false)
    scene._close_watchtower()
    check(not scene.watchtower_shell.visible and not scene.board_and_controls.visible
        and scene.watchtower_panel.capacity.text.is_empty(), "handoff clears tower projection and stale actions cannot reveal map")
    scene.free()
    var battle_scene = load("res://scenes/main.tscn").instantiate()
    battle_scene.campaign_path = "user://tower-ui-battle-test.save"
    root.add_child(battle_scene)
    await process_frame
    battle_scene._hide_start_menu()
    battle_scene._close_reward()
    var battle_game = battle_scene.state
    var defender: Dictionary = battle_game.selected_army(1)
    defender.tile = tile
    battle_game._arrival(tile)
    battle_game._update_scouting(1)
    battle_game.transfer_at_tower(1, tile, "spearmen", 1, false)
    battle_game.end_turn(1)
    var attacker: Dictionary = battle_game.selected_army(2)
    attacker.tile = tile + Vector2i.RIGHT
    battle_game._update_scouting(2)
    battle_scene.board.selected = true
    battle_scene._refresh()
    battle_scene.attack_tile = tile
    battle_scene._open_attack_confirmation()
    var defense: int = battle_game.known_towers(2)[tile].defense
    check(battle_scene.attack_confirmation.visible and battle_scene.attack_confirmation.details.text.contains("Watchtower defense: +%d" % defense),
        "a visiting defender's confirmation shows the projected tower bonus")
    battle_scene.attack_confirmation.cancel_button.pressed.emit()
    defender.tile = battle_game.factions[1].capital.tile
    battle_game._update_scouting(2)
    battle_scene._refresh()
    battle_scene._on_tile_pressed(tile)
    if not battle_scene.attack_confirmation.visible:
        battle_scene._on_tile_pressed(tile)
    check(battle_scene.attack_confirmation.visible, "hostile tower asks for attack confirmation")
    if battle_scene.attack_confirmation.visible:
        battle_scene.attack_confirmation.confirm_button.pressed.emit()
    check(battle_scene.battle_report.visible or battle_game.known_towers(2).get(tile, {}).get("owner") != 1,
        "confirmed tower attack reaches the standard battle result")
    battle_scene.free()
    print("Watchtower integration failures: ", failures)
    quit(failures)
