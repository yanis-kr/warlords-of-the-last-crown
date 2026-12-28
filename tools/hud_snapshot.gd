extends SceneTree

## Developer tool: renders the adventure HUD natively at a phone viewport and saves a PNG, for fast visual iteration
## between full browser runs (the browser screenshots in tests/web remain the acceptance evidence).
##
##   Godot --path . --script res://tools/hud_snapshot.gd -- <out.png> [new|<absolute save path>] [dial] [select=N]
##
## "new" starts the default New Campaign; a save path resumes that campaign. "dial" reveals the movement dial and
## "select=N" selects the Nth hero card (default 1, 0 for none), "reveal" lifts the fog and "full" fits the whole map,
## "open=hero" opens Hero Details and "open=city" opens the capital, "tap=x,y" taps a tile, "at=x,y" centres the map there,
## "tiers" gives the selected army every regular troop tier (display only), "city" taps the first city card once,
## "neutrals" stands one neutral army of every troop type around the selected hero (display only),
## "occupied" puts the capital under occupation (display only) and
## "slot=N" taps the Nth troop slot (from 0) in the ribbon.

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <out.png> [new|<save>] [dial] [select=N]")
		quit(2)
		return
	var output: String = args[0]
	var source: String = args[1] if args.size() > 1 else "new"
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.show_campaign_introduction = false
	# Rendered offscreen at 3x (1170 x 2532) with the iPhone 14's CSS layout (390 x 844), like the browser screenshots:
	# the scene is laid out on the same 640-wide logical canvas the stretched browser window produces.
	instance.css_window_override = Vector2(390, 844)
	var frame := SubViewport.new()
	frame.size = Vector2i(1170, 2532)
	frame.size_2d_override = Vector2i(640, roundi(640.0 * 844.0 / 390.0))
	frame.size_2d_override_stretch = true
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(frame)
	if source == "new":
		instance.campaign_path = "user://hud-snapshot-new.save"
	else:
		var copy := "user://hud-snapshot.save"
		DirAccess.copy_absolute(source, ProjectSettings.globalize_path(copy))
		instance.campaign_path = copy
	frame.add_child(instance)
	for step in 3:
		await process_frame
	if source == "new":
		instance._start_default_campaign()
	else:
		instance._resume_campaign(true, instance.campaign_path)
	for step in 6:
		await process_frame
	if instance.start_menu.visible or instance.reward_panel.visible:
		instance._hide_start_menu()
		instance._close_reward()
	var pick := 1
	for arg: String in args:
		if arg.begins_with("select="):
			pick = int(arg.trim_prefix("select="))
	var cards: Array = instance.hero_items.get_children()
	if pick > 0 and cards.size() >= pick:
		(cards[pick - 1] as Button).pressed.emit()
	for step in 6:
		await process_frame
	if args.has("reveal"):
		# Snapshot only: show the whole map so every settlement, site and both kingdoms can be reviewed.
		var game = instance.state
		for y in game.map_size.y:
			for x in game.map_size.x:
				game._explored[game.player][Vector2i(x, y)] = true
				game._visible[game.player][Vector2i(x, y)] = true
		instance._refresh()
	if args.has("tiers"):
		var army: Dictionary = instance.state.selected_army(instance.state.player)
		army.troops = {"spearmen": 128, "archers": 64, "cavalry": 24, "giant_eagles": 12, "heavy_shooters": 9, "dragons": 3}
		army.troop_origins = instance.state.TroopRoster.from_counts(army.troops, "Human")
		instance._refresh()
	if args.has("neutrals"):
		var game = instance.state
		var home: Vector2i = game.selected_army(game.player).tile
		var ranks: Array = game.Guardians.RANKS.duplicate()
		for ring in range(2, 5):
			for y in range(-ring, ring + 1):
				for x in range(1, ring + 1):
					var tile := home + Vector2i(x, y)
					if ranks.is_empty() or maxi(absi(x), absi(y)) != ring or (x + y) % 2 != 0 or not game.terrain.has(tile) \
							or game.locations.has(tile) or not game.settlement_at(tile).is_empty():
						continue
					game.locations[tile] = {"name": "Guard", "guarded": true, "neutral_encounter": true,
						"guardians": {ranks.pop_back(): 4, "spearmen": 30}}
		game._update_scouting(game.player)
		instance._refresh()
	for arg: String in args:
		var pair := arg.get_slice("=", 1).split(",")
		if arg.begins_with("tap="):
			instance._on_tile_pressed(Vector2i(int(pair[0]), int(pair[1])))
		elif arg.begins_with("at="):
			instance.board.focus_region(Vector2i(int(pair[0]), int(pair[1])))
	if args.has("full"):
		instance._show_full_map()
	if args.has("open=hero"):
		instance._open_selected_details()
	if args.has("open=city"):
		instance._open_settlement_from_carousel(instance.state.factions[instance.state.player].capital.tile)
	if args.has("occupied"):
		instance.state.factions[instance.state.player].capital.occupation_turns = 2
		instance._refresh()
	if args.has("city"):
		(instance.city_items.get_child(0) as Button).pressed.emit()
	for arg: String in args:
		if arg.begins_with("slot="):
			for step in 4:
				await process_frame
			instance.troop_strip_items.find_child("TroopSlot" + arg.trim_prefix("slot="), true, false).pressed.emit()
	if args.has("dial"):
		instance.dial_toggle.pressed.emit()
	for step in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := frame.get_texture().get_image()
	image.save_png(output)
	print("saved %s (%dx%d)" % [output, image.get_width(), image.get_height()])
	quit(0)
