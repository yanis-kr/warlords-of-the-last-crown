extends SceneTree

## Developer tool: renders the hero sheet and level-up screens offscreen at 3x with a phone's CSS layout.
##
##   Godot --path . --script res://tools/hero_snapshot.gd -- <output folder> [css height, default 844]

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
    instance.campaign_path = "user://hero-snapshot-%d.save" % height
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
    var army: Dictionary = state.selected_army(state.player)
    var hero: Dictionary = army.heroes[0]
    instance._open_hero()
    await save.call("1-city")
    instance._close_troops()
    for step: Vector2i in [Vector2i(0, 3), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, -3)]:
        if state.managed_settlement(state.player).is_empty():
            break
        army.tile += step
    state.Heroes.add_experience(hero, 330, state.match_seed)
    for artifact: String in ["iron_helm", "steel_blade", "guard_shield", "sword_of_dominion", "marching_boots"]:
        state.Artifacts.receive(hero, artifact)
    army.troops = {"spearmen": 32, "archers": 16, "cavalry": 4, "dragons": 1}
    army.troop_origins = state.TroopRoster.from_counts(army.troops, "Human")
    instance._open_hero()
    await save.call("2-field")
    var panel = instance.troop_panel
    if panel.hero_sheet.has_method("select_artifact"):
        panel.hero_sheet.select_artifact("weapon")
    panel.army_stacks._choose("cavalry")
    await save.call("3-selected")
    panel.shell.content.scroll_vertical = 9999
    await save.call("4-bottom")
    instance._open_level_up()
    await save.call("5-level-up")
    var plain := hero.duplicate(true)
    hero.merge({"level": 4, "experience": 1000, "level_options": ["leadership", "attack_bonus", "scouting"]}, true)
    instance._open_level_up()
    await save.call("5b-new-rank")
    hero.merge({"level": 5, "experience": 1000, "level_options": []}, true)
    instance._close_level_up()
    await save.call("5c-captain")
    hero.merge(plain, true)
    army.heroes.append(state.Heroes.create(90, "Ranger", "Lysa"))
    instance.troop_panel.open(state)
    await save.call("6-merged")
    quit()
