extends RefCounted

## #790: the player can minimize the Heroes and Cities lists. #791: the hero's level is clear of the card's corner.

const GameState = preload("res://scripts/core/game_state.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const Menu = preload("res://tests/menu_acceptance.gd")
const Guided = preload("res://tests/guided_ui_acceptance.gd")

static func run(check: Callable, tree: SceneTree) -> void:
	var window := tree.root.size
	var canvas := tree.root.content_scale_size
	_save(false)
	for css: Vector2 in [Vector2(320, 568), Vector2(375, 667), Vector2(390, 844), Vector2(844, 390), Vector2(768, 1024), Vector2(1280, 720)]:
		await _minimize(check, tree, css)
	await _routes(check, tree)
	await _stays(check, tree)
	_save(false)
	await _lesson(check, tree)
	_save(false)
	for css: Vector2 in [Vector2(320, 568), Vector2(375, 667), Vector2(390, 844), Vector2(844, 390)]:
		await _level(check, tree, css)
	tree.root.size = window
	tree.root.content_scale_size = canvas

static func _save(small: bool) -> void:
	var config := ConfigFile.new()
	config.load(ReducedMotion.PREFERENCE_PATH)
	config.set_value("map", "lists_minimized", small)
	config.save(ReducedMotion.PREFERENCE_PATH)

static func _names(main) -> Array:
	return main._semantic_entries().map(func(entry: Dictionary) -> String: return entry.name)

static func _minimize(check: Callable, tree: SceneTree, css: Vector2) -> void:
	var main = await Menu._game(tree, css, GameState.LARGE)
	var button: Button = main.minimize_button
	check.call(button.is_visible_in_tree() and button.size.x / main.ui_unit >= 43.5 and button.size.y / main.ui_unit >= 43.5
		and main.map_shell.get_global_rect().encloses(button.get_global_rect()), "%s: the button to minimize the lists is on the map and large enough (%s)" % [css, button.size / main.ui_unit])
	for other: Control in [main.hero_column, main.city_column, main.dial_dock]:
		check.call(not button.get_global_rect().intersects(other.get_global_rect().grow(-0.5)), "%s: it does not touch %s" % [css, other.name])
	check.call(_names(main).has(button.accessibility_name), "%s: a screen reader finds it" % css)
	var tapped := []
	main.board.tile_pressed.connect(func(tile: Vector2i) -> void: tapped.append(tile))
	var beneath: Vector2 = main.hero_column.get_global_rect().position + Vector2(main.hero_column.size.x / 2.0, 12.0)
	main.board.tile_pressed.disconnect(main._on_tile_pressed)
	await _tap(tree, beneath)
	check.call(tapped.is_empty(), "%s: an open list takes the tap" % css)
	button.grab_focus()
	await _tap(tree, button.get_global_rect().get_center())
	await Menu._frames(tree)
	check.call(not main.hero_column.visible and not main.city_column.visible and main.hero_chip.is_visible_in_tree()
		and main.city_chip.is_visible_in_tree() and not button.visible, "%s: one tap minimizes both lists" % css)
	check.call(main.hero_chip.has_focus(), "%s: the keyboard goes on at the small button" % css)
	var view: Vector2 = main.board._view_center
	await _tap(tree, beneath)
	check.call(tapped.size() == 1, "%s: the map beneath takes the tap (%s)" % [css, tapped])
	await Menu._touch(tree, beneath, true)
	await Menu._drag(tree, beneath, beneath + Vector2(60, 0))
	await Menu._drag(tree, beneath + Vector2(60, 0), beneath + Vector2(140, 0))
	await Menu._touch(tree, beneath + Vector2(140, 0), false)
	check.call(main.board._view_center != view, "%s: and can be dragged there" % css)
	for chip: Button in [main.hero_chip, main.city_chip]:
		check.call(chip.size.x / main.ui_unit >= 43.5 and chip.size.y / main.ui_unit >= 43.5 and main.map_shell.get_global_rect().encloses(chip.get_global_rect())
			and chip.get_node("ChipCount").text == "1" and _names(main).has(chip.accessibility_name), "%s: %s keeps its count, size and name" % [css, chip.name])
		check.call(not chip.get_global_rect().intersects(main.dial_dock.get_global_rect()), "%s: the buttons on the right leave %s free" % [css, chip.name])
	await _tap(tree, main.city_chip.get_global_rect().get_center())
	await Menu._frames(tree)
	check.call(main.hero_column.visible and main.city_column.visible and button.visible and not main.hero_chip.visible, "%s: one tap opens both again" % css)
	main.free()

static func _tap(tree: SceneTree, at: Vector2) -> void:
	await Menu._touch(tree, at, true)
	await Menu._touch(tree, at, false)

## The lists still make way for a route, and the end of the route does not open what the player minimized.
static func _routes(check: Callable, tree: SceneTree) -> void:
	var main = await Menu._game(tree, Vector2(390, 844), GameState.LARGE)
	main.board.focus_region(main.state.map_size / 2, true)
	await Menu._frames(tree)
	for spot: Control in [main.city_column, main.minimize_button]:
		main._set_lists_minimized(false)
		var under := Vector2i(-1, -1)
		var area := spot.get_global_rect()
		for y in main.state.map_size.y:
			for x in main.state.map_size.x:
				var cell: Rect2 = main.board.tile_screen_rect(Vector2i(x, y))
				if cell.has_area() and cell.has_point(area.get_center()):
					under = Vector2i(x, y)
		main.board.combat_preview = {"battle_tile": under}
		main._sync_carousel_collapse()
		var square: Rect2 = main.board.tile_screen_rect(under)
		if spot == main.minimize_button:
			check.call(not spot.visible, "the button makes way for the square to tap")
		else:
			check.call(main.city_chip.visible and not main.lists_minimized, "a route still shrinks the list by itself")
		main._set_lists_minimized(true)
		for chip: Button in [main.hero_chip, main.city_chip]:
			check.call(not chip.get_global_rect().intersects(square), "minimized, %s leaves the square to tap free" % chip.name)
		main.board.combat_preview = {}
		main._sync_carousel_collapse()
		check.call(main.hero_chip.visible and main.city_chip.visible and not main.hero_column.visible, "without the route the lists stay minimized")
	main._set_lists_minimized(false)
	check.call(main.hero_column.visible and main.city_column.visible, "and open when the player wants them")
	main.free()

## Another hero, another day, a saved game loaded again.
static func _stays(check: Callable, tree: SceneTree) -> void:
	var main = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
	main._set_lists_minimized(true)
	var small := func(game) -> bool:
		return game.hero_chip.visible and game.city_chip.visible and not game.hero_column.visible and not game.city_column.visible
	var hero: Dictionary = main.state.selected_army(1).heroes[0]
	main._refresh()
	await Menu._frames(tree)
	check.call(small.call(main), "minimized after a refresh")
	main._focus_hero_from_carousel(1, hero.id)
	await Menu._frames(tree)
	check.call(small.call(main), "minimized after a hero is chosen")
	hero.level_options = ["leadership", "movement_bonus", "scouting"]
	main.state.end_turn(1)
	main.state.end_turn(2)
	main._refresh()
	await Menu._frames(tree)
	check.call(small.call(main), "minimized on the next day")
	check.call(main.hero_chip.get_node("ChipLevelUp").visible, "the small button tells of the level-up")
	main.free()
	var again = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
	check.call(small.call(again), "minimized when the game is opened again")
	again._reopen_carousel(again.hero_chip)
	again.free()
	var third = await Menu._game(tree, Vector2(390, 844), GameState.EXTRA_SMALL)
	check.call(not small.call(third) and third.hero_column.visible, "and open after the player opened them")
	third.free()

## A lesson step that asks for a card in the list points at the small button while the list is minimized.
static func _lesson(check: Callable, tree: SceneTree) -> void:
	await Guided._with_game(tree, Vector2(390, 844), func(game) -> void:
		var army: Dictionary = game.guided.army()
		var friend: Dictionary = game.guided.ally()
		if friend.is_empty():
			friend = army.duplicate(true)
			friend.heroes[0].id = 77
			game.guided.game.factions[1].armies[9] = friend
		friend.tile = army.tile
		game._refresh()
		await Menu._frames(tree)
		check.call(game.GuidedLesson._select(game, game.guided, army).control.name.begins_with("HeroRibbonCard"), "the lesson points at the card")
		game._set_lists_minimized(true)
		check.call(game.GuidedLesson._select(game, game.guided, army).control == game.hero_chip, "or at the small button that opens the list")
		game._reopen_carousel(game.hero_chip)
		await Menu._frames(tree)
		check.call(game.GuidedLesson._select(game, game.guided, army).control.name.begins_with("HeroRibbonCard"), "and at the card again"))

static func _level(check: Callable, tree: SceneTree, css: Vector2) -> void:
	var main = await Menu._game(tree, css, GameState.EXTRA_SMALL)
	var hero: Dictionary = main.state.selected_army(1).heroes[0]
	for entry: Array in [["Aldric", 1], ["Bartholomew Ironhand", 18]]:
		hero.name = entry[0]
		hero.level = entry[1]
		main._open_hero()
		await Menu._frames(tree)
		var panel = main.troop_panel
		var level: Rect2 = panel.card_level.get_global_rect()
		check.call(level.has_area() and not level.intersects(panel.shell.close_button.get_global_rect()) and not level.intersects(panel.card_title.get_global_rect())
			and panel.shell.page.get_global_rect().encloses(level), "%s: %s stands clear of the name, Close and the corner" % [css, panel.card_level.text])
		var title: Label = panel.card_title
		var needed: float = title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		check.call(needed <= title.size.x, "%s: %s is shown in full (%s of %s)" % [css, title.text, needed, title.size.x])
		main._close_troops()
	main.free()
