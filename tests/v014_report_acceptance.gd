extends RefCounted

## Kingdom Report and battle result, told from the reader's side (#561, #562).

const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const BattleReport = preload("res://scripts/ui/battle_report.gd")
const Battle = preload("res://scripts/core/battle.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const GameState = preload("res://scripts/core/game_state.gd")

const UiStyle = preload("res://scripts/ui/ui_style.gd")

const PLACE := Vector2i(4, 4)

static func run(check: Callable, tree: SceneTree) -> void:
    await _war_news(check, tree)
    await _quiet_cities(check, tree)
    await _battle_banner(check, tree)
    await _no_scrolling(check, tree)
    await _fallen_and_backdrop(check, tree)
    _hired_hero(check)

static func _war_news(check: Callable, tree: SceneTree) -> void:
    var report := NewDayReport.new()
    tree.root.add_child(report)
    var win := Battle.Outcome.ATTACKER_WINS
    var hold := Battle.Outcome.DEFENDER_WINS
    # attacker, defender, outcome, captured, expected title
    for row: Array in [
            [1, 2, win, false, "Victory at Stonegate"], [1, 2, hold, false, "Defeat at Stonegate"],
            [2, 1, win, false, "Defeat at Stonegate"], [2, 1, hold, false, "Victory at Stonegate"],
            [1, 2, Battle.Outcome.MUTUAL_ELIMINATION, false, "Both armies lost at Stonegate"],
            [1, 2, win, true, "Stonegate was captured"], [2, 1, win, true, "Stonegate was lost"]]:
        report.open({"turn": Vector2i(1, 3), "events": [{"tile": PLACE, "day": 2, "attacker": row[0],
            "defender": row[1], "outcome": row[2], "captured": row[3]}]}, "Blue Kingdom", {PLACE: "Stonegate"}, {},
            {"viewer": 1, "factions": {1: "Blue Kingdom", 2: "Orange Kingdom"}})
        var titles: Array = report.rows.find_children("*", "Label", true, false).map(
            func(label: Label) -> String: return label.text)
        check.call(titles.has(row[4]), "the report tells a battle from the reader's side: %s" % row[4])
    for row: Array in [[PLACE + Vector2i(2, 0), "Victory east of Stonegate"],
            [PLACE + Vector2i(0, 3), "Victory south of Stonegate"], [PLACE + Vector2i(-2, -2), "Victory northwest of Stonegate"],
            [PLACE + Vector2i(1, -3), "Victory north of Stonegate"], [PLACE + Vector2i(30, 0), "Victory in the field"]]:
        report.open({"turn": Vector2i(1, 3), "levelups": [7], "events": [{"tile": row[0], "day": 2, "attacker": 1, "defender": 2,
            "outcome": win, "captured": false}]}, "Blue Kingdom", {PLACE: "Stonegate", PLACE + Vector2i(5, 5): "Farhold"}, {7: "Mira"},
            {"viewer": 1, "factions": {1: "Blue Kingdom", 2: "Orange Kingdom"}})
        var told := _titles(report)
        check.call(told.has(row[1]) and told.find("Mira can level up") > told.find(row[1])
            and told.find("Mira can level up") < told.find("Gold"), "%s; a waiting level-up comes before the gold" % row[1])
    report.queue_free()
    await tree.process_frame

static func _titles(report: Control) -> Array:
    return report.rows.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)

## Only completions open a city. All credits belong to the treasury.
static func _quiet_cities(check: Callable, tree: SceneTree) -> void:
    var report := NewDayReport.new()
    tree.root.add_child(report)
    var gates: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4)]
    var names := {gates[0]: "Ashby", gates[1]: "Birch", gates[2]: "Corby", gates[3]: "Dale"}
    var receipt := {"turn": Vector2i(1, 9), "income": {gates[0]: 75, gates[1]: 125, gates[2]: 50, gates[3]: 200},
        "settlements": {gates[3]: {"building": "Market"}}}
    var chosen: Array[Vector2i] = []
    report.settlement_selected.connect(func(tile: Vector2i) -> void: chosen.append(tile))
    report.open(receipt, "Blue Kingdom", names, {}, {"viewer": 1, "idle": [gates[2]],
        "construction": {gates[1]: {"building": "Town Hall", "completes_day": 11}}})
    var told := _titles(report)
    check.call(told.has("Dale  +200 gold") and told.has("Corby  +50 gold") and told.has("Market completed")
        and not told.has("Birch: Town Hall ready on Day 11"), "income stays separate from completions")
    for button: Button in report.rows.find_children("*", "Button", true, false):
        button.pressed.emit()
    check.call(chosen == [gates[3]], "only the completed Market opens its city")
    receipt.settlements = {}
    receipt.income_rows = [{"kind": "stipend", "amount": 50}, {"kind": "settlement", "name": "Old Dale", "amount": 200},
        {"kind": "artifact", "name": "Seal", "bearer": "Mira", "amount": 10}, {"kind": "adjustment", "amount": -5}]
    receipt.other_income = 55
    receipt.gold_received = 255
    receipt.previous_treasury = 100
    receipt.treasury = 355
    report.open(receipt, "Blue Kingdom", names, {}, {"viewer": 1})
    told = _titles(report)
    check.call(not told.has("Cities") and told.has("Old Dale  +200 gold") and told.has("Kingdom stipend  +50 gold")
        and told.has("Seal · Mira  +10 gold") and told.has("Adjustment  -5 gold") and not told.has("Other income  +55 gold")
        and not told.has("Dale  +200 gold"), "use the paid snapshot once without quiet city cards")
    check.call(report.details.text.contains("Old Dale") and report.details.text.contains("Seal · Mira"),
        "Journal shares the receipt snapshot")
    report.queue_free()
    await tree.process_frame

static func _battle_banner(check: Callable, tree: SceneTree) -> void:
    var state = GameState.new()
    var army: Dictionary = state.selected_army(1)
    var result: Dictionary = Battle.finalize_report(Battle.resolve(army, {"troops": {"spearmen": 1}, "heroes": []}, 7))
    var view := BattleReport.new()
    tree.root.add_child(view)
    for side in 2:
        view.open(result, "Blue Kingdom", "Orange Kingdom", side)
        check.call(view.outcome_banner.modulate.a == 0.0, "the verdict waits for the last round, side %d" % side)
        view.round_index = result.rounds.size()
        view._render()
        var won: bool = (result.outcome == Battle.Outcome.ATTACKER_WINS) == (side == 0)
        check.call(view.outcome_banner.modulate.a == 1.0 and view.outcome_label.text == ("Victory" if won else "Defeat"),
            "the verdict is the reader's own, side %d" % side)
        check.call(not (view.columns[0].text + view.columns[1].text).contains("Exposed"),
            "nobody is named as hit next once the battle is over, side %d" % side)
    view.queue_free()
    await tree.process_frame

## On an iPhone 14 a usual battle is read without scrolling, in every round and at the end.
static func _no_scrolling(check: Callable, tree: SceneTree) -> void:
    var window := tree.root.size
    var canvas := tree.root.content_scale_size
    tree.root.size = Vector2i(390, 844)
    tree.root.content_scale_size = Vector2i(UiStyle.canvas_size(Vector2(390, 844)))
    var main = load("res://scenes/main.tscn").instantiate()
    main.campaign_path = "user://test-report-scroll-%d.save" % Time.get_ticks_usec()
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    await tree.process_frame
    main._hide_start_menu()
    main._close_reward()
    main.board_and_controls.hide()
    var army: Dictionary = main.state.selected_army(1)
    army.troops = {"spearmen": 16, "archers": 8, "cavalry": 4}
    var foe := {"troops": {"spearmen": 9, "cavalry": 4}, "heroes": []}
    var result: Dictionary = Battle.finalize_report(Battle.resolve_encounter(army, foe, 11, 0, false, true, true))
    var view: Control = main.battle_report  # with the game's own theme and width
    var chosen_speed: int = view.speed.selected
    view.speed.select(1)  # Normal, whatever this machine last played
    view.open(result, "Blue Kingdom", "Road Guardians", 0)
    check.call(view.round_index == 0 and result.rounds.size() > 1, "the battle starts before its first round")
    var hidden: Array[String] = []
    for step in result.rounds.size():
        view._step(1)
        for frame in 4:
            await tree.process_frame
        var pages: Control = view.battle_scroll.get_child(0)
        if pages.size.y > view.battle_scroll.size.y + 1.0:
            hidden.append("round %d: %d of %d" % [view.round_index, view.battle_scroll.size.y, pages.size.y])
    var bottom: float = view.done.get_global_rect().end.y
    var free: float = tree.root.get_visible_rect().size.y - view.SAFE_MARGIN / 2.0
    view.speed.select(chosen_speed)
    check.call(view.round_index == result.rounds.size() and hidden.is_empty() and bottom <= free,
        "a usual battle needs no scrolling at 390x844 %s" % [hidden])
    main.queue_free()
    tree.root.size = window
    tree.root.content_scale_size = canvas
    await tree.process_frame

static func _fallen_and_backdrop(check: Callable, tree: SceneTree) -> void:
    var main = load("res://scenes/main.tscn").instantiate()
    main.campaign_path = "user://test-report-%d.save" % Time.get_ticks_usec()
    main.show_campaign_introduction = false
    tree.root.add_child(main)
    await tree.process_frame
    var hero: Dictionary = main.state.selected_army(1).heroes[0].duplicate(true)
    hero.history = [{"event": "Fallen", "tile": PLACE, "day": 2}]
    main.state.fallen_heroes[PLACE] = {"faction": 1, "hero": hero}
    var fight := {"tile": PLACE, "day": 2, "attacker": 2, "defender": 1, "outcome": Battle.Outcome.ATTACKER_WINS, "captured": false}
    check.call(main._report_context({"events": [fight]}, {}).fallen.size() == 1
        and main._report_context({"events": []}, {}).fallen.is_empty(),
        "a fallen hero is reported with the battle and not again the next day")
    fight.tile = PLACE + Vector2i(1, 0)
    check.call(main._report_context({"events": [fight]}, {}).fallen.size() == 1,
        "a hero who fell in front of a wall is still reported")
    main.state.fallen_heroes.erase(PLACE)
    # The Journal names the player's own city before that city ever had news of its own.
    var home: Dictionary = main.state.factions[1].capital
    main.state._report_history[1] = [{"id": 1, "kind": "battle", "payload": {"tile": home.tile + Vector2i(3, 0), "day": 1,
        "outcome": Battle.Outcome.ATTACKER_WINS, "attacker_faction": 1, "defender_faction": 0,
        "attacker": {"troops": {}, "heroes": []}, "defender": {"troops": {}, "heroes": []}, "rounds": []}}]
    main.board_and_controls.show()
    main._open_report_history()
    check.call(main.report_history.visible_text().contains("Battle east of %s · Victory" % main.state.settlement_name(home)),
        "the Journal tells a battle by the same place names as the day report")
    main.report_history.done.pressed.emit()
    for leave: Callable in [main._close_new_day_report, main._report_open_settlement.bind(Vector2i(-1, -1)),
            main._report_open_hero.bind(-1)]:
        main._show_quiet_backdrop()
        leave.call()
        check.call(not main.menu_backdrop.visible and main.board_and_controls.visible,
            "leaving the report brings the map back: %s" % leave.get_method())
    main.queue_free()
    await tree.process_frame

static func _hired_hero(check: Callable) -> void:
    var gate := Vector2i(6, 2)
    check.call("|".join(NewDayReport.receipt_lines({"settlements": {gate: {"recruit": "Mira"}}}, {gate: "Stonegate"}))
        .contains("Stonegate · Mira joined your kingdom"), "a hired hero is told by name")
    # Older saves can hold a hire that arrives overnight. It must reach the report when the city has no other news.
    var state = GameState.new()
    var capital: Dictionary = state.factions[1].capital
    capital.buildings = ["Tavern"]
    capital.pending_recruits = [{"hero": GameState.Heroes.create(90, "Ranger", "Mira"), "completes_day": 2}]
    state._next_hero_id = 91
    state.end_turn(state.player)
    state.end_turn(state.player)
    var receipt: Dictionary = state.daily_report(1, false)
    var news: Dictionary = receipt.get("settlements", {}).get(capital.tile, {})
    check.call(state.player == 1 and state.day == 2 and news.get("recruit") == "Mira"
        and not news.has("building") and not news.has("produced"),
        "a city whose only news is a hired hero is kept in the daily receipt")
    var path := "user://hired-hero-%d.save" % Time.get_ticks_usec()
    CampaignSave.write(state, false, path)
    var loaded: Dictionary = CampaignSave.read(path)
    if loaded.error == OK:
        loaded.state.restore_handoff_report()
    check.call(loaded.error == OK and loaded.state.daily_report(1, false) == receipt,
        "that receipt survives saving and loading")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
