extends SceneTree

## Developer tool: renders the Kingdom Report, the Journal and the campaign ending offscreen at 3x with a phone's CSS
## layout, after a few real turns against the computer. The busy report adds examples of rarer news to the real receipt.
##
##   Godot --path . --script res://tools/report_snapshot.gd -- <output folder> [css height, default 844]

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
    instance.campaign_path = "user://report-snapshot-%d.save" % height
    instance.show_campaign_introduction = false
    var frame := SubViewport.new()
    frame.size = Vector2i(1170, height * 3)
    frame.size_2d_override = Vector2i(640, roundi(640.0 * height / 390.0))
    frame.size_2d_override_stretch = true
    frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(frame)
    frame.add_child(instance)
    instance._start_chosen_campaign(load("res://scripts/ui/campaign_choices.gd").new())
    var save := func(name: String) -> void:
        for step in 8:
            await process_frame
        frame.get_texture().get_image().save_png("%s/%s-%d.png" % [args[0], name, height])
    var state = instance.state
    var me: int = state.player
    var home: Vector2i = state.factions[me].capital.tile
    state.factions[me].gold = 2000
    print("build ", state.start_construction(me, home, "Market") if state.has_method("start_construction") else "?")
    for turn in 2:
        state.end_turn(state.player)
        if state.player != me:
            state.end_turn(state.player)
    instance._accept_handoff()
    await save.call("1-report")
    var receipt: Dictionary = state.daily_report(me, false)
    receipt.settlements = {home: {"building": "Barracks", "produced": {"spearmen": 8, "archers": 6}, "recruit": "Lysa"}}
    receipt.events = [{"tile": Vector2i(5, 5), "outcome": 1, "captured": false, "attacker": 2, "defender": me, "day": state.day},
        {"tile": home, "outcome": 0, "captured": true, "attacker": 2, "defender": me, "day": state.day},
        {"tile": Vector2i(8, 10), "outcome": 0, "captured": false, "attacker": me, "defender": 0, "day": state.day - 1}]
    var hero: Dictionary = state.selected_army(me).heroes[0]
    receipt.levelups = [hero.id]
    var names := {home: "Blue Capital"}
    var context: Dictionary = instance._report_context(receipt, names)
    var rumors = load("res://scripts/ui/daily_rumors.gd")
    context.rumors = [rumors.line({"kind": "crown_relics", "before": 1, "now": 2}, "Orange Kingdom"),
        rumors.line({"kind": "cities", "before": 2, "now": 3}, "Orange Kingdom")]
    context.tip = load("res://scripts/ui/daily_tips.gd").for_day(state.day, state.scenario_id)
    instance.new_day_report.open(receipt, state.faction_label(me), names, {hero.id: hero.name}, context)
    await save.call("2-busy")
    instance.new_day_report.scroll.scroll_vertical = 9999
    await save.call("3-busy-end")
    instance.new_day_report.done.pressed.emit()
    instance._open_report_history()
    await save.call("4-journal")
    instance.report_history.done.pressed.emit()
    state.campaign_outcome = state.CampaignOutcome.STEEL
    state.winner = me
    instance._show_finished_campaign()
    await save.call("5-victory")
    state.winner = 2
    instance._show_finished_campaign()
    await save.call("6-defeat")
    quit()
