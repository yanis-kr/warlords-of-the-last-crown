extends RefCounted

## Issue #604: rewards that help the troops, movement level-ups that count at once, the open chest beside each capital and
## the level-up badge on the hero carousel.

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Scenario = preload("res://scripts/core/extra_small_scenario.gd")
const PERSONAL := ["hp", "max_hp", "attack", "defense"]

static func run(check: Callable, tree: SceneTree) -> void:
	_rewards(check)
	_movement(check)
	_chest(check)
	_old_save(check)
	await _badge(check, tree)
	await _one_row(check, tree)
	await _stable_layout(check, tree)

static func _rewards(check: Callable) -> void:
	for id: String in GameState.SCENARIOS:
		var game := GameState.new(1, 1, id)
		for site: Dictionary in game.locations.values():
			if site.has("improvement"):
				check.call(site.improvement.attribute not in PERSONAL, "%s: %s does not raise the hero's own combat stats" % [id, site.name])
	for item: Dictionary in Artifacts.ITEMS.values():
		check.call(PERSONAL.all(func(stat: String) -> bool: return not item.bonuses.has(stat)), "%s does not raise the hero's own combat stats" % item.name)
	var game := GameState.new()
	var army: Dictionary = game.selected_army(1)
	var before: float = Battle._power(Battle._combatants(army), 0, false, false)
	army.tile = Scenario.FOUNTAIN
	check.call(game.visit_improvement(1, army.heroes[0].id) and Battle._power(Battle._combatants(army), 0, false, false) > before,
		"the Fountain makes the whole army stronger")

static func _level(game: GameState, attribute: String) -> bool:
	var hero: Dictionary = game.selected_army(1).heroes[0]
	hero.level_options = [attribute]
	return game.level_up_hero(1, hero.id, hero.level + 1, attribute)

static func _movement(check: Callable) -> void:
	var game := GameState.new()
	var army: Dictionary = game.selected_army(1)
	army.movement_spent = Vector2i(1, 1)
	check.call(game.movement_left(1) == 0 and game.movement_range(1).safe.size() <= 1, "the army starts exhausted")
	check.call(_level(game, "movement_bonus") and game.movement_left(1) == Movement.UNITS_PER_POINT,
		"an exhausted army with troops has exactly 1 movement point after +1 movement")
	var from: Vector2i = army.tile
	var step := Vector2i(-1, -1)
	for tile: Vector2i in game.movement_range(1).safe:
		if tile != from and maxi(absi(tile.x - from.x), absi(tile.y - from.y)) == 1:
			step = tile
	check.call(step != Vector2i(-1, -1) and game.move_hero(1, step) and army.tile == step, "the new point can be spent the same day")

	# Every spent fraction keeps its spent points exactly; an untouched army is simply full.
	for spent: Vector2i in [Vector2i(0, 1), Vector2i(1, 3), Vector2i(5, 32), Vector2i(31, 32)]:
		var other := GameState.new()
		var own: Dictionary = other.selected_army(1)
		own.movement_spent = spent
		var used: float = float(Movement.army_allowance(own)) * spent.x / spent.y
		_level(other, "movement_bonus")
		var now: float = float(Movement.army_allowance(own)) * own.movement_spent.x / own.movement_spent.y
		check.call(is_equal_approx(used, now), "a level-up neither refunds nor charges spent movement (%s)" % spent)

	var plain := GameState.new()
	plain.selected_army(1).movement_spent = Vector2i(1, 1)
	_level(plain, "scouting")
	check.call(plain.movement_left(1) == 0 and plain.selected_army(1).movement_spent == Vector2i(1, 1), "another improvement gives no movement")

	# Only the strongest bonus moves an army, so a weaker hero's +1 adds nothing.
	var pair := GameState.new()
	var both: Dictionary = pair.selected_army(1)
	var ranger := Heroes.create(9, "Ranger", "Mira")
	ranger.movement_bonus = 3
	both.heroes.append(ranger)
	both.movement_spent = Vector2i(1, 1)
	_level(pair, "movement_bonus")
	check.call(pair.movement_left(1) == 0, "a bonus below the army's strongest adds no movement")

	# A Ranger's level 10 milestone carries +1 movement whatever improvement is chosen.
	var milestone := GameState.new()
	var led: Dictionary = milestone.selected_army(1)
	led.heroes[0].merge(Heroes.create(led.heroes[0].id, "Ranger", "Mira"), true)
	led.heroes[0].level = 9
	led.movement_spent = Vector2i(1, 1)
	_level(milestone, "scouting")
	check.call(milestone.movement_left(1) == Movement.UNITS_PER_POINT, "movement from a class milestone also counts at once")

static func _chest(check: Callable) -> void:
	for seat: int in [1, 2]:
		var game := GameState.new(seat)
		var tile: Vector2i = Scenario.CAPITAL_CHESTS[seat - 1]
		var capital: Vector2i = game.factions[seat].capital.tile
		check.call(maxi(absi(tile.x - capital.x), absi(tile.y - capital.y)) <= 4, "the chest stands beside capital %d" % seat)
		check.call(GameState.Guardians.triggers(game.locations, tile, true).is_empty(), "no band attacks a hero on the chest of capital %d" % seat)
		game.selected_army(seat).tile = tile
		var gold: int = game.factions[seat].gold
		check.call(game.chest_status(seat).available and game.claim_chest(seat, GameState.ChestReward.GOLD) and game.factions[seat].gold == gold + 150,
			"the chest beside capital %d opens on arrival" % seat)

static func _old_save(check: Callable) -> void:
	var old := GameState.new()
	var data := old.snapshot()
	data.locations[Scenario.FOUNTAIN].improvement = {"attribute": "hp", "bonus": 5, "description": "+5 hero HP"}
	data.locations[Vector2i(3, 8)].protected_by = [Vector2i(1, 6)]
	data.locations[Vector2i(20, 15)].protected_by = [Vector2i(22, 17)]
	data.factions[1].armies.values()[0].heroes[0].hp = 60
	data.factions[1].armies.values()[0].heroes[0].max_hp = 60
	for tile: Vector2i in Scenario.CAPITAL_CHESTS:
		data.factions[1].scouted_landmarks[tile] = {"kind": GameState.Landmark.CHEST, "guarded": false, "hostile": false, "flying": false,
			"ultimate": false, "improves": "", "known_guardians": [Vector2i(1, 6)], "reward_kind": GameState.Landmark.CHEST}
	data.factions[1].scouted_landmarks[Scenario.FOUNTAIN] = {"kind": GameState.Landmark.IMPROVEMENT, "guarded": false, "hostile": false,
		"flying": false, "ultimate": false, "improves": "hp"}
	var game := GameState.new()
	check.call(game.restore_snapshot(data) and game.locations == old.locations, "a game in progress gets the new Fountain and open chests")
	var memory: Dictionary = game.scouted_landmarks(1)
	check.call(memory[Scenario.FOUNTAIN].improves == "defense_bonus"
		and Scenario.CAPITAL_CHESTS.all(func(tile: Vector2i) -> bool: return not memory[tile].has("known_guardians")),
		"the remembered map matches the new Fountain and open chests")
	check.call(game.selected_army(1).heroes[0].hp == 60, "a hero keeps HP gained before the change")
	data.factions[1].color = "Blue"
	data.factions[1].capital.name = "Blue Human Capital"
	data.factions[2].color = "Rose"
	data.factions[2].capital.name = "Rose Human Capital"
	check.call(game.restore_snapshot(data) and game.settlement_name(game.factions[1].capital) == "Blue Capital"
		and game.settlement_name(game.factions[2].capital) == "Rose Capital" and game.faction_label(2) == "Rose Kingdom",
		"a saved campaign shows the plain capital names")
	data.factions[1].capital.name = "Stonegate"
	check.call(game.restore_snapshot(data) and game.settlement_name(game.factions[1].capital) == "Stonegate", "any other saved name is kept")
	data.locations.erase(Vector2i(3, 8))
	check.call(game.restore_snapshot(data) and not game.locations.has(Vector2i(3, 8)), "a chest already taken stays taken")

static func _badge(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.campaign_path = "user://test-rewards-%d.save" % Time.get_ticks_usec()
	instance.show_campaign_introduction = false
	tree.root.add_child(instance)
	if instance.start_menu.visible or instance.reward_panel.visible:
		instance._hide_start_menu()
		instance._close_reward()
	tree.root.size = Vector2i(390, 844)
	for step in 4:
		await tree.process_frame
	var game = instance.state
	var home: Vector2i = game.selected_army(1).tile
	var added: Dictionary = {}
	for tile: Vector2i in game.terrain:
		if added.is_empty() and maxi(absi(tile.x - home.x), absi(tile.y - home.y)) <= 5 \
				and not game.footprint_cells.has(tile) and game._is_free_army_tile(1, tile, {"spearmen": 1}):
			added = Scenario.create_warlord_army(40, tile, {"spearmen": 1})
			added.troop_origins = GameState.TroopRoster.from_counts(added.troops, "Human")
	game._store_army(1, added)
	var waiting: Dictionary = added.heroes[0]
	waiting.level_options = ["scouting", "movement_bonus"]
	var level_line: String = preload("res://scripts/ui/hero_presentation.gd").details(waiting)
	check.call(level_line.contains("Level-up choice pending · +1 scouting range, +1 movement point") and not level_line.contains("movement_bonus"),
		"the waiting level-up reads like its buttons")
	waiting.level_options = ["movement_bonus"]
	instance._refresh()
	instance._refresh_roster_ribbons()
	for step in 3:
		await tree.process_frame
	check.call(instance.reward_panel.visible and instance.level_from_map, "a level-up in any of the player's armies is asked about at once")
	instance._close_level_up()
	check.call(game.selected_army(1).heroes[0].id != 40, "and the army selected before stays selected")
	instance._refresh_roster_ribbons()
	for step in 3:
		await tree.process_frame
	var badge: Control = instance.hero_items.find_child("LevelUpBadge40", true, false)
	check.call(badge != null and badge.is_visible_in_tree() and game.selected_army(1).heroes[0].id != 40,
		"a hero outside the selected army shows the level-up badge")
	check.call(badge != null and badge.size.x >= 16.0 and badge.get_parent().get_global_rect().encloses(badge.get_global_rect()),
		"the badge is large enough to notice and stays on its card")
	check.call(instance.hero_items.find_children("LevelUpBadge*", "", true, false).size() == 1, "a hero without a choice has no badge")
	instance._refresh_carousel_chip(instance.hero_chip, instance.hero_items)
	instance._refresh_carousel_chip(instance.city_chip, instance.city_items)
	check.call(instance.hero_chip.get_node("ChipLevelUp").visible and "Level-up" in instance.hero_chip.accessibility_description
		and not instance.city_chip.get_node("ChipLevelUp").visible, "the collapsed hero carousel shows it too, the city one never")

	# Choosing clears the badge and the movement is on screen at once.
	added.movement_spent = Vector2i(1, 1)
	for id: int in game.factions[1].armies:
		if game.factions[1].armies[id] == added:
			game.select_army(1, id)
	waiting.level_options = ["movement_bonus"]
	instance.troop_panel.open(game)
	check.call(not instance.troop_panel.hero_facts.visible and instance.troop_panel.level_up_button.is_visible_in_tree(),
		"Level Up stands by the portrait, and the abilities stay closed until asked for")
	instance.troop_panel.portrait_button.pressed.emit()
	check.call(instance.troop_panel.hero_extras.is_visible_in_tree() and instance.troop_panel.hero_extras.text.contains("Level-up choice pending · +1 movement point"),
		"Hero and Army shows the waiting level-up")
	instance._open_level_up(40)
	instance._choose_level_up(40, waiting.level + 1, "movement_bonus")
	instance._close_troops()
	for step in 3:
		await tree.process_frame
	instance._refresh_carousel_chip(instance.hero_chip, instance.hero_items)
	check.call(instance.hero_items.find_child("LevelUpBadge40", true, false) == null
		and not instance.hero_chip.get_node("ChipLevelUp").visible, "the badge clears after the choice")
	check.call(game.movement_left(1) == Movement.UNITS_PER_POINT, "the levelled hero can move at once")
	instance.queue_free()
	tree.root.size = previous
	await tree.process_frame

## Artifact and troop slots never wrap to a second row, and stay touch-sized on the primary phone.
static func _one_row(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	for window: Vector2i in [Vector2i(390, 844), Vector2i(390, 664), Vector2i(320, 568), Vector2i(844, 390)]:
		tree.root.size = window
		var instance = load("res://scenes/main.tscn").instantiate()
		instance.campaign_path = "user://test-slots-%d.save" % Time.get_ticks_usec()
		instance.show_campaign_introduction = false
		tree.root.add_child(instance)
		if instance.start_menu.visible or instance.reward_panel.visible:
			instance._hide_start_menu()
			instance._close_reward()
		var army: Dictionary = instance.state.selected_army(1)
		var troops := {"spearmen": 8, "archers": 8, "cavalry": 1, "giant_eagles": 1, "heavy_shooters": 1, "dragons": 1}
		var origins: Dictionary = GameState.TroopRoster.from_counts(troops, "Human")
		instance._open_hero()
		var panel = instance.troop_panel
		for full: bool in [false, true]:
			if full:
				panel.army_stacks.show_army(troops, origins)
				panel.army_stacks.show()
			for step in 5:
				await tree.process_frame
			var scale: float = float(window.x) / panel.get_viewport_rect().size.x
			var rows := {"artifact": panel.hero_sheet._slots}
			if full:
				rows["field army"] = panel.army_stacks.tiles
			for key: String in rows:
				var row: Control = rows[key]
				var label := "%s slots at %s%s" % [key, window, ", six stacks" if full else ""]
				var tiles: Array = row.get_children()
				check.call(tiles.size() >= 5 and tiles.all(func(tile: Control) -> bool: return is_equal_approx(tile.position.y, tiles[0].position.y)), "one row: %s" % label)
				check.call(tiles.back().get_global_rect().end.x <= row.get_global_rect().end.x + 0.5
					and row.get_global_rect().end.x <= panel.get_viewport_rect().size.x, "inside the panel: %s" % label)
				var smallest := Vector2.INF
				for tile: Control in tiles:
					smallest = smallest.min(tile.size * scale)
				check.call(smallest.y >= 43.5 and (window.x != 390 or smallest.x >= 43.5), "touch-sized: %s (%.1f x %.1f)" % [label, smallest.x, smallest.y])
				check.call(row.size.y >= tiles[0].size.y - 0.5, "the row is as tall as its tiles: %s" % label)
		instance.free()
	tree.root.size = previous
	await tree.process_frame

## Tile height follows width, so a scrollbar that appears and disappears once made the layout repeat without end at some heights
## (390x904 on a new campaign). Reaching the end of this sweep is the test: the old layout never returned.
static func _stable_layout(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	tree.root.size = Vector2i(390, 640)
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.campaign_path = "user://test-sweep-%d.save" % Time.get_ticks_usec()
	instance.show_campaign_introduction = false
	tree.root.add_child(instance)
	if instance.start_menu.visible or instance.reward_panel.visible:
		instance._hide_start_menu()
		instance._close_reward()
	instance._open_hero()
	var narrowest := INF
	var widest := 0.0
	for height in range(640, 961):
		tree.root.size = Vector2i(390, height)
		await tree.process_frame
	for height in range(880, 921):
		tree.root.size = Vector2i(390, height)
		for step in 3:
			await tree.process_frame
		var share: float = instance.troop_panel.army_stacks.tiles.size.x / instance.troop_panel.get_viewport_rect().size.x
		narrowest = minf(narrowest, share)
		widest = maxf(widest, share)
	check.call(widest - narrowest < 0.005, "Hero and Army settles at every window height, with or without a scrollbar (%.4f to %.4f)" % [narrowest, widest])
	instance.free()
	tree.root.size = previous
	await tree.process_frame
