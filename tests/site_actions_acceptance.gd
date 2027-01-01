extends RefCounted

## Everything a hero can do where it stands has a button beside the movement dial, on every map size (#682).

const GameState = preload("res://scripts/core/game_state.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    var css := Vector2(390, 664)
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    for size: String in [GameState.EXTRA_SMALL, GameState.SEEDED_SMALL, GameState.STANDARD, GameState.LARGE]:
        var main = load("res://scenes/main.tscn").instantiate()
        main.css_window_override = css
        main.campaign_path = "user://site-actions-test.save"
        main.show_campaign_introduction = false
        tree.root.add_child(main)
        await tree.process_frame
        main.start_menu.hide()
        main.board_and_controls.show()
        main.state = GameState.new(1, 42, size)
        main.board.state = main.state
        await _one_size(main, check, tree, size)
        main.free()
    for screen: Vector2 in [Vector2(375, 667), Vector2(390, 553), Vector2(820, 1180), Vector2(1280, 720)]:
        tree.root.size = Vector2i(screen)
        tree.root.content_scale_size = UiStyle.canvas_size(screen)
        var main = load("res://scenes/main.tscn").instantiate()
        main.css_window_override = screen
        main.campaign_path = "user://site-actions-test.save"
        main.show_campaign_introduction = false
        tree.root.add_child(main)
        await tree.process_frame
        main.start_menu.hide()
        main.board_and_controls.show()
        main.state = GameState.new(1, 42, GameState.LARGE)
        main.board.state = main.state
        await _crowded(main, check, tree, screen)
        main.free()
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _stand(main, tree: SceneTree, tile: Vector2i) -> void:
    main.state.selected_army(1).tile = tile
    main.state._update_scouting(1)
    main.board.selected = true
    main._refresh()
    await tree.process_frame

static func _shown(main) -> Array:
    return main.place_box.get_children().filter(func(button: Button) -> bool: return button.is_visible_in_tree()) \
        .map(func(button: Button) -> String: return button.text)

## The most buttons a square can have, on the largest map, with the dial open and closed and the hero anywhere.
static func _crowded(main, check: Callable, tree: SceneTree, screen: Vector2) -> void:
    var game: GameState = main.state
    var gate: Vector2i = game.factions[1].capital.tile
    game.factions[1].capital.production.spearmen = {"days_remaining": 7, "reserve": 5}
    var friend: Dictionary = game.selected_army(1).duplicate(true)
    friend.heroes[0].id = 77
    friend.heroes[0].name = "Rowan"
    game.factions[1].armies[9] = friend
    game.artifact_bags[gate] = ["iron_helm"]
    game._record_fallen(1, gate, [GameState.Heroes.create(78, "Ranger", "Lysa")], [])
    for open: bool in [false, true]:
        main._on_dial_toggled(open)
        for offset: Vector2 in [Vector2.ZERO, Vector2(-2, -2), Vector2(-2, 2), Vector2(2, 2), Vector2(0, 3), Vector2(2, 0)]:
            main.board.focus_region(gate, true)
            await _stand(main, tree, gate)
            main.board.camera_is_adjusted = true
            main.board._view_center -= offset
            main.board.camera_adjusted.emit()
            for frame in 3:
                await tree.process_frame
            var where := "%s, dial %s, hero moved %s" % [screen, "open" if open else "closed", offset]
            check.call(_shown(main) == ["Enter City", "Recruit", "Resurrect", "Meet Hero", "Merge", "Collect Loot"], "%s: all actions are shown %s" % [where, _shown(main)])
            var hero: Rect2 = main.board.tile_screen_rect(gate)
            var map: Rect2 = main.map_shell.get_global_rect()
            for control: Control in main.place_box.get_children() + [main.dial, main.dial_toggle, main.whole_map_button]:
                if not control.is_visible_in_tree():
                    continue
                var at := control.get_global_rect()
                check.call(map.encloses(at), "%s: %s is on the map %s" % [where, control.name, at])
                check.call(not at.intersects(hero) or (open and screen.y < 600.0), "%s: %s does not cover the hero" % [where, control.name])
                check.call(minf(at.size.x, at.size.y) >= 43.5 * main.ui_unit, "%s: %s is large enough" % [where, control.name])
                if open and control != main.dial:
                    check.call(not at.intersects(main.dial.get_global_rect()), "%s: %s does not cover the dial" % [where, control.name])

static func _one_size(main, check: Callable, tree: SceneTree, size: String) -> void:
    var game: GameState = main.state
    var button: Button = main.site_action
    var army := game.selected_army(1)

    await _stand(main, tree, game.factions[1].capital.tile)
    check.call(button.is_visible_in_tree() and button.text == "Enter City", "%s: a hero in the city can enter it" % size)
    button.pressed.emit()
    check.call(main.settlement_management.visible, "%s: Enter City opens the city" % size)
    main.settlement_management.back_button.pressed.emit()
    game.factions[1].capital.production.spearmen = {"days_remaining": 7, "reserve": 3}
    await _stand(main, tree, game.factions[1].capital.tile)
    check.call(_shown(main) == ["Enter City", "Recruit"], "%s: a city with troops also has Recruit %s" % [size, _shown(main)])
    main.place_buttons.recruit_city.pressed.emit()
    check.call(main.settlement_management.visible and main.settlement_management.recruit_tab.visible, "%s: Recruit opens the Recruit tab" % size)
    main.settlement_management.back_button.pressed.emit()
    # Troops are gone, but the button was not redrawn yet: the press does nothing.
    await _stand(main, tree, game.factions[1].capital.tile)
    for troop: String in game.factions[1].capital.production:
        game.factions[1].capital.production[troop].reserve = 0
    main.place_buttons.recruit_city.pressed.emit()
    check.call(not main.settlement_management.visible and _shown(main) == ["Enter City"], "%s: an outdated button does nothing and goes" % size)
    game.factions[1].capital.production.spearmen = {"days_remaining": 7, "reserve": 3}
    game.factions[1].capital.occupation_turns = 1
    await _stand(main, tree, game.factions[1].capital.tile)
    check.call(_shown(main) == ["Enter City"], "%s: no recruiting under occupation" % size)
    game.factions[1].capital.occupation_turns = 0

    var chest := Vector2i(-1, -1)
    var lair := chest
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.has("chest"):
            chest = tile
        if site.get("production", {}).has("dragons"):
            lair = tile
    for tile: Vector2i in [chest, lair]:
        game.locations[tile].guarded = false
        if game.locations[tile].has("guardians"):
            game.locations[tile].guardians.clear()
    # Another hero stands before an unopened chest: that comes first, and the city stays closed.
    var friend: Dictionary = army.duplicate(true)
    friend.heroes[0].id = 78
    friend.tile = chest
    await _stand(main, tree, game.factions[1].capital.tile)
    game.factions[1].armies[9] = friend
    main.place_buttons.recruit_city.pressed.emit()
    check.call(not main.settlement_management.visible and game.selected_army(1).tile == chest, "%s: Recruit waits for a pending decision" % size)
    game.factions[1].armies.erase(9)
    game.select_army(1, int(game.factions[1].armies.find_key(army)))

    await _stand(main, tree, chest)
    button = main.place_buttons.chest
    check.call(not main.chest_button.visible, "%s: the menu does not offer the chest a second time" % size)
    check.call(button.is_visible_in_tree() and button.text == "Open Chest", "%s: a chest can be opened" % size)
    await _stand(main, tree, lair)
    button = main.place_buttons.recruit_site
    check.call(button.is_visible_in_tree() and button.text == "Recruit Dragons", "%s: dragons can be recruited" % size)

    # Winning the site opens the offer to recruit, on every size.
    main._present_attack_result({"outcome": GameState.Battle.Outcome.ATTACKER_WINS, "rounds": [], "interceptions": []})
    check.call(main.pending_recruitment_tile == lair or main.recruitment_panel.visible, "%s: a won recruitment site offers its troops" % size)
    main.pending_recruitment_tile = main.TerrainBoard.NO_FOCUS
    main.battle_report.hide()
    main.recruitment_panel.hide()
    main.recruiting_at_neutral = false
    main.reward_panel.hide()
    main.menu_backdrop.hide()
    main.board_and_controls.show()

    # Every obelisk read: a button takes the map to the burial site, with or without a selected hero, also in the dark (#897).
    var burial: Button = main.place_buttons.burial
    check.call(not burial.visible, "%s: no Burial Site before every obelisk is read" % size)
    for index in game.fragment_total():
        game.factions[1].fragments[Vector2i(index, 0)] = true
    var seen: Dictionary = game._explored[1].duplicate()
    game._explored[1].erase(game.burial_tile)
    game._visible[1].erase(game.burial_tile)
    main.board.selected = false
    main._refresh()
    check.call(burial.is_visible_in_tree() and burial.text == "Burial Site", "%s: then the map offers it" % size)
    var before: Dictionary = game.snapshot()
    main._show_crown_progress()
    await tree.process_frame
    var place: Button = main.get_node("CrownProgress").find_child("ShowCrownPlace", true, false)
    check.call(place != null and place.is_visible_in_tree(), "%s: so does the Crown Relics window" % size)
    for way: Button in [burial, place]:
        main.map_focus_tile = main.TerrainBoard.NO_FOCUS
        main.board.show_whole_map()
        way.pressed.emit()
        check.call(main.board.focus_tile == game.burial_tile and main.move_hint.text.contains("Go closer"), "%s: %s leads to undiscovered land" % [size, way.name])
        if main.board._flight != null:
            await main.board._flight.finished
        var shown: Rect2 = main.board.tile_screen_rect(game.burial_tile)
        check.call(not main.board.is_far() and shown.size.x >= main.board._normal_cell_size() - 1.0 and game.snapshot() == before,
            "%s: close enough to see the square, and nothing else changes" % size)
    game._explored[1] = seen

    # The dig site: a button on a fresh day, a question on a later arrival.
    for index in game.fragment_total():
        game.factions[1].fragments[Vector2i(index, 0)] = true
    army.movement_spent = Vector2i(0, 1)
    await _stand(main, tree, game.burial_tile)
    button = main.place_buttons.excavate
    check.call(button.is_visible_in_tree() and button.text == "Excavate", "%s: a rested hero can dig" % size)
    check.call(not burial.visible, "%s: a hero who stands there needs no way to it" % size)
    army.movement_spent = Vector2i(1, 2)
    main._offer_dig_stop(game.burial_tile)
    var question: Node = main.get_node_or_null("ExcavationSite")
    check.call(question != null and question.visible, "%s: a tired hero is asked whether to stop at the dig site" % size)
    if question != null:
        question.hide()

    # On Extra Small the Crown is forged anywhere (tests/xs_crown_acceptance.gd).
    game.buried_relic_recovered = true
    await _stand(main, tree, game.burial_tile)
    button = main.place_buttons.forge
    check.call(not button.visible, "%s: no forge button without the relics" % size)
    army.heroes[0].backpack = game._scenario_relics.duplicate()
    await _stand(main, tree, game.burial_tile)
    var crown: Node = main.get_node_or_null("CrownProgress")
    if crown != null:
        crown.hide()
    if size == GameState.EXTRA_SMALL:
        main.confirm_dialog.hide()
        return
    check.call(button.is_visible_in_tree() and button.text == "Forge Crown", "%s: the forge has a button" % size)
    check.call(main.move_hint.text == "Ancient Forge · Tap Forge Crown", "%s: the hint names it: %s" % [size, main.move_hint.text])
    main.board.selected = false
    main._refresh()
    check.call(not button.visible and not main.move_hint.text.contains("Forge Crown"), "%s: without a selected hero there is no button, and the hint names none" % size)
    await _stand(main, tree, game.burial_tile)
    button.pressed.emit()
    await tree.process_frame
    check.call(main.troop_panel.forge_confirmation.visible and game.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "%s: it asks before the crown is forged" % size)
    main.troop_panel.forge_confirmation.hide()
