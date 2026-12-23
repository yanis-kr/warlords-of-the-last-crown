extends RefCounted

## A hero who stands on a place gets a button for it on every map size (#682).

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
    tree.root.size = window
    tree.root.content_scale_size = canvas

static func _stand(main, tree: SceneTree, tile: Vector2i) -> void:
    main.state.selected_army(1).tile = tile
    main.state._update_scouting(1)
    main.board.selected = true
    main._refresh()
    await tree.process_frame

static func _one_size(main, check: Callable, tree: SceneTree, size: String) -> void:
    var game: GameState = main.state
    var button: Button = main.site_action
    var army := game.selected_army(1)

    await _stand(main, tree, game.factions[1].capital.tile)
    check.call(button.is_visible_in_tree() and button.text == "Enter City", "%s: a hero in the city can enter it" % size)
    button.pressed.emit()
    check.call(main.settlement_management.visible, "%s: Enter City opens the city" % size)
    main.settlement_management.back_button.pressed.emit()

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
    await _stand(main, tree, chest)
    check.call(button.is_visible_in_tree() and button.text == "Open Chest", "%s: a chest can be opened" % size)
    await _stand(main, tree, lair)
    check.call(button.is_visible_in_tree() and button.text == "Recruit Dragons", "%s: dragons can be recruited" % size)

    # The dig site: a button on a fresh day, a question on a later arrival.
    for index in game.fragment_total():
        game.factions[1].fragments[Vector2i(index, 0)] = true
    army.movement_spent = Vector2i(0, 1)
    await _stand(main, tree, game.burial_tile)
    check.call(button.is_visible_in_tree() and button.text == "Excavate", "%s: a rested hero can dig" % size)
    army.movement_spent = Vector2i(1, 2)
    main._offer_dig_stop(game.burial_tile)
    var question: Node = main.get_node_or_null("ExcavationSite")
    check.call(question != null and question.visible, "%s: a tired hero is asked whether to stop at the dig site" % size)
    if question != null:
        question.hide()

    # The forge exists on every size but Extra Small, where holding the relics wins.
    game.buried_relic_recovered = true
    await _stand(main, tree, game.burial_tile)
    check.call(not button.visible, "%s: no forge button without the relics" % size)
    army.heroes[0].backpack = game._scenario_relics.duplicate()
    await _stand(main, tree, game.burial_tile)
    var crown: Node = main.get_node_or_null("CrownProgress")
    if crown != null:
        crown.hide()
    if size == GameState.EXTRA_SMALL:
        return
    check.call(button.is_visible_in_tree() and button.text == "Forge Crown", "%s: the forge has a button" % size)
    button.pressed.emit()
    await tree.process_frame
    check.call(main.troop_panel.forge_confirmation.visible and game.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "%s: it asks before the crown is forged" % size)
    main.troop_panel.forge_confirmation.hide()
