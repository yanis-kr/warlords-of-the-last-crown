extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const Slots = preload("res://scripts/core/campaign_slots.gd")
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const Shared = preload("res://tests/hot_seat_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var root := "user://test-slots-%d.save" % Time.get_ticks_usec()
    _recovery(check, root)
    _clear(root)
    await _turns(check, tree, root)
    _clear(root)

static func _clear(root: String) -> void:
    for path in Slots.paths(root):
        for suffix in ["", Slots.BACKUP, ".tmp", Slots.BACKUP + ".tmp"]:
            DirAccess.remove_absolute(path + suffix)

static func _statuses(root: String) -> Array:
    return Slots.catalog(root).map(func(entry: Dictionary) -> String: return entry.status)

static func _recovery(check: Callable, root: String) -> void:
    var game := Game.new()
    game.campaign_id = 82
    var initial := game.snapshot()
    check.call(not Slots.any_exists(root) and _statuses(root) == ["empty", "empty", "empty", "empty"],
        "a new device lists one empty autosave and three empty slots")
    check.call(Save.write(game, false, root) == OK and _statuses(root) == ["empty", "saved", "empty", "empty"]
        and Slots.newest(Slots.catalog(root)).slot == 1, "the single save of released versions is Slot 1")
    var path := Slots.auto_path(root)
    check.call(Slots.write(game, true, path) == OK, "write first autosave")
    var manual := FileAccess.get_file_as_bytes(root)
    check.call(game.move_direction(1, Vector2i.RIGHT) and Slots.write(game, true, path) == OK
        and Slots.read(path).state.snapshot() == game.snapshot(), "autosave round-trips the complete deterministic snapshot")
    var staged := FileAccess.open(path + ".tmp", FileAccess.WRITE)
    staged.store_32(0)
    staged.close()
    check.call(_statuses(root) == ["saved", "saved", "empty", "empty"] and Slots.read(path).state.snapshot() == game.snapshot(),
        "an interrupted write leaves the committed generation intact and is never listed")
    var broken := FileAccess.open(path, FileAccess.WRITE)
    broken.store_32(0)
    broken.close()
    var recovered := Slots.read(path)
    check.call(recovered.error == OK and recovered.get("recovered", false) and recovered.state.snapshot() == initial
        and recovered.awaiting_handoff and FileAccess.get_file_as_bytes(root) == manual,
        "corruption recovers the previous autosave without touching the manual slot")
    check.call(Slots.write(game, false, path) == OK and Save.read(path + Slots.BACKUP).state.snapshot() == initial,
        "a damaged primary never rotates over the good copy")
    var unreadable := FileAccess.open(Slots.slot_path(root, 3), FileAccess.WRITE)
    unreadable.store_32(0)
    unreadable.close()
    check.call(_statuses(root) == ["saved", "saved", "empty", "unreadable"], "a slot that cannot be read is not called empty")
    _keeping(check, root)

static func _keeping(check: Callable, root: String) -> void:
    _clear(root)
    var game := Game.new()
    game.campaign_id = 90
    var auto := Slots.auto_path(root)
    check.call(Slots.write(game, true, auto) == OK and Slots.unkept_autosave(root).is_empty(), "a campaign on its first day is not worth a question")
    game.day = 5
    check.call(Slots.write(game, true, auto) == OK and Slots.unkept_autosave(root).day == 5, "an autosave from day 5 in no slot is")
    var other := Game.new()
    other.campaign_id = 91
    check.call(Slots.write(other, false, Slots.slot_path(root, 2)) == OK and not Slots.unkept_autosave(root).is_empty(),
        "another campaign in a slot does not protect it")
    var slot := Slots.slot_path(root, 3)
    check.call(Slots.keep_autosave(root, slot) == OK and Slots.unkept_autosave(root).is_empty()
        and Slots.read(slot).state.snapshot() == game.snapshot() and Slots.read(slot).awaiting_handoff
        and Slots.read(slot).stamp == Slots.read(auto).stamp, "keeping it copies the whole save, its time and its handoff")
    game.day = 6
    check.call(Slots.write(game, true, auto) == OK and Slots.unkept_autosave(root).day == 6, "later progress is at risk again")
    game.day = 3
    check.call(Slots.write(game, false, slot) == OK and Slots.unkept_autosave(root).get("day") == 6, "an earlier day saved later does not protect it")
    game.day = 6
    game._finish_victory(1, Game.CampaignOutcome.STEEL)
    check.call(Slots.write(game, false, auto) == OK and Slots.unkept_autosave(root).is_empty(), "a finished campaign is not")

static func _turns(check: Callable, tree: SceneTree, root: String) -> void:
    var main = await Shared._scene(tree)
    main.campaign_path = root
    main._start_chosen_campaign(Shared._shared(0))
    var auto := Slots.auto_path(root)
    check.call(Slots.read(auto).state.snapshot() == main.state.snapshot() and not FileAccess.file_exists(root),
        "campaign starts with a snapshot before the first private handoff")
    main.ready_button.pressed.emit()
    main._save_campaign(false, func(_message: String) -> void: pass)
    main.confirm_dialog.choices.get_node("SaveSlot1").pressed.emit()
    var manual := FileAccess.get_file_as_bytes(root)
    var initial := FileAccess.get_file_as_bytes(auto)
    main._end_turn()
    check.call(main.reward_panel.visible and FileAccess.get_file_as_bytes(auto) == initial,
        "a pending End Turn warning does not overwrite the autosave")
    main.reward_choices.find_child("EndTurnConfirm", true, false).pressed.emit()
    var orange := Slots.read(auto)
    check.call(main.handoff.visible and orange.awaiting_handoff and orange.state.player == 2
        and orange.state.snapshot() == main.state.snapshot(), "autosave follows the incoming private seat")
    main.ready_button.pressed.emit()
    Shared._end_turn(main)
    var morning := Slots.read(auto)
    check.call(morning.state.player == 1 and morning.state.day == 2 and not morning.state.daily_report(1, false).is_empty()
        and FileAccess.get_file_as_bytes(root) == manual, "two handoffs preserve manual bytes and pending daily receipt")
    main.free()
    main = load("res://scenes/main.tscn").instantiate()
    main.campaign_path = root
    tree.root.add_child(main)
    await tree.process_frame
    Shared._press(main, "ResumeCampaign")
    var untouched: Dictionary = main.state.snapshot()
    Shared._press(main, "Restore1")
    check.call(main.confirm_dialog.visible and main.confirm_dialog.message.text.contains("(day 2, ")
        and main.state.snapshot() == untouched, "the start screen asks before an older manual save puts a newer autosave at risk")
    main.confirm_dialog.cancel_button.pressed.emit()
    var row: Button = main.start_menu.find_child("Restore0", true, false)
    check.call(row.accessibility_name.begins_with("Autosave") and row.accessibility_name.contains("Week 1")
        and row.accessibility_name.contains("Day 2") and row.accessibility_name.contains("Blue Kingdom")
        and row.accessibility_name.contains("UTC") and row.accessibility_name.contains("Campaign ")
        and main.start_menu.find_child("Restore2", true, false).disabled and main.start_menu.find_child("Restore3", true, false).text.contains("Empty"),
        "Continue Game lists type, campaign, week, day, active seat and timestamp")
    row.pressed.emit()
    check.call(not main.confirm_dialog.visible and main.handoff.visible and not main.board.is_visible_in_tree()
        and main.state.snapshot() == morning.state.snapshot(),
        "reopened autosave keeps the board private and all state intact")
    main.ready_button.pressed.emit()
    main.new_day_report.done.pressed.emit()
    main._open_slots(false)
    Shared._press(main, "Restore1")
    check.call(main.confirm_dialog.visible and main.confirm_dialog.message.text.contains("(day 2, "),
        "a saved running campaign still warns about its newer autosave")
    main.confirm_dialog.cancel_button.pressed.emit()
    main.state.move_direction(1, Vector2i.RIGHT)
    var current: Dictionary = main.state.snapshot()
    main._open_slots(false)
    Shared._press(main, "Restore1")
    check.call(main.confirm_dialog.visible and main.state.snapshot() == current, "restore asks before discarding progress")
    main.confirm_dialog.cancel_button.pressed.emit()
    check.call(main.state.snapshot() == current, "cancel restore preserves the running campaign")
    Shared._press(main, "Restore1")
    check.call(main.confirm_dialog.choices.get_child_count() == 0 and main.confirm_dialog.message.text == "Your current progress will be lost.",
        "loading offers no slots, only a plain question (#910)")
    var listed: Array = main._semantic_entries().map(func(entry: Dictionary) -> String: return entry.name)
    check.call(listed == ["Yes", "No"],
        "the web page lists every answer: %s" % [listed])
    check.call(_is_default(main.confirm_dialog, main.confirm_dialog.cancel_button), "restoring still defaults to the way back")
    main.confirm_dialog.confirm_button.pressed.emit()
    check.call(not Slots.exists(Slots.slot_path(root, 2)), "loading writes no other slot")
    check.call(main.state.snapshot() == Save.read(root).state.snapshot() and main.handoff.visible,
        "confirmed restore opens the selected manual slot behind its own curtain")
    main.unconfirmed_slots[auto] = main.write_revision
    main._resume_campaign(false, auto)
    check.call(main._has_unsaved_progress(), "an unconfirmed browser autosave is not treated as safe on restore")
    main._resume_campaign(false, root)
    check.call(not main._has_unsaved_progress(), "a failed autosave does not taint an independent confirmed manual save")
    main._write_campaign(false, func(_message: String) -> void: pass, null, root)
    main._write_campaign(false, func(_message: String) -> void: pass, null, auto)
    main._open_slots(false)
    Shared._press(main, "Restore1")
    check.call(not main.confirm_dialog.visible, "nothing at risk, nothing asked")
    main.ready_button.pressed.emit()
    await _new_campaign(check, tree, main, root)
    main.free()

## The default answer has the focus and is the only gold one.
static func _is_default(dialog, answer: Button) -> bool:
    var gold: Color = answer.get_theme_stylebox("normal").bg_color
    return answer.has_focus() and dialog.buttons().all(func(button: Button) -> bool:
        return button == answer or button.get_theme_stylebox("normal").bg_color != gold)

## The one autosave belongs to whoever plays, so a new campaign asks about the old one first.
static func _new_campaign(check: Callable, tree: SceneTree, main, root: String) -> void:
    var old := Game.new()
    old.campaign_id = 95
    old.day = 9
    var auto := Slots.auto_path(root)
    check.call(Slots.write(old, false, auto) == OK, "a campaign of day 9 is only in the autosave")
    var bytes := FileAccess.get_file_as_bytes(auto)
    var before: Dictionary = main.state.snapshot()
    main._open_main_menu()
    main._request_chosen_campaign(Shared._shared(0))
    var dialog = main.confirm_dialog
    check.call(dialog.visible and dialog.message.text.contains("day 9") and dialog.choices.get_child_count() == 4
        and dialog.choices.get_node("SaveSlot1").text.begins_with("Keep in Slot 1 · Day ") and dialog.choices.get_node("SaveSlot3").text == "Keep in Slot 3 · Empty",
        "a new campaign offers to keep the old one")
    check.call(_is_default(dialog, dialog.choices.get_node("WithoutKeeping")), "starting without keeping it is the default answer (#859)")
    dialog.cancel_button.pressed.emit()
    dialog.wait("Saving")
    dialog.cancel()
    check.call(dialog.visible and dialog.buttons().is_empty(), "waiting for the browser cannot be dismissed")
    for keycode: Key in [KEY_TAB, KEY_DOWN, KEY_TAB, KEY_ENTER]:
        var press := InputEventKey.new()
        press.keycode = keycode
        press.pressed = true
        tree.root.push_input(press)
    check.call(tree.root.gui_get_focus_owner() == null and dialog.visible, "nor can the keyboard reach what is behind it")
    dialog.done()
    check.call(not dialog.visible, "and ends by itself")
    var size := tree.root.size
    for window: Vector2i in [Vector2i(390, 664), Vector2i(320, 568), Vector2i(844, 390), Vector2i(1280, 720)]:
        tree.root.size = window
        await tree.process_frame
        main._request_chosen_campaign(Shared._shared(0))
        await tree.process_frame
        await tree.process_frame
        check.call(main.get_viewport_rect().encloses(dialog._panel.get_global_rect()),
            "%s: every answer is on the screen (%s in %s)" % [window, dialog._panel.get_global_rect(), main.get_viewport_rect()])
        dialog.cancel_button.pressed.emit()
    tree.root.size = size
    await tree.process_frame
    check.call(FileAccess.get_file_as_bytes(auto) == bytes and main.state.snapshot() == before, "Back starts nothing")
    main._request_chosen_campaign(Shared._shared(0))
    dialog.choices.get_node("SaveSlot1").pressed.emit()
    check.call(dialog.visible and dialog.confirm_button.visible and FileAccess.get_file_as_bytes(auto) == bytes, "a filled slot asks before it is replaced")
    dialog.cancel_button.pressed.emit()
    main._request_chosen_campaign(Shared._shared(0))
    dialog.choices.get_node("SaveSlot3").pressed.emit()
    check.call(not dialog.visible and Slots.read(Slots.slot_path(root, 3)).state.snapshot() == old.snapshot()
        and Slots.read(auto).state.campaign_id == main.state.campaign_id and main.state.campaign_id not in [0, 95],
        "the old campaign is in Slot 3 and the new one has the autosave")
