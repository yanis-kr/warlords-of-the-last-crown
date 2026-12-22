extends RefCounted

## Kingdom Report and battle result, told from the reader's side (#561, #562).

const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const BattleReport = preload("res://scripts/ui/battle_report.gd")
const Battle = preload("res://scripts/core/battle.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const GameState = preload("res://scripts/core/game_state.gd")

const PLACE := Vector2i(4, 4)

static func run(check: Callable, tree: SceneTree) -> void:
    await _war_news(check, tree)
    await _battle_banner(check, tree)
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
    view.queue_free()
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
