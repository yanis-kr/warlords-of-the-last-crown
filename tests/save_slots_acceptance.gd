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
        DirAccess.remove_absolute(path)
        DirAccess.remove_absolute(path + Slots.BACKUP)
        DirAccess.remove_absolute(path + ".tmp")

static func _recovery(check: Callable, root: String) -> void:
    var game := Game.new()
    game.campaign_id = 82
    var initial := game.snapshot()
    check.call(Save.write(game, false, root) == OK and Slots.catalog(root).size() == 1
        and Slots.unused_id(root, 82) != 82, "old manual slot is readable and reserves its campaign identity")
    var path := Slots.auto_path(root, game.campaign_id)
    check.call(Slots.write(game, true, path) == OK, "write first autosave")
    var manual := FileAccess.get_file_as_bytes(root)
    check.call(game.move_direction(1, Vector2i.RIGHT) and Slots.write(game, true, path) == OK
        and Slots.read(path).state.snapshot() == game.snapshot(), "autosave round-trips the complete deterministic snapshot")
    var staged := FileAccess.open(path + ".tmp", FileAccess.WRITE)
    staged.store_32(0)
    staged.close()
    check.call(Slots.catalog(root).size() == 2 and Slots.read(path).state.snapshot() == game.snapshot(),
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
    var other := Game.new(2, 44)
    other.campaign_id = Slots.unused_id(root, 82)
    var second := Slots.manual_path(root, other.campaign_id)
    check.call(second != root and Slots.write(other, false, second) == OK
        and Slots.write(other, true, Slots.auto_path(root, other.campaign_id)) == OK
        and Slots.catalog(root).size() == 4 and FileAccess.get_file_as_bytes(root) == manual,
        "two campaigns retain four independent slots even after an ID collision")

static func _turns(check: Callable, tree: SceneTree, root: String) -> void:
    var main = await Shared._scene(tree)
    main.campaign_path = root
    main._start_chosen_campaign(Shared._shared(0))
    var auto := Slots.auto_path(root, main.state.campaign_id)
    check.call(Slots.read(auto).state.snapshot() == main.state.snapshot() and not FileAccess.file_exists(root),
        "campaign starts with a snapshot before the first private handoff")
    main.ready_button.pressed.emit()
    main._save_campaign(false, func(_message: String) -> void: pass)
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
    check.call(main.confirm_dialog.visible and main.confirm_dialog.message.text.contains("newer autosave from day 2")
        and main.state.snapshot() == untouched, "the start screen asks before an older manual save puts a newer autosave at risk")
    main.confirm_dialog.cancel_button.pressed.emit()
    var row: Button = main.start_menu.find_child("Restore0", true, false)
    check.call(row.accessibility_name.begins_with("Autosave") and row.accessibility_name.contains("Week 1")
        and row.accessibility_name.contains("Day 2") and row.accessibility_name.contains("Blue Kingdom")
        and row.accessibility_name.contains("UTC") and row.accessibility_name.contains("Campaign "),
        "Continue Game lists type, campaign, week, day, active seat and timestamp")
    row.pressed.emit()
    check.call(not main.confirm_dialog.visible and main.handoff.visible and not main.board.is_visible_in_tree()
        and main.state.snapshot() == morning.state.snapshot(),
        "reopened autosave keeps the board private and all state intact")
    main.ready_button.pressed.emit()
    main.new_day_report.done.pressed.emit()
    main._open_slots(false)
    Shared._press(main, "Restore1")
    check.call(main.confirm_dialog.visible and not main.confirm_dialog.message.text.contains("since the last save"),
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
    main.confirm_dialog.confirm_button.pressed.emit()
    check.call(main.state.snapshot() == Save.read(root).state.snapshot() and main.handoff.visible,
        "confirmed restore opens the selected manual slot behind its own curtain")
    main.unconfirmed_slots[auto] = main.write_revision
    main._resume_campaign(false, auto)
    check.call(main._has_unsaved_progress(), "an unconfirmed browser autosave is not treated as safe on restore")
    main._resume_campaign(false, root)
    check.call(not main._has_unsaved_progress(), "a failed autosave does not taint an independent confirmed manual save")
    main._write_campaign(false, func(_message: String) -> void: pass, null)
    main._open_slots(false)
    var latest: int = main.start_menu.slots.find_custom(func(entry: Dictionary) -> bool: return entry.path == root)
    Shared._press(main, "Restore%d" % latest)
    check.call(latest == 0 and not main.confirm_dialog.visible, "a manual save newer than the autosave restores without a question")
    main.free()
