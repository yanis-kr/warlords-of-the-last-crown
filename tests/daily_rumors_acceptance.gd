extends RefCounted

## Rumors (#899): what they tell and what they leave out, how they survive a save, and how they are shown and hidden.
const Choices = preload("res://scripts/ui/campaign_choices.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const DailyRumors = preload("res://scripts/ui/daily_rumors.gd")
const DailyTips = preload("res://scripts/ui/daily_tips.gd")
const Game = preload("res://scripts/core/game_state.gd")
const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const Rumors = preload("res://scripts/core/rumors.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    var before := DailyRumors.override
    _changes(check)
    _saves(check)
    _computers(check)
    _words(check)
    _preference(check)
    DailyRumors.override = -1  # the saved choice decides, as in the game
    await _screen(check, tree)
    await _hot_seat(check, tree)
    await _tutorial(check, tree)
    for css: Vector2 in [Vector2(375, 667), Vector2(320, 568), Vector2(667, 375), Vector2(1280, 720)]:
        await _layout(check, tree, css)
    DailyRumors.override = before

## A Standard campaign in which Blue has ended a turn and Orange has gained a city, a relic, a hero and an obelisk.
static func _busy_rival() -> Game:
    var game := Game.new(1, 7, Game.STANDARD)
    game.end_turn(1)
    _give_city(game, 2)
    var army: Dictionary = game.selected_army(2)
    army.heroes[0].backpack.append(game._scenario_relics[0])
    var recruit: Dictionary = army.heroes[0].duplicate(true)
    recruit.id = game._next_hero_id
    recruit.backpack = []
    game._next_hero_id += 1
    army.heroes.append(recruit)
    army.combined_number = 1  # as a merge gives it
    game.factions[2].fragments[Vector2i(1, 1)] = true
    return game

static func _give_city(game: Game, seat: int) -> void:
    for city: Dictionary in game.hamlets.values():
        if city.owner == 0:
            city.owner = seat
            return

static func _to_player(game: Game, seat: int) -> void:
    while true:
        game.end_turn(game.player)
        if game.player == seat:
            return

static func _kinds(rumors: Array, seat: int) -> Array:
    return rumors.filter(func(rumor: Dictionary) -> bool: return rumor.faction == seat) \
        .map(func(rumor: Dictionary) -> String: return "%s %d-%d" % [rumor.kind, rumor.before, rumor.now])

static func _changes(check: Callable) -> void:
    check.call(Game.new(1, 7, Game.STANDARD).rumors(1, false).is_empty(), "nobody has heard anything on the first turn")
    var game := _busy_rival()
    check.call(game.rumors(2, false).is_empty() and game.rumors(1, false).is_empty(),
        "a kingdom's first turn has no rumors, and nobody hears them on another's turn")
    _to_player(game, 1)
    check.call(_kinds(game.rumors(1, false), 2) == ["crown_relics 0-1", "cities 1-2", "heroes 1-2", "obelisks 0-1"]
        and game.rumors(1, false).size() == 4, "every change of the rival is told once, relics first: %s" % [game.rumors(1, false)])
    check.call(game.rumors(1, true).is_empty(), "nothing is told behind the pass screen")
    _give_city(game, 1)
    _to_player(game, 1)
    check.call(game.rumors(1, false).is_empty(), "old changes are not told again, nor what the player did")
    for city: Dictionary in game.hamlets.values():
        if city.owner == 2:
            city.owner = 1  # as the player's own capture would
    _to_player(game, 1)
    check.call(game.rumors(1, false).is_empty(), "what the player took on their own turn is no rumor")
    game.end_turn(1)
    game.selected_army(2).heroes.pop_back()
    game.selected_army(2).heroes[0].backpack.clear()
    _to_player(game, 1)
    check.call(_kinds(game.rumors(1, false), 2) == ["crown_relics 1-0", "heroes 2-1"], "losses are told too")

    game.end_turn(1)
    game.factions[2].armies.clear()
    game.factions[2].capital.owner = 3
    game._evaluate_victory()
    _to_player(game, 1)
    check.call(_kinds(game.rumors(1, false), 2).is_empty() and _kinds(game.rumors(1, false), 3) == ["cities 1-2"]
        and game.eliminations(1, false).size() == 1, "a fall is proclaimed, not rumored")

static func _saves(check: Callable) -> void:
    var path := _path("save")
    var game := _busy_rival()
    _to_player(game, 1)
    CampaignSave.write(game, true, path)
    var read := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(read.error == OK and read.state.rumors(1, false) == game.rumors(1, false) and not game.rumors(1, false).is_empty(),
        "a report that was not read has the same rumors after resuming")
    var old := game.snapshot()
    old.erase("known_kingdoms")
    var resumed := Game.new()
    check.call(resumed.restore_snapshot(old) and resumed.rumors(1, false).is_empty(), "an older save loads without rumors")
    resumed.end_turn(1)
    _give_city(resumed, 2)
    _to_player(resumed, 1)
    check.call(_kinds(resumed.rumors(1, false), 2) == ["cities 2-3"], "and has them a day later")
    for bad: Variant in [[], {9: {}}, {1: []}, {1: {2: {}}}, {1: {2: {"crown_relics": 0, "cities": "2", "heroes": 1, "obelisks": 0}}},
            {1: {2: {"crown_relics": 0, "cities": -1, "heroes": 1, "obelisks": 0}}}]:
        var broken := game.snapshot()
        broken.known_kingdoms = bad
        check.call(not Game.new().restore_snapshot(broken), "damaged totals are refused: %s" % [bad])

## Real turns of computer kingdoms: the rumors are exactly the difference between two looks at the World screen.
static func _computers(check: Callable) -> void:
    var game := Game.new(1, 7, Game.STANDARD)
    for seat: int in game.factions:
        if seat != 1:
            game.ai_difficulties[seat] = Game.AiDifficulty.NORMAL
    var told := 0
    var exact := true
    for turn in 8:
        var before := Rumors.observe(game.kingdom_status(1, false))
        game.end_turn(1)
        while game.is_computer_turn():
            ComputerOpponent.play_turn(game)
        if game.campaign_outcome != Game.CampaignOutcome.ONGOING or game.player != 1:
            break
        var after := Rumors.observe(game.kingdom_status(1, false))
        for rumor: Dictionary in game.rumors(1, false):
            told += 1
            exact = exact and rumor.before == before[rumor.faction][rumor.kind] and rumor.now == after[rumor.faction][rumor.kind]
            exact = exact and not DailyRumors.line(rumor, game.faction_label(rumor.faction)).contains("%")
    check.call(told > 0 and exact and not game._known_kingdoms.has(2), "computer kingdoms cause %d rumors in 8 days and keep none" % told)

static func _words(check: Callable) -> void:
    var say := func(kind: String, before: int, now: int) -> String:
        return DailyRumors.line({"faction": 2, "kind": kind, "before": before, "now": now}, "Blue Kingdom")
    check.call(say.call("cities", 2, 3) == "The Blue Kingdom has taken its third city."
        and say.call("crown_relics", 1, 2) == "The Blue Kingdom has secured its second Crown relic."
        and say.call("cities", 1, 3) == "The Blue Kingdom has taken 2 cities and holds 3."
        and say.call("cities", 10, 11) == "The Blue Kingdom has taken another city and holds 11."
        and say.call("cities", 3, 2) == "The Blue Kingdom has lost a city and holds 2."
        and say.call("heroes", 3, 1) == "The Blue Kingdom has lost 2 heroes and has 1 left."
        and say.call("crown_relics", 1, 0) == "The Blue Kingdom no longer holds a Crown relic.", "rumors read well")
    var whole := true
    for kind: String in Rumors.KINDS:
        for before in 13:
            for now in 13:
                if now != before and (now > before or kind != "obelisks"):
                    var words: String = say.call(kind, before, now)
                    whole = whole and words.begins_with("The Blue Kingdom ") and words.ends_with(".") and not words.contains("%")
    check.call(whole, "every change has its words")

static func _preference(check: Callable) -> void:
    var path := _path("cfg")
    DailyRumors.override = -1
    check.call(DailyRumors.enabled(path), "rumors are on until the player turns them off")
    DailyRumors.save(false, path)
    check.call(not DailyRumors.enabled(path) and DailyTips.saved(path), "Off is remembered and leaves the tips on")
    DailyTips.save(false, path)
    DailyRumors.save(true, path)
    check.call(DailyRumors.enabled(path) and not DailyTips.saved(path), "and the other way round")
    DirAccess.remove_absolute(path)

static func _path(kind: String) -> String:
    return "user://test-rumors-%d.%s" % [Time.get_ticks_usec(), kind]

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

static func _shown(instance) -> Array:
    return instance.new_day_report.rows.find_children("DailyRumorsText*", "Label", true, false) \
        .filter(func(words: Label) -> bool: return words.is_visible_in_tree()).map(func(words: Label) -> String: return words.text)

static func _screen(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance.state = _busy_rival()
    _to_player(instance.state, 1)
    instance._accept_handoff()
    var report = instance.new_day_report
    var kinds: Array = report.rows.get_children().map(func(row: Control) -> String:
        return row.text if row is Label else str(row.name))
    check.call(_shown(instance).size() == 4 and _shown(instance)[1] == "The Orange Kingdom has taken its second city.",
        "the report tells the rumors: %s" % [_shown(instance)])
    check.call(kinds.count("Rumors") == 1 and kinds.find("DailyRumors") < kinds.find("Gold") and report.done.has_focus(),
        "in one card above the treasury: %s" % [kinds])
    var hide_rumors: Button = report.rows.find_child("HideRumors", true, false)
    hide_rumors.grab_focus()
    hide_rumors.pressed.emit()
    var path: String = instance.start_menu.preference_path
    check.call(_shown(instance) == ["Rumors are off. You can turn them on in Settings."] and not hide_rumors.visible
        and report.done.has_focus() and not DailyRumors.saved(path) and DailyTips.saved(path), "Hide rumors works at once and is remembered")
    report.done.pressed.emit()
    instance.state.end_turn(1)
    _give_city(instance.state, 2)
    _to_player(instance.state, 1)
    instance._accept_handoff()
    check.call(report.visible and _shown(instance).is_empty(), "the next report has none")
    report.done.pressed.emit()
    var settings = instance.start_menu
    settings._show("settings")
    check.call(settings.find_child("RumorsOff", true, false).button_pressed, "Settings knows that rumors are off")
    settings.find_child("RumorsOn", true, false).button_pressed = true
    check.call(DailyRumors.saved(path), "and turns them on")
    settings.hide()
    _to_player(instance.state, 1)
    instance._accept_handoff()
    check.call(report.visible and report.rows.find_child("DailyRumors", true, false) == null, "a day without changes has no card")
    _leave(instance)

static func _hot_seat(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    var choices := Choices.new()
    choices.players = 2
    instance._start_chosen_campaign(choices)
    instance.state.end_turn(1)
    instance.state.factions[2].fragments[Vector2i(1, 1)] = true
    instance.state.end_turn(2)
    instance._begin_handoff()
    check.call(instance.handoff.visible and not instance.new_day_report.visible, "no rumors before the player presses Ready")
    instance._write_campaign(true, func(_message: String) -> void: pass, null, instance.campaign_path)
    instance._resume_campaign(false, instance.campaign_path)
    instance.ready_button.pressed.emit()
    check.call(_shown(instance) == ["The Orange Kingdom has found its first obelisk."], "then they hear of the other, also from a save")
    _leave(instance)

static func _tutorial(check: Callable, tree: SceneTree) -> void:
    var instance = await _scene(tree)
    instance._start_guided_tutorial()
    await tree.process_frame
    instance.state.end_turn(1)
    instance.state.factions[2].fragments[Vector2i(1, 1)] = true
    instance.state.end_turn(2)
    instance._accept_handoff()
    check.call(not instance.state.rumors(1, false).is_empty() and instance.new_day_report.visible and _shown(instance).is_empty(),
        "the Guided Tutorial tells no rumors")
    _leave(instance)

## Many long rumors with a tip: every word shows, the button can be touched, Continue stays on screen.
static func _layout(check: Callable, tree: SceneTree, css: Vector2) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(css)
    tree.root.content_scale_size = UiStyle.canvas_size(css)
    var report := NewDayReport.new()
    report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tree.root.add_child(report)
    await tree.process_frame
    var lines := []
    for kingdom: String in ["Orange Kingdom", "Purple Kingdom", "Green Kingdom"]:
        for kind: String in Rumors.KINDS:
            lines.append(DailyRumors.line({"faction": 2, "kind": kind, "before": 1, "now": 3}, kingdom))
    report.open({"turn": Vector2i(1, 8), "gold_received": 125, "treasury": 450}, "Blue Kingdom", {}, {},
        {"rumors": lines, "tip": DailyTips.for_day(8, Game.STANDARD)})
    for frame in 4:
        await tree.process_frame
    var screen := tree.root.get_visible_rect()
    var point := screen.size.x / css.x
    var card: Control = report.rows.find_child("DailyRumors", true, false)
    var hide_rumors: Button = card.find_child("HideRumors", true, false)
    var words := card.find_children("DailyRumorsText*", "Label", true, false)
    check.call(screen.encloses(report.done.get_global_rect()) and report.done.size.y >= 43.9 * point, "%s: Continue stays on screen" % css)
    check.call(hide_rumors.size.y >= 43.9 * point and hide_rumors.size.x >= 43.9 * point, "%s: Hide rumors can be touched" % css)
    check.call(words.size() == lines.size() and card.get_global_rect().end.x <= screen.end.x and words.all(func(label: Label) -> bool:
        return card.get_global_rect().encloses(label.get_global_rect()) and label.get_visible_line_count() == label.get_line_count()),
        "%s: every rumor is whole" % css)
    report.free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
