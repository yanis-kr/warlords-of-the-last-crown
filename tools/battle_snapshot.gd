extends SceneTree

## Developer tool: renders the map forecast, the attack question and the battle result offscreen at 3x with a phone's
## CSS layout. The forecasts on the map are examples placed beside the hero, one of each category.
##
##   Godot --path . --script res://tools/battle_snapshot.gd -- <output folder> [css height, default 844]

const Battle = preload("res://scripts/core/battle.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        printerr("usage: -- <output folder> [css height]")
        quit(2)
        return
    var height := int(args[1]) if args.size() > 1 else 844
    load("res://scripts/ui/daily_tips.gd").override = 0  # day 1 opens on the map
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.css_window_override = Vector2(390, height)
    instance.campaign_path = "user://battle-snapshot-%d.save" % height
    instance.show_campaign_introduction = false
    var frame := SubViewport.new()
    frame.size = Vector2i(1170, height * 3)
    frame.size_2d_override = Vector2i(640, roundi(640.0 * height / 390.0))
    frame.size_2d_override_stretch = true
    frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(frame)
    frame.add_child(instance)
    instance._start_chosen_campaign(load("res://scripts/ui/campaign_choices.gd").new())
    ReducedMotion.override = 1
    var save := func(name: String) -> void:
        for step in 8:
            await process_frame
        frame.get_texture().get_image().save_png("%s/%s-%d.png" % [args[0], name, height])
    var state = instance.state
    for y in state.map_size.y:
        for x in state.map_size.x:
            state._explored[state.player][Vector2i(x, y)] = true
            state._visible[state.player][Vector2i(x, y)] = true
    instance.hero_items.get_child(0).pressed.emit()
    instance._refresh()
    var guarded: Array = []
    for place: Vector2i in state.locations:
        if state.locations[place].get("guarded", false):
            guarded.append(place)
    var tile: Vector2i = state.selected_army(state.player).tile
    var categories: Array = load("res://scripts/ui/battle_forecast.gd").STYLES.keys()
    var spots := [Vector2i(-2, -2), Vector2i(1, -2), Vector2i(2, 0), Vector2i(-2, 1), Vector2i(1, 2), Vector2i(-1, 3)]
    var shown: Array = []
    for index in categories.size():
        shown.append({"tile": tile + spots[index], "category": categories[index]})
    instance.board.forecasts = shown
    instance.board.queue_redraw()
    await save.call("1-map")
    instance.board.forecasts = []
    instance.board.queue_redraw()
    print("guarded ", guarded)
    if not guarded.is_empty():
        instance.board.focus_region(guarded[int(args[2]) if args.size() > 2 else 0])
    await save.call("2-neutral")
    var army: Dictionary = state.selected_army(state.player)
    var bands := ["easy", "deadly"]
    for index in 2:
        var foe := {"tile": Vector2i(5, 5), "heroes": [], "troops": {"spearmen": 9, "cavalry": 4} if index == 0 else {"dragons": 3, "archers": 30}}
        var prediction: Dictionary = state.CombatPrediction.predict(army, state.CombatPrediction.observe(foe, 3), 3, 7, 0, false, true)
        instance.board_and_controls.hide()
        instance.attack_confirmation.open(army, "Road Guardians", prediction, ["Iron Helm"], "", true, true)
        await save.call("%d-attack-%s" % [3 + index, bands[index]])
        instance.attack_confirmation.hide()
    army.troops = {"spearmen": 16, "archers": 8, "cavalry": 4}
    for index in 2:
        var foe := {"tile": Vector2i(5, 5), "heroes": [], "troops": {"spearmen": 9, "cavalry": 4} if index == 0 else {"dragons": 6, "archers": 60}}
        var result: Dictionary = Battle.finalize_report(Battle.resolve_encounter(army, foe, 11, 0, false, true, true))
        instance.board_and_controls.hide()
        instance.battle_report.open(result, state.faction_label(state.player), "Road Guardians")
        instance.battle_report._advance()
        await save.call("%d-round" % (5 + index * 2))
        instance.battle_report._skip()
        await save.call("%d-result" % (6 + index * 2))
        instance.battle_report.hide()
    quit()
