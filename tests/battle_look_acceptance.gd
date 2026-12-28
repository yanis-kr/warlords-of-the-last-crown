extends RefCounted

## Attack and offer questions, the battle report, the day report, the Journal, the Watchtower and the story before a
## campaign wear the look of the management screens (#852).
const Exchange = preload("res://tests/exchange_screen_acceptance.gd")
const Windows = preload("res://tests/small_windows_look_acceptance.gd")
const Flow = preload("res://tests/realm_flow_acceptance.gd")
const Round = preload("res://tests/battle_round_acceptance.gd")
const Forecast = preload("res://scripts/ui/battle_forecast.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Guided = preload("res://tests/guided_ui_acceptance.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const Battle = preload("res://scripts/core/battle.gd")
const PLACE := Vector2i(4, 4)

static func run(check: Callable, tree: SceneTree, shot := Callable(), sizes := Flow.SIZES) -> void:
    var size := tree.root.size
    var canvas := tree.root.content_scale_size
    for window: Vector2i in sizes:
        Exchange._size(tree, window)
        await _from_the_map(check, tree, window, shot)
        await _walk(check, tree, window, shot)
    if sizes.has(Vector2i(844, 390)):
        await _turned(check, tree)
        await Guided._with_game(tree, Vector2(844, 390), _guided.bind(check, tree, shot))
    tree.root.size = size
    tree.root.content_scale_size = canvas
    await tree.process_frame

## As the game opens it: the map was on the screen a moment ago, so nothing has settled yet.
static func _from_the_map(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var main = await Exchange._campaign(tree)
    await Exchange._settle(tree, 8)
    main.board_and_controls.hide()
    main._open_battle_report(Round.example().duplicate(true), "Orange Kingdom")
    main.battle_report.timer.stop()
    await Windows._see(check, tree, main, "battle-from-map", main.battle_report, window, shot)
    main.free()

static func _turned(check: Callable, tree: SceneTree) -> void:
    Exchange._size(tree, Vector2i(390, 844))
    var main = await Exchange._campaign(tree)
    var result: Dictionary = Round.example().duplicate(true)
    for side in 2:
        for troop: String in Battle.TROOPS:
            if not result.initial[side].troops.has(troop):
                result.initial[side].troops[troop] = 5
    result.attacker_power = 1234
    result.defender_power = 987
    main.board_and_controls.hide()
    main._open_battle_report(result, "Orange Kingdom")
    main.battle_report._skip()
    await Exchange._settle(tree, 8)
    for window: Vector2i in [Vector2i(844, 390), Vector2i(667, 375), Vector2i(390, 844)]:
        Exchange._size(tree, window)
        await Exchange._settle(tree, 8)
        await Windows._see(check, tree, main, "battle-turned", main.battle_report, window, Callable())
        check.call(_crowded(main.battle_report.stage).is_empty(), "six kinds of troops stand side by side after turning to %s" % window)
    main.free()

## The lesson card stays on the screen under the battle report of the Guided Tutorial.
static func _guided(main: Node, check: Callable, tree: SceneTree, shot: Callable) -> void:
    for tap in 100:
        await Guided._settle(main, tree)
        if main.battle_report.visible:
            break
        main.guided_bar.continue_button.pressed.emit()
    main.battle_report._skip()
    await Guided._settle(main, tree)
    await Exchange._settle(tree, 8)
    if shot.is_valid():
        await shot.call("battle-guided-844x390")
    var room: Rect2 = main.get_viewport_rect().grow(0.5)
    check.call(main.battle_report.visible and room.encloses(main.battle_report.done.get_global_rect()) and room.encloses(main.guided_bar.get_global_rect())
        and main.battle_report.done.get_global_rect().end.y <= main.guided_bar.get_global_rect().position.y + 0.5,
        "the battle report and the lesson card share a sideways phone: %s %s" % [main.battle_report.done.get_global_rect(), main.guided_bar.get_global_rect()])

static func _crowded(stage: Control) -> Array:
    var crowded := []
    for side in 2:
        var last := Rect2()
        for tile: Control in stage.side_columns[side].find_children("*", "Button", true, false):
            var area := tile.get_global_rect()
            if last.has_area() and last.grow(-0.5).intersects(area) or not stage.get_global_rect().grow(0.5).encloses(area):
                crowded.append(area)
            last = area
    return crowded

static func _walk(check: Callable, tree: SceneTree, window: Vector2i, shot: Callable) -> void:
    var main = await Exchange._campaign(tree)
    var see := func(name: String, part: Node) -> void: await Windows._see(check, tree, main, name, part, window, shot)
    main.board_and_controls.hide()
    main._show_quiet_backdrop()
    main.campaign_introduction.open(main.ui_unit)
    await see.call("story", main.campaign_introduction)
    check.call(main.campaign_introduction.begin_button.has_focus(), "the story keeps its focus at %s" % window)
    main.campaign_introduction.hide()

    var attack = main.attack_confirmation
    var army := {"heroes": [main.state.selected_army(1).heroes[0]], "troops": {"spearmen": 12, "archers": 6}}
    attack.show_power({"total": 210}, {})
    for category: String in Forecast.STYLES:
        attack.open(army, "Stonegate", {"category": category, "tier": 2, "losses": [3, 7], "victory": [40, 60],
            "hero_survival": {}, "enemy": {"troops": {"archers": [4, 6], "cavalry": [2, 3]}, "heroes": []}})
        await see.call("attack-" + category, attack)
    check.call(attack.cancel_button.has_focus(), "Cancel keeps the focus of an attack at %s" % window)
    attack.hide()

    var offer = main.neutral_confirmation
    offer.open_preview({"disclosure": {"troops": {"archers": [3, 5]}, "intention": "paid", "price": [90, 120], "known_guardians": []},
        "risks": [], "status": "approach", "contact_day": 3}, true)
    await see.call("offer", offer)
    offer.open_quote({"joining": {"archers": 4}, "price": 100, "restriction": "Not enough gold."}, true)
    await see.call("offer-refused", offer)
    offer.hide()

    var battle = main.battle_report
    var result: Dictionary = Round.example().duplicate(true)
    result.artifact_recovery = {"hero_id": 1, "items": [Artifacts.SWORD, "guard_shield"]}
    battle.open(result, "Blue Kingdom", "Orange Kingdom")
    battle.timer.stop()
    battle._rewind()
    battle._advance()
    battle.timer.stop()
    await see.call("battle-round", battle)
    var crowded := _crowded(battle.stage)
    check.call(crowded.is_empty(), "the troops of a battle stand side by side at %s: %s" % [window, crowded])
    battle.double_button.button_pressed = true
    check.call(battle.double_button.get_theme_stylebox("pressed").bg_color == RealmUi.GOLD_FILL, "2x is gold while it is on at %s" % window)
    battle.double_button.button_pressed = false
    battle._skip()
    battle.round_panel.details_button.pressed.emit()
    await see.call("battle-result", battle)
    battle.hide()

    var sighting := {"day": 7, "faction": 2, "size": "large", "direction": Vector2i.LEFT, "tile": Vector2i(6, 9), "troop": "archers"}
    var receipt := {"turn": Vector2i(1, 8), "gold_received": 125, "previous_treasury": 325, "treasury": 450, "income": {PLACE: 125},
        "settlements": {PLACE: {"building": "market", "produced": {"archers": 8}}}, "movement_restored": {}, "levelups": [7],
        "sightings": [sighting], "events": [{"tile": PLACE, "day": 7, "attacker": 1, "defender": 2, "outcome": 0, "captured": true}]}
    var day = main.new_day_report
    day.open(receipt, "Blue Kingdom", {PLACE: "Stonegate"}, {7: "Mira"}, {"viewer": 1, "factions": {1: "Blue Kingdom", 2: "Orange Kingdom"}})
    await see.call("new-day", day)
    check.call(day.done.has_focus(), "Continue keeps the focus of the day report at %s" % window)
    day.hide()

    var fight := {"day": 7, "tile": PLACE, "attacker_faction": 1, "defender_faction": 2, "outcome": 0, "attacker": {"troops": {"spearmen": 9}, "heroes": []},
        "defender": {"troops": {}, "heroes": []}, "rounds": result.rounds}
    var journal = main.report_history
    journal.open([{"id": 1, "kind": "daily", "payload": receipt}, {"id": 2, "kind": "battle", "payload": fight}], 1, {PLACE: "Stonegate"}, {2: "Orange Kingdom"})
    await see.call("journal", journal)
    journal.entries.get_child(1).pressed.emit()
    await see.call("journal-rounds", journal)
    journal.open([], 1)
    await see.call("journal-empty", journal)
    journal.hide()

    main.kingdom_overview.open(main.state, 1)
    await see.call("histories", main.kingdom_overview)
    main.kingdom_overview.hide()

    main.watchtower_shell.show()
    main.watchtower_panel.present({"used": 4, "free": 33, "maximum": 37, "stationed": {"archers": 2}, "available": {"spearmen": 8, "dragons": 1},
        "post_limits": {"spearmen": 3}, "retrieve_limits": {"archers": 1}}, 7)
    await see.call("watchtower", main.watchtower_shell)
    main.watchtower_panel.roster.find_children("*", "Button", true, false)[1].pressed.emit()
    await see.call("watchtower-chosen", main.watchtower_shell)
    main.free()
