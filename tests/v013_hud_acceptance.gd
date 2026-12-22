extends RefCounted

## v0.13 Adventure HUD (01-map.png): a fixed six-slot ribbon, two independent carousels capped at five heroes and four cities
## that scroll and keep the selection visible, and a movement dial that stays hidden behind a compass until asked for.
## Authored in CSS px at the iPhone 14 reference size but written against the shared layout code (no map-size constants).

const GameState = preload("res://scripts/core/game_state.gd")
const Settlement = preload("res://scripts/core/settlement.gd")
const CityAlert = preload("res://scripts/ui/city_alert.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const Economy = preload("res://scripts/core/economy.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

static func run(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.campaign_path = "user://test-hud-%d.save" % Time.get_ticks_usec()
	instance.show_campaign_introduction = false
	tree.root.add_child(instance)
	if instance.start_menu.visible or instance.reward_panel.visible:
		instance._hide_start_menu()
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

	await _ribbon_variants(check, tree, instance)
	await _carousel_collapse(check, tree, instance)
	await _dial_clear_of_hero(check, tree, instance, instance.state.map_size / 2)
	_double_tap_after_slow_frame(check, instance)
	tree.root.size = Vector2i(844, 390)  # a map too short to lift the pad: it steps aside instead
	for step in 4:
		await tree.process_frame
	await _dial_clear_of_hero(check, tree, instance, instance.state.map_size - Vector2i(2, 2))
	instance.free()
	tree.root.size = previous
	_city_alerts(check)
	_text_contrast(check)

## #548, #549, #551: one ribbon height for every selection, touch-sized slots in tier order and the stack card.
static func _ribbon_variants(check: Callable, tree: SceneTree, instance) -> void:
	var game = instance.state
	var army: Dictionary = game.selected_army(1)
	army.troops = {"dragons": 3, "heavy_shooters": 9, "spearmen": 1250, "cavalry": 24}
	army.troop_origins = GameState.TroopRoster.from_counts(army.troops, "Human")
	instance.board.selected = true
	instance.map_focus_tile = Vector2i(-1, -1)
	instance._refresh()
	for step in 3:
		await tree.process_frame
	var ribbon: Rect2 = instance.troop_strip_scroll.get_global_rect()
	var map: Rect2 = instance.map_shell.get_global_rect()
	var slots: Control = instance.troop_strip_items.find_child("TroopSlots", true, false)
	var names := PackedStringArray()
	var inside := true
	var touch := true
	var last_end := -INF
	var minimum: float = instance._u(44.0) - 0.5
	for slot: Control in slots.get_children():
		var rect := slot.get_global_rect()
		inside = inside and ribbon.encloses(rect) and rect.position.x >= last_end
		last_end = rect.end.x
		if slot is Button:
			names.append(slot.accessibility_name)
			touch = touch and rect.size.x >= minimum and rect.size.y >= minimum
	check.call(inside and touch, "all six slots fit the ribbon without overlap and each filled slot is a 44 pt target")
	check.call(names.size() == 4 and names[0].begins_with("Spearmen") and names[1].begins_with("Cavalry")
		and names[2].begins_with("Ballista") and names[3].begins_with("Dragons"),
		"filled slots follow the fixed tier order whatever the army's own order (%s)" % ", ".join(names))
	check.call(instance.short_count(999) == "999" and instance.short_count(1000) == "1k" and instance.short_count(1250) == "1.2k"
		and instance.short_count(1999) == "1.9k" and instance.short_count(12999) == "12k",
		"counts above 999 are abbreviated and never rounded up")

	# The stack card reports the engine's own numbers, and looking spends nothing.
	var spent: Vector2i = army.movement_spent
	(slots.get_child(1) as Button).pressed.emit()
	await tree.process_frame
	await tree.process_frame
	var expected := "\n".join(UnitStats.summary_lines(army, "cavalry", "Cavalry"))
	check.call(instance.unit_popup.visible and instance.unit_popup_text.text == expected and expected.contains("Ballista Squads")
		and expected.contains(UnitStats.describe(army, "cavalry").movement_text) and army.movement_spent == spent,
		"tapping a slot shows that stack's stats, remaining movement and the stack that limits the army")
	check.call(instance.map_shell.get_global_rect() == map and instance.unit_popup_close.size.x >= minimum
		and instance.unit_popup_close.size.y >= minimum,
		"the stack card overlays the map without moving it and has a touch-sized Close")
	instance.unit_popup_close.pressed.emit()
	check.call(not instance.unit_popup.visible, "Close hides the stack card")
	(slots.get_child(1) as Button).pressed.emit()
	instance._on_tile_pressed(army.tile)
	check.call(not instance.unit_popup.visible, "touching the map closes the stack card, so it never covers the hint")
	instance.board.selected = true
	instance._refresh()
	for step in 3:
		await tree.process_frame

	# City, occupied city and empty selection: the ribbon and the map keep exactly the same rectangles.
	var capital: Dictionary = game.factions[1].capital
	var shifts := PackedStringArray()
	for variant: String in ["city", "occupied", "none"]:
		instance.board.selected = false
		instance.map_focus_tile = capital.tile if variant != "none" else Vector2i(-1, -1)
		instance.inspecting_settlement = variant != "none"
		capital.occupation_turns = 2 if variant == "occupied" else 0
		instance._refresh()
		for step in 3:
			await tree.process_frame
		if not instance.troop_strip_scroll.get_global_rect().is_equal_approx(ribbon) \
				or not instance.map_shell.get_global_rect().is_equal_approx(map):
			shifts.append("%s %s -> %s" % [variant, ribbon, instance.troop_strip_scroll.get_global_rect()])
		var status: String = instance.troop_strip_items.find_child("SelectedHeroMovement", true, false).text
		if variant == "city":
			check.call(status.begins_with("Capital") and status.contains("+%d gold/day" % Economy.settlement_income(capital)),
				"a selected city shows its status and income (%s)" % status.replace("\n", " / "))
			check.call(instance.troop_strip_items.find_children("TroopSlot?", "Button", true, false).size() == capital.garrison.size(),
				"a selected city's slots hold its garrison")
		elif variant == "occupied":
			check.call(status.contains("Occupied until day") and status.contains("Now +0")
				and status.contains("Normal +%d" % Economy.normal_income(capital)),
				"occupation shows current and normal income separately (%s)" % status.replace("\n", " / "))
	capital.occupation_turns = 0
	var rival_capital: Dictionary = game.factions[2].capital
	check.call(instance._city_ribbon_status(rival_capital).begins_with("Capital"), "a captured capital still reads Capital")
	check.call(shifts.is_empty(), "no selection changes the ribbon height or moves the map: %s" % ", ".join(shifts))
	instance.board.selected = true
	instance.map_focus_tile = Vector2i(-1, -1)
	instance._refresh()
	for step in 3:
		await tree.process_frame

## #552: a carousel gives way to a chip only while the pending route or its crossed swords lie beneath it.
static func _carousel_collapse(check: Callable, tree: SceneTree, instance) -> void:
	# From the middle of the map there is room to pan either way.
	var home: Vector2i = instance.board.focus_tile
	instance.board.focus_region(instance.state.map_size / 2, true)
	var under := Vector2i(-1, -1)
	for y in instance.state.map_size.y:
		for x in instance.state.map_size.x:
			var cell: Rect2 = instance.board.tile_screen_rect(Vector2i(x, y))
			if cell.has_area() and instance.city_column.get_global_rect().has_point(cell.get_center()):
				under = Vector2i(x, y)
	check.call(under != Vector2i(-1, -1), "the test map reaches beneath the city carousel")
	if under == Vector2i(-1, -1):
		return
	var kept_battle: Dictionary = instance.board.combat_preview
	var kept_route: Dictionary = instance.board.preview
	instance.board.preview = {}
	instance.board.combat_preview = {"battle_tile": under}
	instance._sync_carousel_collapse()
	var chip: Button = instance.city_chip
	check.call(chip.visible and not instance.city_column.visible and chip.custom_minimum_size.x >= instance._u(44.0)
		and chip.custom_minimum_size.y >= instance._u(54.0) - 0.5 and chip.icon != null
		and chip.get_node("ChipCount").text == str(instance.city_items.get_child_count()),
		"crossed swords beneath the city carousel collapse it to a chip with its count")
	instance._sync_carousel_collapse()
	check.call(chip.visible, "the collapsed state is stable")
	check.call(not chip.get_global_rect().intersects(instance.board.tile_screen_rect(under)),
		"the chip never covers the square the player taps again")

	# A guard beyond the end of the drawn route is still the square to tap again.
	instance.board.combat_preview = {"battle_tile": instance.state.map_size / 2}
	instance.combat_preview_tile = under
	instance._sync_carousel_collapse()
	check.call(chip.visible and not chip.get_global_rect().intersects(instance.board.tile_screen_rect(under)),
		"a guarded target beneath the carousel collapses it although the route stops short of it")
	instance.combat_preview_tile = Vector2i(-1, -1)
	instance.board.combat_preview = {"battle_tile": under}
	instance._sync_carousel_collapse()

	# The shortest carousel at the closest zoom: wherever the square lies, at least four fifths of it stay free.
	var area := Rect2(10, 100, 55, 160)
	var most := 0.0
	for y in range(60, 261):
		var square: Array[Rect2] = [Rect2(4, y, 71, 71)]
		var spot := Rect2(area.position + instance._chip_position(area, Vector2(54, 54), square), Vector2(54, 54))
		most = maxf(most, spot.intersection(square[0]).get_area() / square[0].get_area())
		if not area.grow(0.5).encloses(spot):
			most = 1.0
	check.call(most <= 0.2, "the chip leaves the square to tap free at every camera position (covers %.2f at most)" % most)

	# The answer follows every camera change of a real one-finger pan, not only the first one.
	var aside: Vector2 = Vector2.RIGHT * (instance.city_column.size.x + instance.board.tile_screen_rect(under).size.x)
	_pan(instance.board, aside)
	check.call(not chip.visible and instance.city_column.visible, "panning the target clear opens the carousel again")
	_pan(instance.board, -aside)
	check.call(chip.visible and not instance.city_column.visible, "panning it back beneath the carousel collapses it again")
	chip.pressed.emit()
	check.call(not chip.visible and instance.city_column.visible, "tapping the chip opens the carousel again for this route")
	instance.board.combat_preview = {}
	instance._sync_carousel_collapse()
	check.call(instance.hero_column.visible and instance.city_column.visible and not instance.hero_chip.visible and not chip.visible,
		"both carousels return when the route is cleared")
	instance.board.combat_preview = {"battle_tile": under}
	instance._sync_carousel_collapse()
	check.call(chip.visible, "the same route ordered again collapses the carousel again")
	instance.combat_preview_tile = under
	instance.preview_destination = under
	var hero_army: Dictionary = instance.state.selected_army(1)
	instance._focus_hero_from_carousel(instance.state.army_id_at(1, hero_army.tile), hero_army.heroes[0].id)
	check.call(instance.preview_destination == Vector2i(-1, -1) and instance.combat_preview_tile == Vector2i(-1, -1)
		and instance.hero_column.visible and not instance.hero_chip.visible,
		"a tap on a hero card drops the pending route, so the second tap of a double tap finds the card")
	instance.board.focus_region(home, true)
	instance.board.combat_preview = kept_battle
	instance.board.preview = kept_route
	await tree.process_frame

## #555: wherever the camera puts the selected hero, neither the open pad nor its compass covers that square.
static func _dial_clear_of_hero(check: Callable, tree: SceneTree, instance, hero_tile: Vector2i) -> void:
	var army: Dictionary = instance.state.selected_army(1)
	var kept_tile: Vector2i = army.tile
	var kept_focus: Vector2i = instance.board.focus_tile
	army.tile = instance.state.map_size / 2
	instance.board.selected = true
	instance.board.focus_region(army.tile, true)
	instance._refresh()
	instance._on_dial_toggled(true)
	for step in 3:
		await tree.process_frame
	var corner: Rect2 = instance.dial.get_global_rect()
	var dock: Rect2 = instance.dial_dock.get_global_rect()
	army.tile = hero_tile
	var cell: float = instance.board.tile_screen_rect(instance.state.map_size / 2).size.x
	var reach: Vector2 = instance.board.size / 2.0 / cell
	var faults := PackedStringArray()
	var moved := 0
	var seen := 0
	for x in range(-ceili(reach.x), ceili(reach.x) + 1):
		for y in range(-ceili(reach.y), ceili(reach.y) + 1):
			instance.board.focus_region(army.tile, true)
			_pan(instance.board, Vector2(x, y) * cell)
			await tree.process_frame
			var tile: Rect2 = instance.board.tile_screen_rect(army.tile)
			if not tile.has_area():
				continue
			seen += 1
			var pad: Rect2 = instance.dial.get_global_rect()
			var away := not pad.is_equal_approx(corner)
			moved += int(away)
			if away != dock.intersects(tile) or pad.intersects(tile) or instance.dial_toggle.get_global_rect().intersects(tile) \
					or not instance.map_shell.get_global_rect().encloses(pad):
				faults.append("%s pad %s tile %s" % [Vector2i(x, y), pad, tile])
	check.call(faults.is_empty() and moved > 0,
		"the open pad never covers the selected hero, and leaves its corner only when it must (%d of %d views; %s)"
			% [moved, seen, ", ".join(faults.slice(0, 3))])
	army.tile = instance.state.map_size / 2
	instance.board.focus_region(army.tile, true)
	instance._refresh()
	await tree.process_frame
	check.call(instance.dial.get_global_rect().is_equal_approx(corner), "the pad returns to its corner")
	instance._on_dial_toggled(false)
	army.tile = kept_tile
	instance.board.focus_region(kept_focus, true)
	instance._refresh()
	await tree.process_frame

## The double-tap window opens when the first tap's response is drawn, so a slow redraw does not use it up.
## Headless Godot never draws, so the test sends the engine's "frame drawn" signal itself.
static func _double_tap_after_slow_frame(check: Callable, instance) -> void:
	instance._last_tap_key = ""
	instance._register_tap("slow")
	OS.delay_msec(instance.DOUBLE_TAP_MSEC + 100)
	RenderingServer.frame_post_draw.emit()
	var quick: bool = instance._register_tap("slow")
	instance._register_tap("slow")
	RenderingServer.frame_post_draw.emit()
	OS.delay_msec(instance.DOUBLE_TAP_MSEC + 100)
	check.call(quick and not instance._register_tap("slow"),
		"a second tap right after a slow redraw is a double tap; one after a real pause is not")
	instance._last_tap_key = ""

## #542: WCAG contrast of the theme's text pairs. Ink on parchment is held to 10:1, every other pair to 4.5:1.
static func _text_contrast(check: Callable) -> void:
	var luminance := func(color: Color) -> float:
		var linear := color.srgb_to_linear()
		return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
	var ratio := func(text: Color, ground: Color) -> float:
		var a: float = luminance.call(text) + 0.05
		var b: float = luminance.call(ground) + 0.05
		return maxf(a, b) / minf(a, b)
	check.call(ratio.call(RavenTheme.INK, RavenTheme.PARCHMENT) > 10.0,
		"ink on parchment exceeds 10:1 (%.1f)" % ratio.call(RavenTheme.INK, RavenTheme.PARCHMENT))
	var weak := PackedStringArray()
	for pair: Array in [["ink on aged parchment", RavenTheme.INK, RavenTheme.PARCHMENT_DARK], ["cream on navy", RavenTheme.CREAM, RavenTheme.NAVY],
			["brass on navy", RavenTheme.BRASS_LIGHT, RavenTheme.NAVY], ["cream on oak", RavenTheme.CREAM, RavenTheme.WOOD],
			["cream on light oak", RavenTheme.CREAM, RavenTheme.WOOD_LIGHT], ["ink on brass", RavenTheme.INK, RavenTheme.BRASS]]:
		if ratio.call(pair[1], pair[2]) < 4.5:
			weak.append("%s %.1f" % [pair[0], ratio.call(pair[1], pair[2])])
	check.call(weak.is_empty(), "every other text pair in the theme exceeds 4.5:1: %s" % ", ".join(weak))

## One finger dragged across the map in eight steps, through the board's own touch handling.
static func _pan(board: Control, by: Vector2) -> void:
	var from := board.size / 2.0 - by / 2.0
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = from
	board._gui_input(touch)
	for step in range(1, 9):
		var drag := InputEventScreenDrag.new()
		drag.position = from + by * step / 8.0
		board._gui_input(drag)
	var release := InputEventScreenTouch.new()
	release.position = from + by
	board._gui_input(release)

## #554: one alert per city, highest priority first, for every combination; derived each time, never stored.
static func _city_alerts(check: Callable) -> void:
	var order: Array[String] = [CityAlert.ATTACK, CityAlert.COMPLETE, CityAlert.ACTIONABLE, CityAlert.IN_PROGRESS]
	var wrong := PackedStringArray()
	for bits in 16:
		var facts: Array = [bits & 8 != 0, bits & 4 != 0, bits & 2 != 0, bits & 1 != 0]
		var first := facts.find(true)
		var expected: String = order[first] if first >= 0 else CityAlert.NONE
		if CityAlert.resolve(facts[0], facts[1], facts[2], facts[3]) != expected:
			wrong.append(str(facts))
	check.call(wrong.is_empty(), "city alerts follow the priority in all 16 combinations: %s" % ", ".join(wrong))
	check.call(CityAlert.visitor_count_text(9) == "9" and CityAlert.visitor_count_text(12) == "9+", "more than nine visitors read 9+")

	# The same order from real state: start building, complete it, acknowledge it, then bring a rival to the wall.
	var game := GameState.new()
	var capital: Dictionary = game.factions[1].capital
	var tile: Vector2i = capital.tile
	game.factions[1].gold = 100000
	var describe := func(reports: Array) -> Dictionary: return CityAlert.describe(game, 1, capital, reports)
	check.call(describe.call([]).alert == CityAlert.ACTIONABLE, "a city that can afford a building is actionable")
	capital.pending_construction = {"building": "Market", "completes_day": game.day + 2}
	var building: Dictionary = describe.call([])
	check.call(building.alert == CityAlert.IN_PROGRESS and building.days == 2, "a building under way shows its days left")
	capital.turn_updates = {"building": "Barracks"}
	capital.notices_acknowledged = false
	check.call(describe.call([]).alert == CityAlert.COMPLETE, "an unseen completion outranks the building under way")
	var daily := {"kind": "daily", "payload": {}}
	var battle := {"kind": "battle", "payload": {"defender_faction": 1, "tile": tile}}
	var before := capital.duplicate(true)
	check.call(describe.call([daily, battle, daily]).alert == CityAlert.ATTACK, "an attack since the last turn outranks everything")
	check.call(describe.call([battle, daily, daily]).alert == CityAlert.COMPLETE, "an attack before the last turn no longer shows")
	check.call(capital == before, "describing the alert stores nothing on the settlement")
	capital.notices_acknowledged = true
	check.call(describe.call([]).alert == CityAlert.IN_PROGRESS, "opening the city clears the completion")
	# Any rival army the player can see next to the walls is an attack; the same army out of sight is not.
	var rival: Dictionary = game.factions[2].armies.values()[0]
	rival.tile = tile + Vector2i(1, 0)
	game._visible[1][rival.tile] = true
	check.call(describe.call([]).alert == CityAlert.ATTACK, "a visible rival beside the city is an attack")
	game._visible[1].erase(rival.tile)
	check.call(describe.call([]).alert == CityAlert.IN_PROGRESS, "a rival the player cannot see is never revealed by the badge")
