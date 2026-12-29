extends SceneTree

## Developer tool: renders every start screen offscreen at 3x with a phone's CSS layout, for quick visual review.
##
##   Godot --path . --script res://tools/menu_snapshot.gd -- <output folder> [css height, default 844]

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
    instance.campaign_path = "user://menu-snapshot-%d.save" % height
    DirAccess.remove_absolute(instance.campaign_path)
    var frame := SubViewport.new()
    frame.size = Vector2i(1170, height * 3)
    frame.size_2d_override = Vector2i(640, roundi(640.0 * height / 390.0))
    frame.size_2d_override_stretch = true
    frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(frame)
    frame.add_child(instance)
    var menu = instance.start_menu
    menu.preference_path = "user://menu-snapshot-%d.cfg" % height
    var save := func(name: String) -> void:
        for step in 6:
            await process_frame
        frame.get_texture().get_image().save_png("%s/%s-%d.png" % [args[0], name, height])
    await save.call("1-main")
    instance._start_chosen_campaign(load("res://scripts/ui/campaign_choices.gd").new())
    instance.campaign_introduction.hide()
    instance.CampaignSave.write(instance.state, false, instance.campaign_path)
    instance._open_main_menu()
    await save.call("2-main-save")
    menu.open_setup_from_menu()
    await save.call("3-setup")
    menu._show("settings")
    await save.call("4-settings")
    menu._show("how_to")
    await save.call("5-how")
    menu._show("guide")
    await save.call("6-guide")
    menu._open_topic(4)
    await save.call("7-topic")
    menu._show("legend")
    await save.call("8-legend")
    instance._start_chosen_campaign(menu.choices)
    await save.call("9-intro")
    instance.campaign_introduction.finished.emit()
    instance.campaign_introduction.hide()
    instance._return_from_setup()
    instance.actions_button.pressed.emit()
    await save.call("a-campaign")
    instance._save_from_menu()
    await save.call("b-save")
    instance.confirm_dialog.cancel()
    instance.state.factions[1].gold += 1
    instance._leave_for_main_menu()
    await save.call("c-leave")
    instance.confirm_dialog.cancel()
    DirAccess.remove_absolute(instance.campaign_path)
    DirAccess.remove_absolute(menu.preference_path)
    quit()
