extends RefCounted

## The Tip of the day (#889): which one a day shows, that it is true on its map, how it opens day 1 and how it is hidden.
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const DailyTips = preload("res://scripts/ui/daily_tips.gd")
const Game = preload("res://scripts/core/game_state.gd")
const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var before := DailyTips.override
    _choice(check)
    _facts(check)
    _preference(check)
    DailyTips.override = -1  # the saved choice decides, as in the game
    await _first_player(check, tree)
    await _unread(check, tree)
    await _computer_first(check, tree)
    await _hot_seat(check, tree)
    await _tutorials(check, tree)
    for css: Vector2 in [Vector2(375, 667), Vector2(320, 568), Vector2(667, 375), Vector2(1280, 720)]:
        await _layout(check, tree, css)
    DailyTips.override = before

static func _choice(check: Callable) -> void:
    for map: String in Choices.MAP_SCENARIOS + [Game.SMALL]:
        var opening := DailyTips.opening(map)
        var general := DailyTips.general(map)
        var last := ""
        var whole := true
        for day in range(1, 101):
            var tip := DailyTips.for_day(day, map)
            whole = whole and not tip.is_empty() and tip != last and not ["%d", "%s", "%%"].any(tip.contains) and tip == DailyTips.for_day(day, map)
            last = tip
        check.call(whole, "%s: a hundred days each have a tip, never the one of the day before" % map)
        check.call(DailyTips.for_day(1, map) == opening[0] and DailyTips.for_day(opening.size(), map) == opening.back()
            and DailyTips.for_day(opening.size() + 1, map) == general[0]
            and DailyTips.for_day(opening.size() + general.size() + 1, map) == general[0],
            "%s: the opening tips come first, then the general ones go round" % map)

## A tip names only what its map has, and its numbers are the engine's.
static func _facts(check: Callable) -> void:
    for index in Choices.MAPS.size():
        var map: String = Choices.MAP_SCENARIOS[index]
        var game := Game.new(1, 7, map)
        var text := "\n".join(DailyTips.opening(map) + DailyTips.general(map))
        check.call(text.contains("nearby settlement") == not game.hamlets.is_empty(), "%s: day 1 warns about a target the map has" % map)
        var names := game.locations.values().map(func(site: Dictionary) -> String: return str(site.get("name", "")))
        check.call(text.contains("Piles of gold") == names.has(Game.GoldPiles.NAME), "%s: gold piles are named where they lie" % map)
        check.call(names.has("Dragon Lair") and game.locations.values().any(func(site: Dictionary) -> bool: return site.get("fragment", false))
            and not game._towers.is_empty(), "%s has the lair, obelisks and watchtowers of the tips" % map)
        check.call(text.contains("news that a rival is forging") == (map == Game.EXTRA_SMALL)
            and text.contains("Ancient Forge") == (map != Game.EXTRA_SMALL), "%s: the Crown is forged the way the tip says" % map)
    var start: Dictionary = Game.new().factions[1]
    var hire: int = start.capital.production.spearmen.reserve * Game.Production.LINES.spearmen.price
    check.call(start.gold >= hire + Game.Construction.BUILDINGS["Archery Range"].cost and start.capital.buildings.has("Barracks"),
        "the advice of day 1 can be paid for on day 1")
    for line: Dictionary in Game.Production.LINES.values():
        check.call(line.cap == 2 * line.batch, "a %s holds two deliveries" % line.building)
    check.call(Game.Movement.TROOPS.cavalry.points == 2 * Game.Movement.TROOPS.spearmen.points
        and Game.Movement.GROUND_COSTS[Game.Movement.Terrain.GRASSLAND] == 2 * Game.Movement.GROUND_COSTS[Game.Movement.Terrain.ROAD],
        "Cavalry is twice as fast as Spearmen, and roads cost half")
    var numbers := {"A Market": ["250", "50", "5"], "A hero alone": ["12", "8"], "Dragons": ["1000", "70"]}
    var all := DailyTips.opening(Game.STANDARD) + DailyTips.general(Game.STANDARD)
    for words: String in numbers:
        var tip: String = all.filter(func(line: String) -> bool: return line.begins_with(words))[0]
        var found := RegEx.create_from_string("\\d+").search_all(tip).map(func(hit: RegExMatch) -> String: return hit.get_string())
        check.call(found == numbers[words], "the numbers of the tip are right: %s" % tip)

static func _preference(check: Callable) -> void:
    var path := _path("cfg")
    DailyTips.override = -1
    check.call(DailyTips.enabled(path), "tips are on until the player turns them off")
    var other := ConfigFile.new()
    other.set_value("sound", "effects", false)
    other.save(path)
    DailyTips.save(false, path)
    other.load(path)
    check.call(not DailyTips.enabled(path) and other.get_value("sound", "effects") == false, "Off is remembered beside the other settings")
    DailyTips.save(true, path)
    check.call(DailyTips.enabled(path), "and On again")
    DirAccess.remove_absolute(path)

static func _path(kind: String) -> String:
    return "user://test-tips-%d.%s" % [Time.get_ticks_usec(), kind]

static func _scene(tree: SceneTree):
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = _path("save")
    instance.show_campaign_introduction = false
    tree.root.add_child(instance)
    await tree.process_frame
    instance.start_menu.preference_path = _path("cfg")
    return instance

static func _leave(instance) -> void:
    DirAccess.remove_absolute(instance.start_menu.preference_path)
    instance.free()

static func _tip(instance) -> String:
    var words = instance.new_day_report.rows.find_child("DailyTipText", true, false)
    return words.text if words != null and words.is_visible_in_tree() else ""

static func _only_tip(instance) -> bool:
    var report = instance.new_day_report
    return report.visible and not instance.board.is_visible_in_tree() and report.rows.get_child_count() == 2 \
        and _tip(instance) == DailyTips.for_day(1, instance.state.scenario_id) and report.done.has_focus()

static func _end_turn(instance) -> void:
    instance._end_turn()
    var confirm: Button = instance.reward_choices.find_child("EndTurnConfirm", true, false)
    if instance.reward_panel.visible and confirm != null:
        confirm.pressed.emit()

static func _until_report(instance, tree: SceneTree) -> void:
    for frame in 1200:
        if instance.new_day_report.visible:
            return
        await tree.create_timer(0.02).timeout

static func _first_player(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_chosen_campaign(Choices.new())
    var report = instance.new_day_report
    check.call(_only_tip(instance) and report.heading.text.begins_with("Day 1"), "a new campaign opens with its tip and no empty news")
    var saved: Dictionary = instance.state.snapshot()
    report.done.pressed.emit()
    check.call(instance.board.is_visible_in_tree() and not report.visible, "Continue leads to the map")
    check.call(instance.state.snapshot() == saved and not str(saved).contains("rush at your rival"), "the tip is not part of the campaign")
    instance._write_campaign(false, func(_message: String) -> void: pass, null, instance.campaign_path)
    instance._resume_campaign(false, instance.campaign_path)
    check.call(not report.visible and instance.board.is_visible_in_tree(), "resuming day 1 does not show the tip again")

    _end_turn(instance)
    await _until_report(instance, tree)
    var kinds: Array = report.rows.get_children().map(func(row: Control) -> String:
        return row.text if row is Label else str(row.name))
    check.call(_tip(instance) == DailyTips.for_day(2, instance.state.scenario_id) and kinds.count("DailyTip") == 1
        and kinds.find("DailyTip") < kinds.find("Gold"), "day 2 shows its tip once, above the treasury: %s" % [kinds])
    var hide_tips: Button = report.rows.find_child("HideTips", true, false)
    hide_tips.grab_focus()
    hide_tips.pressed.emit()
    check.call(_tip(instance).contains("Settings") and not hide_tips.visible and report.done.has_focus()
        and not DailyTips.saved(instance.start_menu.preference_path), "Hide tips works at once, says where to undo it and is remembered")
    report.done.pressed.emit()
    _end_turn(instance)
    await _until_report(instance, tree)
    check.call(instance.state.day == 3 and _tip(instance).is_empty() and report.rows.find_child("DailyTip", true, false) == null,
        "the next report has no tip")
    report.done.pressed.emit()

    var settings = instance.start_menu
    settings._show("settings")
    check.call(settings.find_child("TipsOff", true, false).button_pressed, "Settings knows that tips are off")
    instance.start_menu.hide()
    instance._start_chosen_campaign(Choices.new())
    check.call(not report.visible and instance.board.is_visible_in_tree(), "without tips day 1 opens on the map")
    settings._show("settings")
    settings.find_child("TipsOn", true, false).button_pressed = true
    check.call(DailyTips.saved(settings.preference_path), "Settings turns the tips on")
    settings.hide()
    instance._restart_campaign(Game.EXTRA_SMALL, 1)
    check.call(_only_tip(instance), "and the next campaign opens with one")
    report.done.pressed.emit()
    instance._restart_campaign(Game.EXTRA_SMALL, 1)
    check.call(_only_tip(instance), "so does the same campaign started again")
    _leave(instance)

## Closed before Continue: the campaign's first autosave opens with the tip that was not read.
static func _unread(check: Callable, tree: SceneTree) -> void:
    for players in [1, 2]:
        var instance = await _scene(tree)
        var choices := Choices.new()
        choices.share(players)
        instance._start_chosen_campaign(choices)
        instance._write_campaign(true, func(_message: String) -> void: pass, null, instance.campaign_path)
        instance.new_day_report.hide()
        instance._resume_campaign(false, instance.campaign_path)
        if instance.handoff.visible:
            instance.ready_button.pressed.emit()
        check.call(instance.state.player == 1 and _only_tip(instance), "%d player(s): a first tip that was not read is shown on resuming" % players)
        _leave(instance)

static func _computer_first(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    var choices := Choices.new()
    choices.set_people([2])  # Blue, a computer, moves first
    instance._start_chosen_campaign(choices)
    check.call(not instance.new_day_report.visible, "no tip while the rival opens")
    await _until_report(instance, tree)
    check.call(instance.state.day == 1 and instance.state.player == 2 and not _tip(instance).is_empty()
        and _tip(instance) == DailyTips.for_day(1, instance.state.scenario_id), "the tip follows the rival's first turn")
    _leave(instance)

static func _hot_seat(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    var choices := Choices.new()
    choices.share(2)
    instance._start_chosen_campaign(choices)
    for player in [1, 2]:
        check.call(instance.handoff.visible and not instance.new_day_report.visible, "no tip before player %d presses Ready" % player)
        if player == 2:
            instance._write_campaign(true, func(_message: String) -> void: pass, null, instance.campaign_path)
            instance._resume_campaign(false, instance.campaign_path)
        instance.ready_button.pressed.emit()
        check.call(instance.state.player == player and _only_tip(instance), "player %d starts with the tip, also from the pass screen of a save" % player)
        instance.new_day_report.done.pressed.emit()
        check.call(instance.board.is_visible_in_tree(), "then with the map")
        _end_turn(instance)
    _leave(instance)

static func _tutorials(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_guided_tutorial()
    await tree.process_frame
    check.call(not instance.new_day_report.visible, "the Guided Tutorial opens without a tip")
    instance.state.end_turn(1)
    instance.state.end_turn(2)
    instance._accept_handoff()
    check.call(instance.new_day_report.visible and _tip(instance).is_empty(), "and its reports have none")
    _leave(instance)

## The longest tip in a busy report: Hide tips can be touched, every word shows, Continue stays on screen.
static func _layout(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var report := NewDayReport.new()
    report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tree.root.add_child(report)
    await tree.process_frame
    var tips := DailyTips.opening(Game.STANDARD) + DailyTips.general(Game.STANDARD)
    tips.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
    var gate := Vector2i(6, 2)
    var events := []
    for index in 6:
        events.append({"tile": Vector2i(4 + index, 4), "day": 8, "captured": false})
    report.open({"turn": Vector2i(1, 8), "gold_received": 125, "treasury": 450, "income": {gate: 125}, "events": events,
        "settlements": {gate: {"building": "market"}}}, "Blue Kingdom", {gate: "Capital"}, {}, {"tip": tips[0]})
    for frame in 4:
        await tree.process_frame
    var screen := tree.root.get_visible_rect()
    var point := screen.size.x / css.x
    var card: Control = report.rows.find_child("DailyTip", true, false)
    var words: Label = card.find_child("DailyTipText", true, false)
    var hide_tips: Button = card.find_child("HideTips", true, false)
    check.call(screen.encloses(report.done.get_global_rect()) and report.done.size.y >= 43.9 * point, "%s: Continue stays on screen" % css)
    check.call(hide_tips.size.y >= 43.9 * point and hide_tips.size.x >= 43.9 * point, "%s: Hide tips can be touched" % css)
    check.call(card.get_global_rect().encloses(words.get_global_rect()) and words.get_visible_line_count() == words.get_line_count()
        and card.get_global_rect().end.x <= screen.end.x, "%s: the longest tip is whole" % css)
    check.call(card.size.y <= words.size.y + hide_tips.size.y + 40.0 * point and words.size.y <= words.get_line_count() * words.get_line_height() + 12.0 * point,
        "%s: the tip's plate has no empty room (%s, %s, %s)" % [css, card.size, words.size, hide_tips.size])
    report.free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
