extends RefCounted

## Extra Small: holding all relics asks the player, and only a yes ends the campaign (#693).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Game = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")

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
    main.board.selected = true
    main._refresh()
    main.place_buttons.forge.pressed.emit()
    await Exchange._settle(tree)
    check.call(main.confirm_dialog.visible and not game.is_forging(1), "XS crown: the button asks before the forging begins")
    main.confirm_dialog.confirm_button.pressed.emit()
    await Exchange._settle(tree)
    check.call(game.is_forging(1) and game.campaign_outcome == ongoing and not main.place_buttons.forge.visible and not main.confirm_dialog.visible
        and main.move_hint.text.contains("being forged"), "XS crown: a yes begins the forging, and the map says so (%s)" % main.move_hint.text)
    main._show_crown_progress()
    await Exchange._settle(tree)
    check.call(_words(main).contains("Your Crown is being forged"), "XS crown: Crown Relics tells that it is under way")
    main._open_dialog().hide()
    game.ai_difficulties = {}
    game.end_turn(1)
    game.end_turn(2)
    main._begin_handoff()
    await Exchange._settle(tree)
    check.call(game.campaign_outcome == Game.CampaignOutcome.CROWN and game.winner == 1 and main.reward_panel.visible
        and main.reward_choices.get_child(0).text == "Victory of the Crown", "XS crown: the next turn begins with the Crown and shows the ending")
    main.queue_free()
    # Shared device: only the kingdom whose turn it is gets asked.
    main = await Exchange._campaign(tree)
    main.state.ai_difficulties = {}
    main.state.factions[2].armies.values()[0].heroes[0].backpack = relics.duplicate()
    main._refresh()
    await Exchange._settle(tree)
    check.call(not main.confirm_dialog.visible and main.state.campaign_outcome == ongoing and not main.state.can_forge_xs_crown(1) and not main.state.can_forge_xs_crown(2), "XS crown: another player's relics ask nobody else")
    main.queue_free()
    _forging_day(check)
    await _warning(check, tree)
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

## The words of the window over the map.
static func _words(main) -> String:
    return " ".join(main._open_dialog().find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))

static func _with_relics(seat: int, computers := {}) -> Game:
    var game := Game.new(1, 1)
    game.ai_difficulties = computers
    game.factions[seat].armies.values()[0].heroes[0].backpack = game._scenario_relics.duplicate()
    return game

static func _drop(game: Game, seat: int) -> void:
    game.factions[seat].armies.values()[0].heroes[0].backpack.clear()

## #789: a day between the first blow of the hammer and the Crown, for every kingdom alike.
static func _forging_day(check: Callable) -> void:
    var ongoing: int = Game.CampaignOutcome.ONGOING
    var crown: int = Game.CampaignOutcome.CROWN
    var game := _with_relics(1)
    check.call(not game.forge_xs_crown(2) and game.forge_xs_crown(1) and not game.forge_xs_crown(1) and game.campaign_outcome == ongoing, "forging begins once, on the kingdom's own turn")
    var bearer: Vector2i = game.factions[1].armies.values()[0].tile
    game.end_turn(1)
    var told: Array = game.crown_forgers(2)
    check.call(game.campaign_outcome == ongoing and told.size() == 1 and told[0].faction == 1 and told[0].bearers.size() == 1 and told[0].bearers[0].tile == bearer
        and told[0].bearers[0].relics.size() == 3 and game.tile_visibility(2, bearer) == Game.Visibility.VISIBLE, "the other kingdom has its turn, and learns who forges and sees where")
    check.call(game.crown_forgers(1).is_empty(), "nobody is warned of their own Crown")
    # A saved game keeps it, an older one without it loads, and a broken one does not.
    var saved := game.snapshot()
    var loaded := Game.new()
    check.call(loaded.restore_snapshot(saved) and loaded.is_forging(1) and loaded.snapshot() == saved and loaded.end_turn(2) and loaded.campaign_outcome == crown and loaded.winner == 1, "a saved forging goes on after loading")
    var older := saved.duplicate(true)
    older.erase("forging")
    loaded = Game.new()
    check.call(loaded.restore_snapshot(older) and not loaded.is_forging(1) and loaded.campaign_outcome == ongoing, "a save from before the rule loads")
    for broken: Variant in [[], {7: 1}, {1: 0}, {1: 99}, {"1": 1}]:
        var bad := saved.duplicate(true)
        bad.forging = broken
        check.call(not Game.new().restore_snapshot(bad), "a save with the forging %s is refused" % [broken])
    # A relic lost during the day.
    _drop(game, 1)
    game._evaluate_victory()
    check.call(not game.is_forging(1) and game.crown_forgers(2).is_empty(), "a lost relic stops the forging")
    game.factions[1].armies.values()[0].heroes[0].backpack = game._scenario_relics.duplicate()
    game._evaluate_victory()
    game.end_turn(2)
    check.call(game.campaign_outcome == ongoing and game.can_forge_xs_crown(1), "with the relic back, the next turn brings no Crown; the forging can be begun again")
    game.forge_xs_crown(1)
    game.end_turn(1)
    # One kingdom after the other: the second takes the relics and has to forge for a day as well.
    _drop(game, 1)
    game.factions[2].armies.values()[0].heroes[0].backpack = game._scenario_relics.duplicate()
    game._evaluate_victory()
    check.call(not game.is_forging(1) and game.forge_xs_crown(2) and game.end_turn(2) and game.campaign_outcome == ongoing
        and game.crown_forgers(1).size() == 1, "whoever takes the relics begins anew, and the other is warned in turn")
    game.end_turn(1)
    check.call(game.campaign_outcome == crown and game.winner == 2, "and wins a day later")
    # A computer kingdom follows the same rule, whenever it got the relics.
    var normal: int = Game.AiDifficulty.NORMAL
    game = _with_relics(2, {2: normal})
    game._evaluate_victory()
    check.call(game.campaign_outcome == ongoing and not game.is_forging(2), "relics that come to a computer kingdom on another's turn start nothing yet")
    game.end_turn(1)
    check.call(game.is_forging(2) and game.campaign_outcome == ongoing, "it begins on its own turn")
    game.end_turn(2)
    check.call(game.campaign_outcome == ongoing and game.crown_forgers(1).size() == 1, "the player has a turn to answer")
    game.end_turn(1)
    check.call(game.campaign_outcome == crown and game.winner == 2, "then it wins")
    _dug_up(check)
    # A kingdom that falls while it forges wins nothing, and nobody is warned of it any more.
    game = _with_relics(1)
    game.forge_xs_crown(1)
    game.end_turn(1)
    _drop(game, 1)
    game.factions[1].armies.clear()
    game.factions[1].capital.owner = 2
    game._evaluate_victory()
    check.call(game.campaign_outcome == Game.CampaignOutcome.STEEL and game.winner == 2 and game.crown_forgers(2).is_empty(),
        "a kingdom that falls while it forges wins nothing")
    game = _with_relics(1, {1: normal, 2: normal})
    game._evaluate_victory()
    var turns := 0
    while game.campaign_outcome == ongoing and turns < 40:
        if not ComputerOpponent.play_turn(game):
            break
        turns += 1
    check.call(game.campaign_outcome != ongoing and turns >= 2, "two computer kingdoms play it to an end (%d turns, winner %d)" % [turns, game.winner])

## The day report puts the warning first, with the way to each bearer; Crown Relics repeats it. On every size of phone.
## The place where the buried relic lay is no forge: a computer kingdom that digs up its last relic has to wait as well.
static func _dug_up(check: Callable) -> void:
    for level: int in [Game.AiDifficulty.EASY, Game.AiDifficulty.NORMAL, Game.AiDifficulty.HARD]:
        var game := Game.new(1, 1)
        game.ai_difficulties = {2: level}
        var army: Dictionary = game.factions[2].armies.values()[0]
        var buried: String = Game.SCENARIOS[Game.EXTRA_SMALL].BURIED_RELIC
        army.heroes[0].backpack = game._scenario_relics.filter(func(relic: String) -> bool: return relic != buried)
        army.tile = game.burial_tile
        game._update_scouting(2)
        game.end_turn(1)
        check.call(game.start_excavation(2, army.heroes[0].id) and game.end_turn(2) and game.end_turn(1) and game.is_forging(2)
            and not game.can_forge_crown(2, army.heroes[0].id, buried), "difficulty %d: with the last relic dug up, the forging begins" % level)
        check.call(ComputerOpponent.play_turn(game) and game.player == 1 and game.campaign_outcome == Game.CampaignOutcome.ONGOING
            and game.crown_forgers(1).size() == 1, "difficulty %d: the player is warned and has a turn to answer" % level)

static func _warning(check: Callable, tree: SceneTree) -> void:
    for size: Vector2i in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390)]:
        Exchange._size(tree, size)
        var main = await Exchange._campaign(tree)
        var game = main.state
        game.ai_difficulties = {2: Game.AiDifficulty.NORMAL}
        var rival: Dictionary = game.factions[2].armies.values()[0]
        rival.heroes[0].backpack = game._scenario_relics.duplicate()
        game.end_turn(1)
        game.end_turn(2)
        main._begin_handoff()
        await Exchange._settle(tree)
        var report = main.new_day_report
        var first: Array = report.rows.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
        check.call(report.visible and first[0] == "The %s is forging the Crown!" % game.faction_label(2) and first[1].contains("before you end this turn"), "%s: the day begins with the warning: %s" % [size, first.slice(0, 2)])
        var way: Array = report.rows.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.accessibility_name.contains(rival.heroes[0].name))
        check.call(way.size() == 1, "%s: and the way to the hero with the relics" % size)
        way[0].pressed.emit()
        await Exchange._settle(tree)
        check.call(not report.visible and main.board_and_controls.visible and main.board.tile_screen_rect(rival.tile).has_area(), "%s: it leads to the place on the map" % size)
        main._show_crown_progress()
        await Exchange._settle(tree)
        var dialog: AcceptDialog = main._open_dialog()
        var room := Rect2(Vector2.ZERO, main.get_viewport_rect().size)
        check.call(room.encloses(Rect2(dialog.position, dialog.size)) and room.encloses(Rect2(Vector2(dialog.position) - Vector2(4, 48), Vector2(dialog.size) + Vector2(8, 52))), "%s: Crown Relics is on the screen (%s, %s of %s)" % [size, dialog.position, dialog.size, room.size])
        check.call(_words(main).contains("is forging the Crown") and dialog.title == "Crown Relics", "%s: it names the rival" % size)
        var names: Array = main._semantic_entries().map(func(entry: Dictionary) -> String: return entry.name)
        check.call(names == ["Show %s on the map" % rival.heroes[0].name, "Close"], "%s: with the way there and Close in the list: %s" % [size, names])
        dialog.find_child("ShowBearer*", true, false).pressed.emit()
        await Exchange._settle(tree)
        check.call(main._open_dialog() == null and main.board_and_controls.visible, "%s: showing the place closes the window" % size)
        main.queue_free()
