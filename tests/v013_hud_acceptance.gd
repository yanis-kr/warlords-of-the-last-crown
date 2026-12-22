extends RefCounted

## v0.13 Adventure HUD (01-map.png): a fixed six-slot ribbon, two independent carousels capped at five heroes and four cities
## that scroll and keep the selection visible, and a movement dial that stays hidden behind a compass until asked for.
## Authored in CSS px at the iPhone 14 reference size but written against the shared layout code (no map-size constants).

const GameState = preload("res://scripts/core/game_state.gd")
const Settlement = preload("res://scripts/core/settlement.gd")

static func run(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.campaign_path = "user://test-hud-%d.save" % Time.get_ticks_usec()
	instance.show_campaign_introduction = false
	tree.root.add_child(instance)
	if instance.reward_panel.visible:
		instance._close_reward()
	await tree.process_frame
	tree.root.size = Vector2i(390, 844)
	for step in 4:
		await tree.process_frame
	var game = instance.state
	# Seven heroes and four owned hamlets so both carousels overflow.
	var home: Vector2i = game.selected_army(1).tile
	var added := 0
	for y in range(home.y - 1, home.y + 8):
		for x in range(home.x - 3, home.x + 6):
			var tile := Vector2i(x, y)
			if added >= 6 or tile == home or game.footprint_cells.has(tile) or not game._is_free_army_tile(1, tile, {"spearmen": 1}):
				continue
			var army = GameState.Scenario.create_warlord_army(40 + added, tile, {"spearmen": 1})
			army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
			game._store_army(1, army)  # the Extra Small three-hero faction limit is bypassed on purpose to fill the carousel
			added += 1
	for index in 3:
		var gate := Vector2i(10 + index * 4, 9)
		var hamlet := Settlement.create(gate, "Human", 1, {"spearmen": 2})
		hamlet.name = "Test %d" % index
		game.hamlets[gate] = hamlet
	instance.board.selected = true
	instance._refresh()
	await tree.process_frame
	await tree.process_frame
	instance._resize_board()
	instance._refresh_roster_ribbons()
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	var view: Rect2 = instance.get_viewport_rect()

	var heroes: Array = instance.hero_items.get_children()
	var cities: Array = instance.city_items.get_children()
	for step in 3:
		await tree.process_frame
	check.call(heroes.size() == 7 and cities.size() >= 4, "both rosters list every owned hero and city (%d heroes, %d cities)" % [heroes.size(), cities.size()])
	var hero_rows: float = instance.hero_scroll.size.y / (instance.card_px + instance.card_gap)
	var city_rows: float = instance.city_scroll.size.y / (instance.card_px + instance.card_gap)
	check.call(hero_rows > 1.5 and hero_rows <= 5.6 and city_rows > 1.5 and city_rows <= 4.6,
		"the carousels show at most five heroes and four cities at once (%.1f and %.1f cards)" % [hero_rows, city_rows])
	var hero_down: Button = instance.hero_scroll.get_meta("down")
	var hero_up: Button = instance.hero_scroll.get_meta("up")
	check.call(not hero_down.disabled and hero_up.disabled, "an overflowing hero carousel enables only the down chevron at the top")
	check.call(view.encloses(instance.hero_column.get_global_rect()) and view.encloses(instance.city_column.get_global_rect()),
		"both carousels stay on screen")
	check.call(not instance.hero_column.get_global_rect().intersects(instance.city_column.get_global_rect()),
		"the hero and city carousels do not overlap")
	for scroll: ScrollContainer in [instance.hero_scroll, instance.city_scroll]:
		var big_enough := true
		for card: Control in scroll.get_child(0).get_children():
			big_enough = big_enough and card.custom_minimum_size.x >= 43.0 and card.custom_minimum_size.y >= 43.0
		check.call(big_enough, "every carousel card keeps a touch-sized target")
	# Chevron scrolls independently of the other carousel and disables at the end.
	var city_before: int = instance.city_scroll.scroll_vertical
	for step in 8:
		hero_down.pressed.emit()
		await tree.process_frame
		await tree.process_frame
	check.call(instance.hero_scroll.scroll_vertical > 0 and instance.city_scroll.scroll_vertical == city_before and hero_down.disabled and not hero_up.disabled,
		"the hero chevrons scroll that carousel alone and disable at the ends")
	# Selecting a hero scrolled out of sight brings its card back into view (cards are rebuilt on refresh, so look it up by name).
	var first_name: String = heroes.front().name
	(heroes.front() as Button).pressed.emit()
	for step in 5:
		await tree.process_frame
	var first_hero: Control = instance.hero_items.find_child(first_name, true, false)
	check.call(first_hero != null and instance.hero_scroll.get_global_rect().intersects(first_hero.get_global_rect()),
		"selecting a hero reveals its card in the carousel")

	# Ribbon: portrait, name, movement and exactly six equal slots.
	var slots: Control = instance.troop_strip_items.find_child("TroopSlots", true, false)
	var narrowest := INF
	var widest := 0.0
	for slot: Control in slots.get_children():
		narrowest = minf(narrowest, slot.size.x)
		widest = maxf(widest, slot.size.x)
	check.call(slots != null and slots.get_child_count() == 6 and widest - narrowest <= 1.0 and narrowest > 10.0,
		"the ribbon always has six equal troop slots (%.1f to %.1f)" % [narrowest, widest])
	check.call(instance.troop_strip_items.find_child("SelectedHeroTitle", true, false).text != ""
		and instance.troop_strip_items.find_child("SelectedHeroMovement", true, false).text.ends_with("MP"),
		"the ribbon shows the hero name and exact remaining movement")
	var ring: Control = instance.troop_strip_items.find_child("SharedArmyMovementRing", true, false)
	check.call(ring != null and ring.line_width >= 4.0 and ring.size.x > 40.0, "the movement frame is drawn around the selected portrait")

	# Dial: hidden by default, toggled by the compass, never taking map space while hidden.
	check.call(not instance.dial.visible and instance.dial_toggle.visible, "the movement dial is hidden until the compass is used")
	var map_before: Vector2 = instance.board.size
	instance.dial_toggle.pressed.emit()
	await tree.process_frame
	await tree.process_frame
	check.call(instance.dial.visible and instance.board.size == map_before and view.encloses(instance.dial.get_global_rect()),
		"revealing the dial overlays the map without resizing it and stays on screen")
	instance.dial_toggle.pressed.emit()
	await tree.process_frame
	check.call(not instance.dial.visible, "the compass hides the dial again")

	instance.free()
	tree.root.size = previous
