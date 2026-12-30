extends RefCounted

## Hot Seat (#807): two players on one device, chosen in New Campaign.

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    _choices(check)
    await _setup(check, tree)
    await _turns(check, tree)
    await _computers_between(check, tree)
    await _survivor(check, tree)
    await _lone_fallen(check, tree)
    await _both_fallen(check, tree)

static func _shared(map: int, first := Choices.PLAYER_FIRST) -> Choices:
    var choices := Choices.new()
    choices.map = map
    choices.players = 2
    choices.first_turn = first
    return choices

static func _choices(check: Callable) -> void:
    var path := "user://test-hot-seat-%d.cfg" % Time.get_ticks_usec()
    var old := ConfigFile.new()
    old.set_value(Choices.SECTION, "kingdom", 2)
    old.save(path)
    check.call(Choices.load_saved(path).players == 1 and Choices.load_saved(path).kingdom == 2, "choices saved before Hot Seat open as One Player")
    for map in Choices.MAPS.size():
        for first: int in [Choices.PLAYER_FIRST, Choices.COMPUTER_FIRST]:
            var choices := _shared(map, first)
            choices.kingdom = 2  # a remembered kingdom has no say here
            choices.difficulty = GameState.AiDifficulty.HARD
            choices.save(path)
            check.call(Choices.load_saved(path).players == 2, "Hot Seat is remembered")
            var game: GameState = choices.create()
            var computers := {}
            var orange: int = [2, 2, 3, 4, 4][map]
            for seat in range(2, game.factions.size() + 1):
                if seat != orange:
                    computers[seat] = GameState.AiDifficulty.HARD
            check.call(game.ai_difficulties == computers and game.player == [1, orange][first] and not game.is_computer_turn()
                and game.faction_color_name(1) == "Blue" and game.faction_color_name(orange) == "Orange",
                "%s: Blue and Orange are played by people, every other seat by a Hard computer, and the chosen one opens" % Choices.MAPS[map])
            var middle: Vector2i = GameState.SCENARIOS[game.scenario_id].MAP_SIZE / 2
            var blue_home: Vector2i = game.factions[1].capital.tile
            var orange_home: Vector2i = game.factions[orange].capital.tile
            check.call(blue_home.x < middle.x and blue_home.y < middle.y and orange_home.x >= middle.x and orange_home.y >= middle.y,
                "%s: the two players start in opposite corners (#915)" % Choices.MAPS[map])
    DirAccess.remove_absolute(path)

static func _scene(tree: SceneTree):
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-hot-seat-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    await tree.process_frame
    return instance

static func _press(instance, id: String) -> void:
    instance.start_menu.find_child(id, true, false).pressed.emit()

static func _fits(instance, controls: Array) -> bool:
    var screen: Rect2 = instance.get_viewport_rect().grow(0.5)
    var pixels: float = float(instance.get_tree().root.size.x) / instance.get_viewport_rect().size.x
    return controls.all(func(control: Control) -> bool:
        return screen.encloses(control.get_global_rect()) and control.size.y * pixels >= 43.9)

static func _setup(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    tree.root.size = Vector2i(390, 664)
    var instance = await _scene(tree)
    var menu = instance.start_menu
    menu.preference_path = "user://test-hot-seat-menu-%d.cfg" % Time.get_ticks_usec()
    _press(instance, "OpenNewGame")
    for step in 3:
        await tree.process_frame
    var body: ScrollContainer = menu.find_child("Body", true, false)
    check.call(body.get_child(0).size.y <= body.size.y + 0.5, "every One Player choice fits a phone with the browser's bars, without scrolling")
    _press(instance, "PlayersHot Seat")
    for step in 3:
        await tree.process_frame
    check.call(menu.find_child("KingdomBlue", true, false) == null and menu.find_child("DifficultyEasy", true, false) == null
        and menu.find_child("HotSeatNote", true, false) != null, "Hot Seat on a map for two asks for no kingdom and no difficulty")
    _press(instance, "MapStandard")
    for step in 3:
        await tree.process_frame
    var shown: Array = ["MapStandard", "PlayersOne Player", "PlayersHot Seat", "DifficultyEasy", "FirstTurnBlue", "FirstTurnOrange",
        "FirstTurnRandom", "StartCampaign"].map(func(id: String) -> Control: return menu.find_child(id, true, false))
    check.call(not shown.has(null) and _fits(instance, shown), "a larger map asks how hard its computer rivals are, and every choice fits")
    _press(instance, "FirstTurnOrange")
    _press(instance, "StartCampaign")
    for step in 3:
        await tree.process_frame
    check.call(instance.state.scenario_id == GameState.STANDARD and instance.state.player == 3 and instance.state.ai_difficulties.keys() == [2, 4],
        "the screen starts the campaign it shows")
    check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Orange Kingdom")
        and _fits(instance, [instance.ready_button, instance.handoff_save]) and _fits(instance, [instance.handoff_label]),
        "the campaign opens on the pass screen for the kingdom that starts, and it fits a phone")
    instance.ready_button.pressed.emit()
    check.call(instance.board.is_visible_in_tree() and not instance.new_day_report.visible and not instance.menu_backdrop.visible
        and instance.player_label.is_visible_in_tree() and instance.player_label.text == "Orange", "day 1 opens on the map without an empty report")
    DirAccess.remove_absolute(menu.preference_path)
    instance.free()
    tree.root.size = window

static func _end_turn(instance) -> void:
    instance._end_turn()
    var confirm: Button = instance.reward_choices.find_child("EndTurnConfirm", true, false)
    if instance.reward_panel.visible and confirm != null:
        confirm.pressed.emit()

static func _turns(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_chosen_campaign(_shared(1))
    instance.ready_button.pressed.emit()
    var blue: Vector2i = instance.state.selected_army(1).tile
    instance._show_full_map()  # Blue leaves the view somewhere else than at an army
    var blue_camera: Dictionary = instance.board.camera_snapshot()
    _end_turn(instance)
    check.call(instance.state.player == 2 and instance.handoff.visible and not instance.board.is_visible_in_tree()
        and instance.handoff_label.text.contains("Orange Kingdom"), "ending the turn hides the map and names the next player")
    instance._save_at_handoff()
    instance.confirm_dialog.choices.get_node("SaveSlot1").pressed.emit()
    var saved := CampaignSave.read(instance.campaign_path)
    check.call(saved.error == OK and saved.awaiting_handoff and saved.state.player == 2 and saved.state.ai_difficulties.is_empty(),
        "a Hot Seat campaign is saved from the pass screen")
    instance.ready_button.pressed.emit()
    var orange: Vector2i = instance.state.selected_army(2).tile
    check.call(orange != blue and instance.board.focus_tile == orange and instance.board.is_visible_in_tree()
        and not instance.new_day_report.visible, "the second player starts at their own army, on day 1 without an empty report")
    _end_turn(instance)
    instance.ready_button.pressed.emit()
    check.call(instance.state.day == 2 and instance.state.player == 1 and instance.new_day_report.visible, "day 2 opens with the report")
    check.call(instance.board.camera_snapshot() == blue_camera, "Blue returns to its previous camera after Orange plays")
    instance.new_day_report.done.pressed.emit()
    instance._resume_campaign(false, instance.campaign_path)
    check.call(instance.state.player == 2 and instance.handoff.visible and not instance.board.is_visible_in_tree(),
        "the save resumes on the pass screen")
    instance.ready_button.pressed.emit()
    instance._write_campaign(false, func(_message: String) -> void: pass, null, instance.campaign_path)
    instance._resume_campaign(false, instance.campaign_path)
    check.call(instance.state.player == 2 and instance.handoff.visible and not instance.board.is_visible_in_tree(),
        "a save from the middle of a turn also names its player before the map shows")
    instance.ready_button.pressed.emit()
    _end_turn(instance)
    instance._write_campaign(true, func(_message: String) -> void: pass, null, instance.campaign_path)
    instance._resume_campaign(false, instance.campaign_path)
    check.call(instance.state.day == 2 and instance.state.player == 1 and instance.handoff.visible, "a save from day 2 resumes on the pass screen too")
    instance.ready_button.pressed.emit()
    check.call(instance.new_day_report.visible and not instance.board.is_visible_in_tree(), "and still shows its report before the map")
    instance.new_day_report.done.pressed.emit()
    instance._write_campaign(false, func(_message: String) -> void: pass, null, instance.campaign_path)
    instance._resume_campaign(false, instance.campaign_path)
    instance._save_at_handoff()
    instance.confirm_dialog.choices.get_node("SaveSlot1").pressed.emit()
    instance.confirm_dialog.confirm_button.pressed.emit()
    instance._resume_campaign(false, instance.campaign_path)
    check.call(instance.handoff.visible and not instance.board.is_visible_in_tree(), "saved again on that pass screen, it resumes there")
    instance.ready_button.pressed.emit()
    check.call(not instance.new_day_report.visible and instance.board.is_visible_in_tree(), "and the report that was read does not return (#811)")
    _end_turn(instance)
    instance._save_at_handoff()
    instance.confirm_dialog.choices.get_node("SaveSlot1").pressed.emit()
    instance.confirm_dialog.confirm_button.pressed.emit()
    check.call(CampaignSave.read(instance.campaign_path).awaiting_handoff, "the next player's report is still to come")
    DirAccess.remove_absolute(instance.campaign_path)
    instance.free()

## Computer kingdoms play between the two people on the larger maps (#915): nobody's map shows until Ready.
static func _computers_between(check: Callable, tree: SceneTree) -> void:
    for map: int in [2, 3]:
        var instance = await _scene(tree)
        instance._start_chosen_campaign(_shared(map))
        instance.ready_button.pressed.emit()
        for pass_to: Array in [["Orange", 2, map + 1], ["Blue", 1, 1]]:
            _end_turn(instance)
            var hidden := true
            var computers := 0
            var last := 0
            for step in 600:
                hidden = hidden and instance.handoff.visible and not instance.board.is_visible_in_tree()
                if not instance.state.is_computer_turn():
                    break
                hidden = hidden and not instance.ready_button.visible
                if instance.state.player != last:
                    last = instance.state.player
                    computers += 1
                await tree.process_frame
            check.call(hidden and computers == map - 1 and instance.state.player == pass_to[2] and instance.ready_button.visible
                and instance.handoff_label.text.contains("%s Kingdom" % pass_to[0]),
                "%s: the map stays hidden while computers play, until %s presses Ready" % [Choices.MAPS[map], pass_to[0]])
            instance.ready_button.pressed.emit()
            check.call(instance.player_label.accessibility_name == "Player %d · %s Kingdom" % [pass_to[1], pass_to[0]],
                "%s is Player %d in any seat" % [pass_to[0], pass_to[1]])
            if instance.new_day_report.visible:
                instance.new_day_report.done.pressed.emit()
        instance.free()

static func _fall(game: GameState, seat: int, victor: int) -> void:
    game.factions[seat].armies.clear()
    for settlement: Dictionary in game.settlements():
        if settlement.owner == seat:
            settlement.owner = victor

static func _survivor(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_chosen_campaign(_shared(2))
    instance.ready_button.pressed.emit()
    check.call(not instance._sole_human_seat(), "two players pass the device")
    instance.state.end_turn(1)
    instance.state.end_turn(2)  # the computer between them
    _fall(instance.state, 1, 2)  # Blue falls while still holding the device
    check.call(instance._sole_human_seat() and instance._human_faction() == 3, "the survivor is the only one left at the device")
    instance._begin_handoff()
    check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Orange"),
        "the fallen player still hands the device over once")
    for waiting in [true, false]:
        var path: String = instance.CampaignSlots.auto_path(instance.campaign_path) if waiting else instance.campaign_path
        check.call(CampaignSave.write(instance.state, waiting, path) == OK, "the survivor can save under the curtain or on the map")
        instance._resume_campaign(false, path)
        check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Orange"),
            "resuming either slot keeps the sole Hot Seat survivor private until Ready")
    instance.ready_button.pressed.emit()
    if instance.new_day_report.visible:
        instance.new_day_report.done.pressed.emit()
    instance._begin_handoff()
    check.call(not instance.handoff.visible, "from then on the survivor plays without a pass screen")
    instance.free()

## One Player (#811): the rivals fight on after the player's fall, and the player gets a way out instead of their map.
static func _lone_fallen(check: Callable, tree: SceneTree) -> void:
    for during_rival_turn: bool in [false, true]:
        var instance = await _scene(tree)
        var choices := _shared(3)
        choices.players = 1
        instance._start_chosen_campaign(choices)
        for step in 6:
            await tree.process_frame
        var game: GameState = instance.state
        var human: int = instance._human_faction()
        var rivals: Array = game.ai_difficulties.keys()
        _fall(game, human, rivals[0])
        game.player = rivals[0]
        var fell_on: int = game.day
        if during_rival_turn:
            instance._run_visible_computer_turn()
        else:
            instance._begin_handoff()
        var rival_map: bool = instance.board.is_visible_in_tree() and game.is_computer_turn()
        for step in 6:
            await tree.process_frame
        var leave: Button = instance.reward_choices.find_child("MainMenuAfterFall", true, false)
        var story: Label = instance.reward_choices.find_child("AllFallen", true, false)
        var moment := "during a rival's turn" if during_rival_turn else "before a rival's turn"
        check.call(game.campaign_outcome == GameState.CampaignOutcome.ONGOING and not rival_map and not instance.board.is_visible_in_tree(),
            "One Player, fallen %s: no rival's map is shown" % moment)
        check.call(game.day == fell_on and game.player == (rivals[1] if during_rival_turn else rivals[0]),
            "One Player, fallen %s: no further rival plays" % moment)
        check.call(instance.reward_panel.visible and leave != null and story != null and story.text.begins_with("Your kingdom has fallen.")
            and story.has_meta("public_fall"),
            "One Player, fallen %s: the campaign ends for the player" % moment)
        if leave != null:
            leave.pressed.emit()
            check.call(instance.start_menu.visible and not instance.reward_panel.visible, "and leads back to the main menu")
        instance.free()
        await tree.process_frame

static func _both_fallen(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_chosen_campaign(_shared(2))
    instance.ready_button.pressed.emit()
    var game: GameState = instance.state
    _fall(game, 1, 2)
    _fall(game, 3, 4)
    game.player = 2
    instance._begin_handoff()
    for step in 6:
        await tree.process_frame
    var leave: Button = instance.reward_choices.find_child("MainMenuAfterFall", true, false)
    check.call(game.campaign_outcome == GameState.CampaignOutcome.ONGOING and game.player == 2 and instance.reward_panel.visible
        and not instance.handoff.visible and leave != null, "with both players fallen the campaign ends for them while the rivals fight on")
    leave.pressed.emit()
    check.call(instance.start_menu.visible and not instance.reward_panel.visible, "and leads back to the main menu")
    instance.state.winner = 2
    instance.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    instance._show_finished_campaign()
    await tree.process_frame
    var story: Label = instance.reward_choices.get_node("VictoryNarrative")
    check.call(instance.reward_choices.get_child(0).text == "Defeat" and story.text.begins_with("Your kingdoms have fallen."),
        "a computer victory speaks to both players")
    instance.free()
