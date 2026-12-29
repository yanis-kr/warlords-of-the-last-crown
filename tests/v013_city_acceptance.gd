extends RefCounted

## City management (TAD v0.13 7.1; #558, #595, #596, #597). Presentation only: every price, limit and date below is read
## from the engine and compared with what the screen says.
const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Production = preload("res://scripts/core/production.gd")
const Economy = preload("res://scripts/core/economy.gd")
const CityUi = preload("res://scripts/ui/city_ui.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")

static func run(check: Callable, tree: SceneTree) -> void:
	var previous: Vector2i = tree.root.size
	tree.root.size = Vector2i(390, 844)
	var instance = load("res://scenes/main.tscn").instantiate()
	instance.campaign_path = "user://test-city-%d.save" % Time.get_ticks_usec()
	instance.show_campaign_introduction = false
	tree.root.add_child(instance)
	if instance.start_menu.visible or instance.reward_panel.visible:
		instance._hide_start_menu()
		instance._close_reward()
	await _frames(tree)
	var game = instance.state
	var home: Dictionary = game.factions[1].capital
	var panel = instance.settlement_management
	instance._show_settlement_management(home.tile, false)
	await _frames(tree)
	await _navigation(check, tree, instance, panel, home)
	await _construction(check, tree, instance, panel, home)
	await _recruitment(check, tree, instance, panel, home)
	await _refusals_and_names(check, tree, instance, panel, home)
	await _ways_back(check, tree, instance, panel, home)
	await _map_indicators(check, tree, instance, home)
	await _fits(check, tree, instance, panel, home)
	await _steady_choices(check, tree, instance, panel, home)
	_save_and_resume(check, game, home)
	instance.free()
	tree.root.size = previous

static func _frames(tree: SceneTree) -> void:
	for step in 4:
		await tree.process_frame

static func _navigation(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var before: Dictionary = instance.state.snapshot()
	check.call(panel.is_visible_in_tree() and not instance.board_and_controls.is_visible_in_tree()
		and panel.get_global_rect().grow(8.0).encloses(panel.get_viewport_rect()),
		"the city fills the whole screen with no map behind it: %s of %s" % [panel.get_global_rect(), panel.get_viewport_rect().size])
	var kept := true
	for tab: Array in [[panel.tab_strip.find_child("CityTabBuild", true, false), panel.build_tab],
			[panel.tab_strip.find_child("CityTabRecruit", true, false), panel.recruit_tab],
			[panel.tab_strip.find_child("CityTabCity", true, false), panel.scene]]:
		tab[0].pressed.emit()
		await _frames(tree)
		kept = kept and tab[1].is_visible_in_tree()
		for shared: Control in [panel.banner, panel.info_gold, panel.info_income, panel.shell.heading, panel.back_button]:
			kept = kept and shared.is_visible_in_tree()
	check.call(kept, "City, Build and Recruit each open, and name, treasury, income, status and Map stay on every tab")
	check.call(panel.info_gold.text.contains(str(instance.state.factions[1].gold))
		and panel.info_income.text.contains(str(Economy.settlement_income(home))), "the header shows the engine's treasury and daily income")
	# Every inspection tap a player can make: all plots and all cards. None may spend, build or recruit.
	for building: String in Construction.BUILDINGS:
		panel._building_tapped(building)
		if panel.building_sheet.visible:
			panel.building_sheet.action.pressed.emit()  # the second tap of a double tap
		panel.close_building()
		panel.build_tab.cards[building].pressed.emit()
		panel.close_building()
	check.call(instance.state.snapshot() == before, "inspecting every building, even with double taps, changes nothing in the campaign")
	panel._building_tapped("Barracks")
	check.call(panel.tabs.current_tab == panel.TAB_RECRUIT and panel.recruit_tab.focus_troop == "spearmen",
		"tapping a finished military building opens recruiting on its troop")
	panel._building_tapped("Stables")
	check.call(panel.building_sheet.visible and panel.building_sheet.reason.text.contains("Archery Range") == ("Archery Range" in Construction.BUILDINGS["Stables"].requires)
		and panel.building_sheet.reason.text.begins_with("Build ") and panel.building_sheet.action.disabled,
		"tapping a locked building names what must be built first and cannot start work")
	panel.close_building()

static func _construction(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var game = instance.state
	game.factions[1].gold = 5000
	panel.tabs.current_tab = panel.TAB_CITY
	panel._refresh()
	var open: int = CityUi.startable(game, home)
	check.call(panel.banner.title.text == "No construction in progress" and panel.banner.detail.text.contains(str(open))
		and panel.banner.choose.is_visible_in_tree(), "with idle builders the status counts what can be started and offers to choose: %s, %s, %d" % [panel.banner.title.text, panel.banner.detail.text, open])
	panel.banner.choose.pressed.emit()
	check.call(panel.tabs.current_tab == panel.TAB_BUILD, "Choose opens the Build tab")
	await _frames(tree)
	var smallest := Vector2.INF
	var largest := Vector2.ZERO
	var agree := true
	for building: String in Construction.BUILDINGS:
		var card: Button = panel.build_tab.cards[building]
		smallest = smallest.min(card.size)
		largest = largest.max(card.size)
		var now: Dictionary = CityUi.building_state(game, home, building)
		var allowed: bool = game.construction_restriction(1, home.tile, building).is_empty()
		agree = agree and allowed == (now.id == "available") and card.accessibility_name.begins_with(building + " · ")
	check.call(largest - smallest <= Vector2.ONE * 1.01, "all building cards are the same size: %s to %s" % [smallest, largest])
	check.call(agree, "a card reads Available exactly when the engine would accept the project")
	# Unaffordable.
	game.factions[1].gold = 10
	panel._refresh()
	panel.open_building("Market")
	check.call(CityUi.building_state(game, home, "Market").id == "need_gold" and panel.build_tab.cards["Market"].line.text.contains("short")
		and panel.building_sheet.action.disabled and panel.building_sheet.reason.text.contains(str(int(Construction.BUILDINGS["Market"].cost) - 10)),
		"without the gold the card and the details say how much is missing and Build is off")
	# Starting and finishing.
	game.factions[1].gold = 5000
	panel.open_building("Market")
	var plan: Dictionary = Construction.BUILDINGS["Market"]
	panel.building_sheet.opened_at -= panel.building_sheet.GUARD_MS
	panel.building_sheet.action.pressed.emit()
	await _frames(tree)
	check.call(home.get("pending_construction", {}).get("building", "") == "Market" and game.factions[1].gold == 5000 - int(plan.cost)
		and not panel.building_sheet.visible, "Build starts the project once at the engine's price and closes the details")
	var days: int = int(home.pending_construction.completes_day) - game.day
	check.call(panel.banner.title.text.contains("Market") and panel.banner.picture.is_visible_in_tree() and panel.banner.picture.texture != null
		and panel.banner.bar.is_visible_in_tree() and panel.banner.detail.text.contains(CityUi.days_text(days))
		and panel.banner.detail.text.contains("Day %d" % int(home.pending_construction.completes_day)),
		"the status shows the building, its picture, progress, days left and completion day: %s, %s, %d" % [panel.banner.title.text, panel.banner.detail.text, days])
	var busy := 0
	for building: String in Construction.BUILDINGS:
		if panel.build_tab.cards[building].accessibility_name.contains("Busy"):
			busy += 1
	panel.open_building("Archery Range")
	check.call(busy == 0 and panel.building_sheet.visible and panel.building_sheet.action.disabled
		and panel.building_sheet.reason.text.contains("Market is under construction until Day %d" % int(home.pending_construction.completes_day)),
		"other buildings stay open to inspection and say when building can begin; nothing is labelled Busy")
	panel.close_building()
	var income_before: int = Economy.settlement_income(home)
	while game.day < 1 + days:
		game.end_turn(game.player)
	while game.player != 1:
		game.end_turn(game.player)
	panel._refresh()
	check.call(home.buildings.has("Market") and panel.scene.status_of("Market") == "built" and panel.banner.title.text == "Market completed"
		and Economy.settlement_income(home) > income_before and panel.info_income.text.contains(str(Economy.settlement_income(home))),
		"a finished building stands in the city, is announced in the status and raises the income shown")

static func _recruitment(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var game = instance.state
	var recruit = panel.recruit_tab
	game.factions[1].gold = 5000
	home.erase("pending_construction")
	if not home.buildings.has("Archery Range"):
		home.buildings.append("Archery Range")
	home.production["archers"] = {"reserve": 6, "days_remaining": 3}
	home.production["spearmen"] = {"reserve": 12, "days_remaining": 2}
	home.garrison = {"spearmen": 10}
	home.garrison_capacity = 30
	# The hero starts with his leadership used up, so the first orders show the garrison's side.
	var army: Dictionary = game.factions[1].armies[game.visiting_army_id(home.tile)]
	var kept_army: Dictionary = army.duplicate(true)
	army.troops = {"spearmen": game.leadership(army)}
	panel.open(game, home.tile, panel.TAB_RECRUIT)
	await _frames(tree)
	var spear = recruit.rows["spearmen"]
	var archer = recruit.rows["archers"]
	check.call(recruit.recruit_button.disabled and recruit.recruit_button.text == "Choose troops" and recruit.select_button.text == "Select all"
		and recruit.quantities.is_empty() and panel.lanes.hero_lane.leadership.text == "Leadership %d / %d" % [game.leadership(army), game.leadership(army)],
		"the order starts empty, and a full hero shows it: %s" % panel.lanes.hero_lane.leadership.text)
	var sizes := {}
	for troop: String in recruit.rows:
		var row = recruit.rows[troop]
		if row.size_label.is_visible_in_tree() and row.size_icon.is_visible_in_tree() and row.plus.accessibility_description.contains(" %s " % row.size_label.text):
			sizes[troop] = int(row.size_label.text)
	check.call(sizes == {"spearmen": 1, "archers": 2, "cavalry": 3, "giant_eagles": 4, "heavy_shooters": 12},
		"every row, built or not, shows what one troop takes of leadership or room: %s" % sizes)
	check.call(spear.controls.visible and archer.controls.visible and spear.supply.text == "+16 in 2 days"
		and recruit.rows["cavalry"].visit.visible and not recruit.rows["cavalry"].controls.visible,
		"every built troop has a counter and its next supply; the others point to the missing building")
	var gold: int = game.factions[1].gold
	spear.plus.pressed.emit()
	spear.plus.pressed.emit()
	spear.minus.pressed.emit()
	archer.most.pressed.emit()
	var cost: int = int(Production.LINES["spearmen"].price) + 6 * int(Production.LINES["archers"].price)
	check.call(recruit.quantities == {"spearmen": 1, "archers": 6} and recruit.totals.text == "7 selected"
		and recruit.recruit_button.text == "Recruit 7 · %d gold" % cost
		and recruit.remaining.text == "%d gold left" % (gold - cost) and game.factions[1].gold == gold,
		"minus, plus and Max build a mixed order whose totals are shown before anything is spent")
	recruit.recruit_button.pressed.emit()
	check.call(game.factions[1].gold == gold - cost and recruit.note.text == "7 joined the garrison." and home.garrison == {"spearmen": 11, "archers": 6}
		and home.production.spearmen.reserve == 11 and home.production.archers.reserve == 0 and recruit.quantities.is_empty(),
		"Recruit buys exactly the order shown")
	check.call(not archer.controls.visible and home.production.archers.reserve == 0, "an empty reserve offers no counter")
	# Select all limited by gold, then by room; both say what is left out.
	game.factions[1].gold = 35
	recruit.open(game, home.tile)
	recruit.select_button.pressed.emit()
	check.call(recruit.quantities.get("spearmen", 0) == 3 and recruit.note.text == "Not enough gold for more Spearmen." and game.factions[1].gold == 35
		and recruit.select_button.text == "Clear", "Select all within a small treasury takes what it pays for, and spends nothing: %s" % recruit.note.text)
	recruit.select_button.pressed.emit()
	check.call(recruit.quantities.is_empty() and recruit.select_button.text == "Select all", "Clear empties the order")
	game.factions[1].gold = 5000
	home.garrison = {"spearmen": 28}
	recruit.open(game, home.tile)
	recruit.select_button.pressed.emit()
	check.call(recruit.quantities.get("spearmen", 0) == 2 and recruit.note.text == "%s and the garrison are full." % recruit._army_name() and spear.plus.disabled,
		"with little room Select all takes what fits, and says that both sides are full: %s" % recruit.note.text)
	# The hero first, then the garrison, in two taps; slower troops are announced before paying.
	home.garrison = {"spearmen": 28}
	home.production.spearmen.reserve = 12
	army.troops = {"spearmen": game.leadership(army) - 5}
	recruit.open(game, home.tile)
	recruit.select_button.pressed.emit()
	var had: int = army.troops.spearmen
	check.call(recruit.preview.hero.quantities.spearmen == 5 and recruit.preview.garrison.quantities.spearmen == 2
		and panel.lanes.hero_lane.cell("spearmen").arriving == 5 and panel.lanes.garrison_lane.cell("spearmen").arriving == 2
		and panel.lanes.hero_lane.leadership.text == "Leadership %d / %d" % [had + 5, had + 5] and panel.lanes.garrison_lane.leadership.text == "Leadership 30 / 30",
		"before payment each lane shows what it gets and its room: %s | %s" % [panel.lanes.hero_lane.leadership.text, panel.lanes.garrison_lane.leadership.text])
	recruit.recruit_button.pressed.emit()
	check.call(army.troops.spearmen == had + 5 and home.garrison.spearmen == 30
		and recruit.note.text == "5 joined %s, 2 joined the garrison." % recruit._army_name(), "one purchase fills the hero, then the garrison: %s" % recruit.note.text)
	home.garrison = {"spearmen": 20}
	army.troops = {"cavalry": 2}
	recruit.open(game, home.tile)
	spear.plus.pressed.emit()
	check.call(recruit.note.text.begins_with("%s will move %d a day, not %d." % [recruit._army_name(), recruit.preview.hero.movement_after, recruit.preview.hero.movement_before])
		and recruit.preview.hero.movement_after < recruit.preview.hero.movement_before, "troops that slow the hero are announced before payment: %s" % recruit.note.text)
	var untouched: Dictionary = game.snapshot()
	spear.info.button_pressed = true
	var projection: Dictionary = recruit.preview.hero
	check.call(spear.details.visible and spear.details.text.contains("Daily move %d to %d" % [projection.movement_before, projection.movement_after])
		and spear.details.text.contains("Army Power %d to %d" % [projection.power_before, projection.power_after])
		and game.snapshot() == untouched, "opening troop details shows engine projections without changing the campaign")
	# Several armies in the city: a tab serves its hero, and the map keeps its selection.
	var selected: int = game.selected_army_id(1) if game.has_method("selected_army_id") else game._selected_armies[1]
	var other: Dictionary = army.duplicate(true)
	other.heroes[0].id = 9901
	other.heroes[0].name = "Rowan"
	other.troops = {"spearmen": game.leadership(other)}
	game.factions[1].armies[9901] = other
	recruit.refresh()
	panel.lanes.choose(9901)
	check.call(recruit.army_id == 9901 and recruit.hero_id == 9901 and panel.lanes.hero_lane.heading.text == "Rowan"
		and recruit.quantities == {"spearmen": 1} and game._selected_armies[1] == selected and recruit.recruit_button.disabled == recruit.quantities.is_empty(),
		"another hero's tab serves that hero and keeps the order: %s" % recruit.quantities)
	check.call(spear.details.text.contains("Garrison power") and not spear.details.text.contains("Daily move"),
		"switching to a full visitor removes the movement forecast for a garrison-only purchase")
	spear.info.button_pressed = false
	game.factions[1].armies.erase(9901)
	recruit.refresh()
	check.call(recruit.quantities.is_empty() and recruit.army_id == selected, "when that army is gone the order is cleared")
	# A larger troop that would push smaller ones out of the hero's army.
	home.garrison = {"spearmen": 25}
	army.troops = {"spearmen": game.leadership(army) - 6}
	for troop: String in ["cavalry", "giant_eagles"]:
		home.buildings.append(Production.LINES[troop].building)
		home.production[troop] = {"reserve": 2, "days_remaining": 2}
	recruit.open(game, home.tile)
	recruit.rows["cavalry"].most.pressed.emit()
	check.call(recruit.rows["giant_eagles"].plus.disabled and recruit.note.text.contains("More %s would push smaller troops out." % recruit.rows["giant_eagles"].title.text),
		"an Eagle that would push the Cavalry out is explained, although the garrison has room: %s" % recruit.note.text)
	for troop: String in ["cavalry", "giant_eagles"]:
		home.buildings.erase(Production.LINES[troop].building)
		home.production.erase(troop)
	# Without a hero everything joins the garrison.
	var tile: Vector2i = army.tile
	army.tile = Vector2i(-1, -1)
	panel._refresh()
	check.call(not panel.lanes.hero_lane.visible and recruit.army_id == 0 and recruit.quantities.is_empty() and recruit.note.text.begins_with("No hero here."),
		"without a hero in the city the troops join the garrison: %s" % recruit.note.text)
	# A tired garrison stack tires its recruits (#896).
	var before := {"fatigue": home.garrison_fatigue, "reserve": home.production.spearmen.reserve, "gold": game.factions[1].gold, "room": home.garrison_capacity}
	home.garrison_fatigue = {"spearmen": [{"quantity": home.garrison.spearmen, "spent": Vector2i(1, 2)}]}
	home.production.spearmen.reserve = 5
	home.garrison_capacity += 10
	game.factions[1].gold = 1000
	panel._refresh()
	var quiet: bool = not recruit.note.text.contains("tired")
	recruit.rows["spearmen"].plus.pressed.emit()
	check.call(quiet and recruit.note.text.contains("New Spearmen in the garrison join tired ones: 4 moves left today."),
		"Recruit says before payment that new troops join tired ones: %s" % recruit.note.text)
	recruit.quantities.clear()
	home.garrison_fatigue = before.fatigue
	home.production.spearmen.reserve = before.reserve
	home.garrison_capacity = before.room
	game.factions[1].gold = before.gold
	army.tile = tile
	army.merge(kept_army, true)
	panel._refresh()
	# A full reserve, then a purchase quoted before the city changed.
	home.production.spearmen = {"reserve": int(Production.LINES["spearmen"].cap), "days_remaining": 1}
	recruit.open(game, home.tile)
	check.call(spear.supply.text == "Full", "a full reserve says so instead of promising more")
	spear.plus.pressed.emit()
	home.production.spearmen.reserve = 5
	gold = game.factions[1].gold
	recruit.recruit_button.pressed.emit()
	check.call(game.factions[1].gold == gold and recruit.quantities.is_empty() and recruit.note.text.contains("nothing was bought"),
		"an order quoted before the city changed buys nothing and asks again")
	home.production.spearmen = {"reserve": 0, "days_remaining": 1}
	var stock_day: int = game.day
	while game.day == stock_day or game.player != 1:
		game.end_turn(game.player)
	panel._refresh()
	check.call(home.production.spearmen.reserve == int(Production.LINES["spearmen"].batch) and spear.controls.visible,
		"when the supply arrives the row offers it")

## Holding plus, an occupied or overfull city, a waiting decision, and captured or long-named cities.
static func _refusals_and_names(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var game = instance.state
	var recruit = panel.recruit_tab
	var spear = recruit.rows["spearmen"]
	var kept: Dictionary = home.duplicate(true)
	game.factions[1].gold = 5000
	home.garrison = {"spearmen": 10}
	home.production["spearmen"] = {"reserve": 12, "days_remaining": 2}
	home.production["archers"] = {"reserve": 0, "days_remaining": 2}
	panel.open(game, home.tile, panel.TAB_RECRUIT)
	await _frames(tree)
	spear.plus.button_down.emit()
	for tick in 3:
		recruit._repeat.timeout.emit()
	spear.plus.button_up.emit()
	spear.plus.pressed.emit()
	var held: int = recruit.quantities.get("spearmen", 0)
	spear.most.pressed.emit()
	check.call(held == 3 and recruit.quantities.spearmen == 12 and recruit._repeat.is_stopped(),
		"holding plus counts once per repeat, lifting adds nothing, and Max still works afterwards: %d, %s" % [held, recruit.quantities])
	# The engine refuses purchases while a decision waits on the map.
	var visitor: int = game.visiting_army_id(home.tile)
	var army: Dictionary = game.factions[1].armies[visitor]
	var had_site: bool = game.locations.has(army.tile)
	var site: Dictionary = game.locations.get(army.tile, {}).duplicate(true)
	game.locations[army.tile] = {"chest": {"gold": 1}}
	var gold: int = game.factions[1].gold
	recruit.recruit_button.pressed.emit()
	check.call(game.factions[1].gold == gold and recruit.note.text.contains("Finish the decision") and recruit.quantities.is_empty(),
		"with a decision waiting on the map nothing is bought and the reason is given: %s" % recruit.note.text)
	if had_site:
		game.locations[army.tile] = site
	else:
		game.locations.erase(army.tile)
	var had_troops: Dictionary = army.troops
	army.troops = {"spearmen": game.leadership(army)}
	home.garrison = {"spearmen": int(home.garrison_capacity) + 5}
	recruit.open(game, home.tile)
	check.call(spear.plus.disabled and spear.most.disabled and recruit.select_button.disabled and panel.lanes.garrison_lane.leadership.get_theme_color("font_color") == RealmUi.BAD,
		"with a full hero, a garrison over its capacity takes no more troops and shows it in red: %s" % panel.lanes.garrison_lane.leadership.text)
	army.troops = had_troops
	home.garrison = {"spearmen": 10}
	home.occupied_this_turn = true
	panel._refresh()
	check.call(spear.plus.disabled and recruit.select_button.disabled and recruit.recruit_button.disabled and spear.supply.text == "Paused"
		and recruit.note.text.contains("Day %d" % Economy.resume_day(home, game.day)) and CityUi.startable(game, home) == 0,
		"an occupied city recruits and builds nothing and names the day it resumes: %s" % recruit.note.text)
	home.occupied_this_turn = false
	home.civilization = "Human"
	home.name = "The Ancient Citadel of Northern Ravenholm"
	panel._refresh()
	await _frames(tree)
	var named := true
	for troop: String in recruit.rows:
		named = named and recruit.rows[troop].title.text == SettlementSummary.troop_name(troop, "Human") and recruit.rows[troop].portrait.texture != null
	for building: String in Construction.BUILDINGS:
		named = named and CityUi.building_art(building, "Human") != null
	check.call(named, "a captured city shows its own troops and buildings")
	check.call(panel.shell.heading.text == home.name and not panel.shell.heading.get_global_rect().intersects(panel.info_gold.get_global_rect())
		and panel.get_viewport_rect().grow(1.0).encloses(panel.info_gold.get_global_rect()), "a long city name never pushes the treasury off or covers it")
	home.clear()
	home.merge(kept)
	panel._refresh()

## The header button names where it leads, and leads there, from every way into the city.
static func _ways_back(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var routes := {
		"the Kingdom Report": func() -> void:
			instance._open_kingdom()
			instance._manage_settlement_from_kingdom(home.tile),
		"the Kingdom Report's Build": func() -> void:
			instance._open_kingdom()
			instance._build_from_kingdom(home),
		"the city list on the map": func() -> void: instance._show_settlement_management(home.tile, false),
		"the end-of-turn list": func() -> void: instance._go_to_unfinished(home.tile),
	}
	for route: String in routes:
		instance._close_settlement_management()
		routes[route].call()
		await _frames(tree)
		var opened: bool = panel.is_visible_in_tree()
		var report: bool = route.contains("Report")
		var label: String = panel.back_button.accessibility_name
		panel.back_button.pressed.emit()
		await _frames(tree)
		check.call(opened and not panel.is_visible_in_tree() and label == ("Back to Kingdom" if report else "Back to map")
			and instance.kingdom_overview.visible == report and instance.board_and_controls.is_visible_in_tree() != report,
			"after coming from %s the header button reads %s and returns there" % [route, label])
		if report:
			instance._close_kingdom()

static func _map_indicators(check: Callable, tree: SceneTree, instance, home: Dictionary) -> void:
	var game = instance.state
	home.pending_construction = {"building": "Town Hall", "completes_day": game.day + 3}
	home.turn_updates = {}
	instance._close_settlement_management()
	await _frames(tree)
	# Route markers can collapse the city list. Measure the visible cards after reopening it.
	if instance.city_chip.is_visible_in_tree():
		instance.city_chip.pressed.emit()
		await _frames(tree)
	check.call(instance.city_items.is_visible_in_tree(), "city strip is visible before checking its layout")
	var suffix := "%d_%d" % [home.tile.x, home.tile.y]
	var alert: Control = instance.city_items.find_child("CityAlert" + suffix, true, false)
	var days: Label = alert.find_child("CityStripNumber", true, false) if alert != null else null
	var troops: Control = instance.city_items.find_child("CityTroops" + suffix, true, false)
	check.call(alert != null and alert.get_meta("alert") == "in_progress" and days != null and days.text == "3d"
		and troops != null and troops.accessibility_name.begins_with(str(CityUi.reserve_total(home))),
		"the city card shows days left and troops ready side by side")
	if alert != null and days != null and troops != null:
		var card: Control = instance.city_items.find_child("CityRibbonCard" + suffix, true, false)
		var apart := not troops.get_global_rect().intersects(alert.get_global_rect()) and not troops.get_global_rect().intersects(days.get_global_rect())
		check.call(apart and card.get_global_rect().grow(1.0).encloses(troops.get_global_rect()) and troops.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"the two indicators do not overlap, stay on the card and let taps through")

## The room numbers, "Garrison", and the place of a merged army among several are whole at every size; only a hero's name may be cut.
static func _boxes_whole(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var game = instance.state
	var recruit = panel.recruit_tab
	var id: int = game.visiting_army_id(home.tile)
	var army: Dictionary = game.factions[1].armies[id]
	var kept: Dictionary = army.duplicate(true)
	var capacity: int = home.garrison_capacity
	var second: Dictionary = army.heroes[0].duplicate(true)
	second.id = 9902
	army.heroes[0].name = "Seraphine"
	army.heroes.append(second)
	for hero: Dictionary in army.heroes:
		hero.leadership = 120
	var other: Dictionary = kept.duplicate(true)
	other.heroes[0].id = 9901
	game.factions[1].armies[9901] = other
	home.garrison_capacity = 120
	var gold: int = game.factions[1].gold
	var stock: Dictionary = home.production.duplicate(true)
	game.factions[1].gold = 90000
	home.production.spearmen.reserve = 400
	for window: Vector2i in [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 664), Vector2i(430, 932), Vector2i(667, 375), Vector2i(844, 390), Vector2i(820, 1180), Vector2i(1280, 720)]:
		tree.root.size = window
		panel.open(game, home.tile, panel.TAB_RECRUIT)
		for filled: bool in [false, true]:
			if filled:
				recruit.select_button.pressed.emit()
			await _frames(tree)
			var cut := PackedStringArray()
			for label: Label in [panel.lanes.hero_lane.power, panel.lanes.hero_lane.leadership, panel.lanes.garrison_lane.heading, panel.lanes.garrison_lane.power, panel.lanes.garrison_lane.leadership]:
				var needed: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
				if needed > label.size.x + 1.0:
					cut.append("%s needs %d of %d" % [label.text, needed, label.size.x])
			check.call(cut.is_empty() and panel.lanes.garrison_lane.leadership.text.ends_with("120 / 120" if filled else "/ 120") and (recruit.preview.total_cost > 0) == filled
				and panel.get_viewport_rect().grow(1.0).encloses(recruit.footer.get_global_rect())
				and panel.get_viewport_rect().grow(1.0).encloses(panel.lanes.get_global_rect()),
				"both lanes are whole at %s, order %s: %s, %s, footer %s, %s" % [window, "filled" if filled else "empty", panel.lanes.hero_lane.leadership.text, panel.lanes.garrison_lane.leadership.text, recruit.footer.get_global_rect(), ", ".join(cut)])
	game.factions[1].gold = gold
	home.production = stock
	game.factions[1].armies.erase(9901)
	game.factions[1].armies[id] = kept
	home.garrison_capacity = capacity

## Nothing important may be cut off or need scrolling in the area Safari leaves on an iPhone 14, or at the other sizes.
static func _fits(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	instance._show_settlement_management(home.tile, false)
	for window: Vector2i in [Vector2i(390, 844), Vector2i(390, 664), Vector2i(375, 667), Vector2i(430, 932), Vector2i(320, 568), Vector2i(844, 390)]:
		tree.root.size = window
		await _frames(tree)
		var view: Rect2 = panel.get_viewport_rect()
		var points: float = CityUi.unit(panel)
		var problems := PackedStringArray()
		for tab: int in [panel.TAB_CITY, panel.TAB_BUILD, panel.TAB_RECRUIT]:
			panel.tabs.current_tab = tab
			await _frames(tree)
			var must: Array[Control] = [panel.back_button, panel.banner, panel.tab_strip, panel.info_gold]
			if tab == panel.TAB_RECRUIT:
				must.append_array([panel.recruit_tab.recruit_button, panel.recruit_tab.select_button])
				if window.y == 568:
					must.erase(panel.banner)  # it makes way for the troops for sale on the shortest phones (#888)
			if tab != panel.TAB_BUILD:
				must.append_array([panel.lanes.garrison_lane, panel.lanes.manage_button, panel.lanes.hint])
			# On an iPhone 14, with or without Safari's bars, every building card is in view without scrolling. City and Recruit
			# keep the troops at the bottom at all times (#888), so there the page above them scrolls.
			if window.x in [375, 390, 430] and tab == panel.TAB_BUILD:
				var shown: Dictionary = panel.build_tab.cards
				var area: Rect2 = panel.shell.content.get_global_rect().grow(1.0)
				for key: String in shown:
					if not area.encloses(shown[key].get_global_rect()):
						problems.append("%s needs scrolling" % key)
			for control: Control in must:
				if not control.is_visible_in_tree() or not view.grow(1.0).encloses(control.get_global_rect()):
					problems.append("%s is cut off on tab %d" % [control.name, tab])
				if control is Button and (control.size.y < 43.5 * points or control.size.x < 43.5 * points):
					problems.append("%s is small" % control.name)
		panel.open_building("Aerie")
		await _frames(tree)
		for control: Control in [panel.building_sheet.action, panel.building_sheet.close]:
			if not view.grow(1.0).encloses(control.get_global_rect()):
				problems.append("%s is cut off" % control.name)
		panel.close_building()
		if panel.visitor_id != 0:
			panel.tabs.current_tab = panel.TAB_CITY
			await _frames(tree)
			for place: Control in panel.lanes.hero_lane.troops.get_children() + panel.lanes.garrison_lane.troops.get_children():
				if not place.is_visible_in_tree() or not view.grow(1.0).encloses(place.get_global_rect()) \
						or minf(place.size.x, place.size.y) < (43.5 if window.x >= 375 else 39.0) * points:
					problems.append("a place of a lane is hidden or small: %s" % (place.size / points))
		else:
			problems.append("no visiting army to check the lanes with")
		check.call(problems.is_empty(), "city controls are whole and touch sized at %s: %s" % [window, ", ".join(problems)])
	await _boxes_whole(check, tree, instance, panel, home)
	# The fullest Recruit page: five troops on offer, too little gold and a note saying so, between Safari's bars.
	tree.root.size = Vector2i(390, 664)
	var game = instance.state
	var kept: Dictionary = home.duplicate(true)
	var gold: int = game.factions[1].gold
	home.garrison = {}
	home.garrison_capacity = 60
	for troop: String in Production.LINES:
		if not home.buildings.has(Production.LINES[troop].building):
			home.buildings.append(Production.LINES[troop].building)
		home.production[troop] = {"reserve": int(Production.LINES[troop].cap), "days_remaining": 3}
	game.factions[1].gold = 60
	panel.open(game, home.tile, panel.TAB_RECRUIT)
	panel.recruit_tab.select_button.pressed.emit()
	await _frames(tree)
	var list: Rect2 = panel.shell.content.get_global_rect().grow(1.0)
	var outside := PackedStringArray()
	for troop: String in panel.recruit_tab.rows:
		if not list.encloses(panel.recruit_tab.rows[troop].get_global_rect()):
			outside.append(troop)
	var view: Rect2 = panel.get_viewport_rect().grow_individual(-8.0, 0.0, -8.0, 0.0)
	var squeezed := PackedStringArray()
	panel._refresh()
	await _frames(tree)
	for troop: String in panel.recruit_tab.rows:
		var row = panel.recruit_tab.rows[troop]
		var title: Label = row.title
		var needed: float = title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		if needed > title.size.x + 1.0 or row.get_global_rect().end.x > view.end.x - 12.0:
			squeezed.append("%s %d of %d, row ends %d" % [title.text, needed, title.size.x, row.get_global_rect().end.x])
	check.call(squeezed.is_empty(), "troop names are whole and rows stay inside the frame: %s" % ", ".join(squeezed))
	home.civilization = "Human"
	panel._refresh()
	check.call(outside.size() <= panel.recruit_tab.rows.size() - 2 and panel.recruit_tab.preview.total_cost == 60 and panel.recruit_tab.note.text.contains("Not enough gold")
		and panel.get_viewport_rect().encloses(panel.recruit_tab.recruit_button.get_global_rect()),
		"two whole troops, the order, its explanation and both lanes fit between Safari's bars; the rest scroll: outside %s, note %s" % [outside, panel.recruit_tab.note.text])
	# The longest explanation: an army with little room, and gold for only part of the order.
	for purse: int in [400, 60]:
		home.garrison_capacity = 10
		game.factions[1].gold = purse
		panel.recruit_tab.open(game, home.tile)
		panel.recruit_tab.select_button.pressed.emit()
		await _frames(tree)
		outside.clear()
		for troop: String in panel.recruit_tab.rows:
			if not list.encloses(panel.recruit_tab.rows[troop].get_global_rect()):
				outside.append(troop)
		check.call(outside.size() <= panel.recruit_tab.rows.size() - 2 and panel.get_viewport_rect().encloses(panel.recruit_tab.recruit_button.get_global_rect()),
			"a long Select all explanation leaves two rows and the buttons in view (%s, %d gold): outside %s, note %s" % [home.civilization, purse, outside, panel.recruit_tab.note.text])
	# The smallest usual iPhone, with a hero who gets slower and too little gold for the rest.
	home.civilization = "Human"
	home.garrison_capacity = 60
	game.factions[1].gold = 700
	tree.root.size = Vector2i(375, 667)
	await _frames(tree)
	panel.recruit_tab.open(game, home.tile)
	panel.recruit_tab.select_button.pressed.emit()
	await _frames(tree)
	list = panel.shell.content.get_global_rect().grow(1.0)
	outside.clear()
	for troop: String in panel.recruit_tab.rows:
		var row = panel.recruit_tab.rows[troop]
		var needed: float = row.title.get_theme_font("font").get_string_size(row.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, row.title.get_theme_font_size("font_size")).x
		if not list.encloses(row.get_global_rect()) or needed > row.title.size.x + 1.0:
			outside.append(troop)
	check.call(outside.size() <= panel.recruit_tab.rows.size() - 2 and panel.recruit_tab.note.text.contains("will move") and panel.recruit_tab.note.text.ends_with("Gold is short."),
		"at 375x667 two whole troops and both warnings fit: outside %s, note %s" % [outside, panel.recruit_tab.note.text])
	game.factions[1].gold = 60
	panel._refresh()
	for window: Vector2i in [Vector2i(320, 568), Vector2i(844, 390)]:
		tree.root.size = window
		await _frames(tree)
		panel.recruit_tab.open(game, home.tile)
		panel.recruit_tab.select_button.pressed.emit()
		await _frames(tree)
		var picked: Array = panel.recruit_tab.rows.keys().filter(func(troop: String) -> bool: return int(panel.recruit_tab.quantities.get(troop, 0)) > 0)
		check.call(not picked.is_empty() and panel.shell.content.get_global_rect().grow(1.0).encloses(panel.recruit_tab.rows[picked[0]].get_global_rect()),
			"Select all brings the troop it chose into view at %s: %s, %s in %s" % [window, picked, panel.recruit_tab.rows[picked[0]].get_global_rect(), panel.shell.content.get_global_rect()])
	home.clear()
	home.merge(kept)
	game.factions[1].gold = gold
	panel._refresh()
	tree.root.size = Vector2i(390, 844)

## A refresh never swaps the hero under the Hire button, and a hold never swallows a later activation.
static func _steady_choices(check: Callable, tree: SceneTree, instance, panel, home: Dictionary) -> void:
	var kept: Dictionary = home.duplicate(true)
	if not home.buildings.has("Tavern"):
		home.buildings.append("Tavern")
	panel.open(instance.state, home.tile, panel.TAB_CITY)
	panel._visit("Tavern")
	await _frames(tree)
	var tavern = panel.tavern_view
	var offered: int = tavern.option.item_count
	if offered > 1:
		tavern.option.select(1)
		tavern._describe()
	var hero: int = tavern.option.get_selected_id()
	var words: String = tavern.recruit_button.text
	tree.root.size = Vector2i(390, 664)
	await _frames(tree)
	panel._refresh()
	check.call(offered > 1 and tavern.option.get_selected_id() == hero and tavern.recruit_button.text == words,
		"the chosen hero stays chosen when the window changes size: %d offered, %s" % [offered, tavern.recruit_button.text])
	tree.root.size = Vector2i(390, 844)
	home.clear()
	home.merge(kept)
	panel.open(instance.state, home.tile, panel.TAB_RECRUIT)
	await _frames(tree)
	var plus: Button = panel.recruit_tab.rows["spearmen"].plus
	plus.button_down.emit()
	panel.recruit_tab._repeated = true
	plus.button_up.emit()
	plus.pressed.emit()
	var after_hold: int = int(panel.recruit_tab.quantities.get("spearmen", 0))
	await _frames(tree)
	plus.pressed.emit()
	check.call(after_hold == 0 and int(panel.recruit_tab.quantities.get("spearmen", 0)) == 1,
		"after a hold, plus answers a screen reader or keyboard at once: %d then %d" % [after_hold, int(panel.recruit_tab.quantities.get("spearmen", 0))])
	check.call(CityUi.counted("Cyclopes", 1) == "Cyclops" and CityUi.counted("Archers", 1) == "Archer" and CityUi.counted("Spearmen", 1) == "Spearman",
		"one troop is named in the singular")

static func _save_and_resume(check: Callable, game, home: Dictionary) -> void:
	var path := "user://test-city-resume-%d.save" % Time.get_ticks_usec()
	var written: bool = CampaignSave.write(game, false, path) == OK
	var loaded: Dictionary = CampaignSave.read(path)
	DirAccess.remove_absolute(path)
	check.call(written and loaded.error == OK, "a city with work under way saves and loads")
	if loaded.error != OK:
		return
	var restored = loaded.state
	var again: Dictionary = restored.factions[1].capital
	check.call(again.pending_construction == home.pending_construction and again.production == home.production
		and again.buildings == home.buildings and CityUi.building_state(restored, again, "Town Hall").id == "building"
		and CityUi.reserve_total(again) == CityUi.reserve_total(home), "a saved city resumes with the same work under way and the same reserves")
