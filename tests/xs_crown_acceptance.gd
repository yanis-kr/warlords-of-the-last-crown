extends RefCounted

## Extra Small: holding all relics asks the player, and only a yes ends the campaign (#693).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Game = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var window: Vector2i = tree.root.size
    var canvas: Vector2i = tree.root.content_scale_size
    Exchange._size(tree, Vector2i(390, 844))
    var main = await Exchange._campaign(tree)
    var game = main.state
    var ongoing: int = Game.CampaignOutcome.ONGOING
    check.call(game.scenario_id == Game.EXTRA_SMALL and not main.place_buttons.forge.visible, "XS crown: no button without the relics")
    var hero: Dictionary = game.selected_army(1).heroes[0]
    var relics: Array = game._scenario_relics.duplicate()
    var own: Array = hero.backpack.duplicate()
    # The find is on screen first; the question waits.
    main._show_reward("A find", false)
    hero.backpack = own + relics
    game._evaluate_victory()
    main._refresh()
    await Exchange._settle(tree)
    check.call(not main.confirm_dialog.visible and game.campaign_outcome == ongoing, "XS crown: the question waits until the find is closed")
    main._close_reward()
    await Exchange._settle(tree)
    check.call(main.confirm_dialog.visible and main.confirm_dialog.confirm_button.text == "Forge Crown" and main.confirm_dialog.cancel_button.text == "Not Now", "XS crown: then the player is asked")
    var above := true
    for control: Node in main.find_children("*", "Control", true, false):
        if control.is_visible_in_tree() and not main.confirm_dialog.is_ancestor_of(control) and control != main.confirm_dialog:
            var height := 0
            var part: Node = control
            while part is CanvasItem:
                height += part.z_index
                part = part.get_parent() if part.z_as_relative else null
            above = above and height < main.confirm_dialog.z_index
    check.call(above, "XS crown: nothing on the map is drawn over the question")
    check.call(main.get_viewport_rect().encloses(main.confirm_dialog._panel.get_global_rect()), "XS crown: the question is on the screen")
    var before: Dictionary = game.snapshot()
    main.confirm_dialog.cancel_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(game.snapshot() == before and game.campaign_outcome == ongoing, "XS crown: Not Now changes nothing")
    main._refresh()
    await Exchange._settle(tree)
    check.call(not main.confirm_dialog.visible, "XS crown: it is asked once")
    main.board.selected = true
    main._refresh()
    check.call(main.place_buttons.forge.is_visible_in_tree(), "XS crown: Forge Crown stays on the map, wherever the hero stands")
    # A save keeps the decision open.
    var path := "user://xs-crown-%d.save" % Time.get_ticks_usec()
    check.call(CampaignSave.write(game, false, path) == OK, "XS crown: a campaign with all relics can be saved")
    var loaded := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(loaded.error == OK and loaded.state.campaign_outcome == ongoing and loaded.state.can_forge_xs_crown(1), "XS crown: and loaded, still undecided")
    # Lost and regained: asked again. A yes after the relic is gone gives nothing.
    main._ask_to_forge_xs()
    hero.backpack = own + relics.slice(1)
    main.confirm_dialog.confirm_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(game.campaign_outcome == ongoing and not main.place_buttons.forge.visible, "XS crown: a relic lost while the question is open gives no victory")
    hero.backpack = own + relics
    main._refresh()
    await Exchange._settle(tree)
    check.call(main.confirm_dialog.visible, "XS crown: a relic lost and regained asks again")
    main.confirm_dialog.cancel_button.pressed.emit()
    # A computer rival does not wait.
    var rival := Game.new(1, 1)
    rival.ai_difficulties = {2: Game.AiDifficulty.NORMAL}
    rival.factions[2].armies.values()[0].heroes[0].backpack = relics.duplicate()
    rival._evaluate_victory()
    check.call(rival.campaign_outcome == Game.CampaignOutcome.CROWN and rival.winner == 2, "XS crown: a computer rival forges at once")
    main.board.selected = true
    main._refresh()
    main.place_buttons.forge.pressed.emit()
    await Exchange._settle(tree)
    check.call(main.confirm_dialog.visible and game.campaign_outcome == ongoing, "XS crown: the button asks before it ends the campaign")
    main.confirm_dialog.confirm_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(game.campaign_outcome == Game.CampaignOutcome.CROWN and game.winner == 1 and main.reward_panel.visible
        and main.reward_choices.get_child(0).text == "Victory of the Crown", "XS crown: Forge Crown wins and shows the ending")
    main.queue_free()
    # Shared device: only the kingdom whose turn it is gets asked.
    main = await Exchange._campaign(tree)
    main.state.ai_difficulties = {}
    main.state.factions[2].armies.values()[0].heroes[0].backpack = relics.duplicate()
    main._refresh()
    await Exchange._settle(tree)
    check.call(not main.confirm_dialog.visible and main.state.campaign_outcome == ongoing and not main.state.can_forge_xs_crown(1) and not main.state.can_forge_xs_crown(2), "XS crown: another player's relics ask nobody else")
    main.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame
