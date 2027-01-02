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
    await _three(check, tree)
    await _survivor(check, tree)
    await _lone_fallen(check, tree)
    await _both_fallen(check, tree)

static func _shared(map: int) -> Choices:
    var choices := Choices.new()
    choices.map = map
    choices.share(2)
    return choices

static func _choices(check: Callable) -> void:
    var path := "user://test-hot-seat-%d.cfg" % Time.get_ticks_usec()
    # Choices saved before every kingdom had its own player (#920).
    for old: Array in [[{"kingdom": 2, "difficulty": 2}, [2, 3]], [{"players": 2, "kingdom": 2, "difficulty": 0}, [3, 3]], [{}, [3, 1]]]:
        var config := ConfigFile.new()
        for key: String in old[0]:
            config.set_value(Choices.SECTION, key, old[0][key])
        config.save(path)
        check.call(Choices.load_saved(path).played_by.slice(0, 2) == old[1], "older choices %s open as they were" % [old[0]])
    for broken: Variant in ["x", [3], [3, 1, 1, 1, 1, 9], [0, 0, 0, 0, 0, 0]]:
        var config := ConfigFile.new()
        config.set_value(Choices.SECTION, "played_by", broken)
        config.save(path)
        check.call(Choices.load_saved(path).people() == [1], "unusable saved players %s leave Blue to a person" % [broken])
    for map in Choices.MAPS.size():
        var choices := _shared(map)
        choices.set_rivals(GameState.AiDifficulty.HARD)
        choices.save(path)
        check.call(Choices.load_saved(path).played_by == choices.played_by, "who plays each kingdom is remembered")
        var game: GameState = choices.create()
        var second: int = [2, 2, 3, 4, 4][map]
        var computers := {}
        for seat in range(2, game.factions.size() + 1):
            if seat != second:
                computers[seat] = GameState.AiDifficulty.HARD
        check.call(game.ai_difficulties == computers and game.player == 1 and not game.is_computer_turn(),
            "%s: two people, a Hard computer in every other seat, and Blue opens" % Choices.MAPS[map])
        for seat: int in game.factions:
            check.call(game.faction_color_name(seat) == Choices.FactionSetup.COLORS.keys()[seat - 1], "seat %d always has its color" % seat)
        var middle: Vector2i = GameState.SCENARIOS[game.scenario_id].MAP_SIZE / 2
        var home: Vector2i = game.factions[1].capital.tile
        var other: Vector2i = game.factions[second].capital.tile
        check.call(home.x < middle.x and home.y < middle.y and other.x >= middle.x and other.y >= middle.y,
            "%s: two people start in opposite corners (#915)" % Choices.MAPS[map])
    DirAccess.remove_absolute(path)
    # Every kingdom has its own player.
    var mixed := Choices.new()
    mixed.map = 3
    mixed.played_by.assign([0, 3, 1, 3, 2, 3])
    var campaign: GameState = mixed.create()
    check.call(campaign.ai_difficulties == {1: 0, 3: 1, 5: 2} and mixed.people() == [2, 4, 6] and mixed.hot_seat(),
        "three people and three computers of different strength share a map")
    mixed.set_rivals(1)
    check.call(mixed.played_by == [1, 3, 1, 3, 1, 3], "a preset sets the computers and leaves the people")
    mixed.share(6)
    check.call(mixed.create().ai_difficulties.is_empty() and mixed.rival_levels().is_empty(), "six people can fill the largest map")
    # People are spread evenly round the map, and the first one keeps their kingdom.
    for spread: Array in [[3, 1, [[1], [1, 4], [1, 3, 5], [1, 2, 4, 5]]], [4, 6, [[6], [3, 6], [2, 4, 6]]], [2, 2, [[2], [2, 4], [2, 3, 4]]], [0, 2, [[2], [1, 2]]]]:
        var even := Choices.new()
        even.map = spread[0]
        even.set_people([spread[1]])
        for count: int in range(1, spread[2].size() + 1) + [1]:
            even.share(count)
            check.call(even.people().size() == count and even.people() == spread[2][count - 1],
                "%s: %d people from seat %d sit at %s" % [Choices.MAPS[spread[0]], count, spread[1], even.people()])
    var turn := Choices.new()
    turn.change(2)
    turn.change(2)
    check.call(turn.people() == [1, 2], "a rival becomes a person after Hard")
    turn.change(1)
    turn.change(2)
    check.call(turn.people().is_empty() and turn.create() == null, "a campaign needs a person")
    # A smaller map without the kingdom a person had chosen.
    var moved := Choices.new()
    moved.map = 3
    moved.set_people([5])
    moved.map = 0
    check.call(moved.people() == [1] and moved.create() != null, "the person moves to Blue when the map has no Yellow")
    # Two or more people are spread again when the number of kingdoms changes.
    var again := Choices.new()
    again.share(2)
    for step: Array in [[3, [1, 4]], [4, [1, 4]], [2, [1, 3]], [1, [1, 2]], [3, [1, 4]]]:
        again.map = step[0]
        check.call(again.people() == step[1], "two people on %s sit at %s" % [Choices.MAPS[step[0]], again.people()])
    again.share(3)
    again.map = 2
    check.call(again.people().size() == 3, "three people stay three on Standard")
    again.map = 0
    check.call(again.people() == [1, 2], "a map with two kingdoms has room for two of them")
    again.map = 3
    again.set_people([2, 3])
    again.map = 4
    check.call(again.people() == [2, 3], "kingdoms picked by hand stay on a map with as many")
    # The map that was looked at is the map that is played.
    for map: int in [1, 4]:
        var seen := Choices.new()
        seen.map = map
        var land: Dictionary = seen.land().snapshot()
        seen.set_people([2])
        seen.set_rivals(GameState.AiDifficulty.HARD)
        var played: GameState = seen.create()
        var fresh := GameState.new(1, land.match_seed)
        fresh.reset(1, Choices.MAP_SCENARIOS[map], seen.seats())
        fresh.campaign_id = played.campaign_id
        check.call(played.match_seed == land.match_seed and played.snapshot() == fresh.snapshot(),
            "%s: the campaign uses the previewed map and nothing else of the preview" % Choices.MAPS[map])
        var same := Choices.new()
        same.map = map
        same.land()
        played = same.create()
        fresh = GameState.new(1, played.match_seed)
        fresh.reset(1, Choices.MAP_SCENARIOS[map], same.seats())
        fresh.campaign_id = played.campaign_id
        check.call(played.snapshot() == fresh.snapshot(), "%s: a campaign with the previewed players is a fresh one" % Choices.MAPS[map])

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
    check.call(body.get_child(0).size.y <= body.size.y + 0.5, "every choice fits a phone with the browser's bars, without scrolling")
    var start: Button = menu.find_child("StartCampaign", true, false)
    var note: Label = menu.find_child("PlayersNote", true, false)
    var blue: Button = menu.find_child("KingdomBlue", true, false)
    check.call(menu.find_child("KingdomGreen", true, false) == null and blue.accessibility_name == "Blue Kingdom: Human"
        and menu.find_child("KingdomOrange", true, false).accessibility_name == "Orange Kingdom: AI Normal", "a small map lists its two kingdoms and who plays them")
    _press(instance, "KingdomBlue")
    check.call(start.disabled and blue.accessibility_name == "Blue Kingdom: AI Easy" and note.text.contains("Someone has to play"),
        "without a person the campaign cannot start, and the screen says why")
    for step in 3:
        _press(instance, "KingdomBlue")
    check.call(not start.disabled and blue.accessibility_name == "Blue Kingdom: Human", "four taps lead back to Human")
    menu.find_child("MapStandard", true, false).button_pressed = true
    for step in 3:
        await tree.process_frame
    menu.find_child("RivalsHard", true, false).button_pressed = true
    for step in 3:
        await tree.process_frame
    check.call(menu.choices.played_by.slice(0, 4) == [3, 2, 2, 2], "a preset sets every rival at once")
    for count: int in [2, 1]:
        _press(instance, "MoreHumans" if count == 2 else "FewerHumans")
        check.call(menu.choices.people() == [[1], [1, 3]][count - 1] and menu.choices.rival_levels() == ([2, 2] if count == 2 else [2, 2, 2])
            and (menu.find_child("KingdomGreen", true, false).accessibility_name == "Green Kingdom: Human") == (count == 2),
            "one tap seats %d and keeps the rivals Hard" % count)
    check.call(menu.find_child("FewerHumans", true, false).disabled and menu.find_child("HumanCount", true, false).text == "1", "the last person cannot be taken away here")
    note = menu.find_child("PlayersNote", true, false)  # the page was built again for the other map
    var hard: Label = menu.find_child("HardNote", true, false)
    check.call(hard.visible and hard.text.contains("1,500"), "the head start of Hard rivals is on the screen: %s" % hard.text)
    check.call(note.text.ends_with("Score ×2.5."), "the line below names the score of Hard rivals: %s" % note.text)
    _press(instance, "KingdomOrange")
    _press(instance, "KingdomOrange")  # Easy beside two Hard ones
    check.call(note.text.begins_with("Rivals of different strength") and note.text.ends_with("Score ×1.5."), "and of mixed ones: %s" % note.text)
    _press(instance, "KingdomOrange")
    _press(instance, "KingdomOrange")  # Hard again
    _press(instance, "KingdomBlue")  # Easy
    _press(instance, "KingdomOrange")
    _press(instance, "KingdomPurple")
    check.call(menu.choices.played_by.slice(0, 4) == [0, 3, 2, 3] and note.text.begins_with("2 players share")
        and not menu.find_child("RivalsHard", true, false).button_pressed, "each kingdom can have another player, and then no preset is lit")
    var shown: Array = ["MapStandard", "PreviewMap", "FewerHumans", "MoreHumans", "RivalsEasy", "KingdomBlue", "KingdomOrange", "KingdomGreen", "KingdomPurple",
        "StartCampaign"].map(func(id: String) -> Control: return menu.find_child(id, true, false))
    check.call(not shown.has(null) and _fits(instance, shown), "every choice fits")
    _press(instance, "PreviewMap")
    for step in 3:
        await tree.process_frame
    var preview: Control = menu._preview
    check.call(preview.is_visible_in_tree() and preview.find_child("CapitalPurple", true, false) != null and preview.find_child("CapitalYellow", true, false) == null
        and _fits(instance, [preview.find_child("CloseWindow", true, false)]), "the preview shows the four kingdoms and fits a phone")
    var picture: TextureRect = preview.find_child("Picture", true, false)
    var colors := {}
    var image := picture.texture.get_image()
    for y in image.get_height():
        for x in image.get_width():
            colors[image.get_pixel(x, y)] = true
    check.call(colors.size() == 1, "a generated map keeps its land for the campaign to discover")
    var land: int = menu.choices.land().match_seed
    preview.find_child("CloseWindow", true, false).pressed.emit()
    check.call(not preview.visible and menu.visible, "Close returns to the choices")
    var opener: Button = menu.find_child("PreviewMap", true, false)
    opener.grab_focus()
    opener.pressed.emit()
    menu._build()  # as when the phone turns while the window is open
    await tree.process_frame
    preview.find_child("CloseWindow", true, false).pressed.emit()
    var holder: Control = menu.get_viewport().gui_get_focus_owner()
    check.call(holder != null and holder == menu.find_child("PreviewMap", true, false), "the focus returns to the button on the page that was built again")
    _press(instance, "ExplainAi")
    for step in 3:
        await tree.process_frame
    var help: Control = menu._ai_help
    var words := " ".join(help.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
    check.call(help.is_visible_in_tree() and _fits(instance, [help.find_child("CloseWindow", true, false)]) and ["Easy · score ×1", "Normal · score ×1.5",
        "Hard · score ×2.5", "no score"].all(func(part: String) -> bool: return words.contains(part)), "the AI levels are explained with their effect on the score")
    help.find_child("CloseWindow", true, false).pressed.emit()
    _press(instance, "StartCampaign")
    for step in 600:
        await tree.process_frame
        if not instance.state.is_computer_turn():
            break
    check.call(instance.state.scenario_id == GameState.STANDARD and instance.state.player == 2 and instance.state.match_seed == land
        and instance.state.ai_difficulties == {1: 0, 3: 2}, "the screen starts the campaign it shows")
    check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Orange Kingdom")
        and _fits(instance, [instance.ready_button, instance.handoff_save]) and _fits(instance, [instance.handoff_label]),
        "after the computer that opens, the pass screen names the first person, and it fits a phone")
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
        for pass_to: Array in [[["Green", "Purple"][map - 2], 2, map + 1], ["Blue", 1, 1]]:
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

## Three people: each passes the device to the next, and when one falls the other two go on.
static func _three(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    var choices := Choices.new()
    choices.map = 2
    choices.set_people([1, 2, 4])
    instance._start_chosen_campaign(choices)
    for turn: Array in [["Blue", 1, 1], ["Orange", 2, 2], ["Purple", 3, 4], ["Blue", 1, 1], ["Purple", 2, 4], ["Blue", 1, 1]]:
        for step in 600:
            if not instance.state.is_computer_turn():
                break
            await tree.process_frame
        check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.state.player == turn[2]
            and instance.handoff_label.text.contains(turn[0] + " Kingdom"), "day %d: the pass screen names %s" % [instance.state.day, turn[0]])
        instance.ready_button.pressed.emit()
        check.call(instance.player_label.accessibility_name.contains("%s Kingdom" % turn[0]), "%s sees their own kingdom" % turn[0])
        if instance.new_day_report.visible:
            instance.new_day_report.done.pressed.emit()
        if instance.state.day == 2 and turn[0] == "Blue":
            _fall(instance.state, 2, 3)
        _end_turn(instance)
    instance.free()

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
    check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Green"),
        "the fallen player still hands the device over once")
    for waiting in [true, false]:
        var path: String = instance.CampaignSlots.auto_path(instance.campaign_path) if waiting else instance.campaign_path
        check.call(CampaignSave.write(instance.state, waiting, path) == OK, "the survivor can save under the curtain or on the map")
        instance._resume_campaign(false, path)
        check.call(instance.handoff.visible and not instance.board.is_visible_in_tree() and instance.handoff_label.text.contains("Green"),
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
        var choices := Choices.new()
        choices.map = 3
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
