extends SceneTree

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const AttackFixture = preload("res://tests/targeted_attack_acceptance.gd")
const Game = preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].strip_edges().is_empty():
		printerr("Expected one absolute output path after --")
		quit(2)
		return
	var output_path := args[0]
	var directory_error := DirAccess.make_dir_recursive_absolute(output_path.get_base_dir())
	if directory_error != OK:
		printerr("Could not create fixture directory: %s" % error_string(directory_error))
		quit(3)
		return
	var game = AttackFixture._fixture()
	var hidden_variant = AttackFixture._fixture()
	# This paired file differs only in the hostile force that the visible map
	# does not disclose. Both use the same deterministic scouting/terrain setup.
	hidden_variant.selected_army(2).troops = {"archers": 4}
	hidden_variant.selected_army(2).heroes[0].level = 7
	var base_preview: Dictionary = game.preview_targeted_attack(1, AttackFixture.Target, 13)
	var hidden_preview: Dictionary = hidden_variant.preview_targeted_attack(1, AttackFixture.Target, 13)
	if base_preview != hidden_preview:
		printerr("Paired fog fixtures changed the public poor-disclosure preview")
		quit(7)
		return
	var paired_path := output_path.get_basename() + "-hidden-force.save"
	var paired_write: Error = CampaignSave.write(hidden_variant, false, paired_path)
	if paired_write != OK:
		printerr("Could not write paired hidden-force fixture: %s" % error_string(paired_write))
		quit(8)
		return
	var paired_loaded: Dictionary = CampaignSave.read(paired_path)
	if paired_loaded.get("error") != OK or paired_loaded.state.snapshot() != hidden_variant.snapshot():
		printerr("Paired hidden-force fixture did not round-trip through CampaignSave.read")
		quit(9)
		return
	if not _write_crown_battle(output_path.get_base_dir()) or not _write_dragon_visit(output_path.get_base_dir()) \
			or not _write_gate_fixtures(output_path.get_base_dir()) or not _write_queue_fixture(output_path.get_base_dir()) \
			or not _write_carousel_overflow_fixture(output_path.get_base_dir()) \
			or not _write_settlement_heroes_fixture(output_path.get_base_dir()) \
			or not _write_showcase_fixture(output_path.get_base_dir()) \
			or not _write_raven_showcase_fixture(output_path.get_base_dir()) \
			or not _write_combat_preview_fixture(output_path.get_base_dir()) \
			or not _write_capture_fixture(output_path.get_base_dir()) 			or not _write_capture_fixture(output_path.get_base_dir(), true) \
			or not _write_report_history_fixture(output_path.get_base_dir()):
		quit(10)
		return
	var write_error: Error = CampaignSave.write(game, false, output_path)
	if write_error != OK:
		printerr("Could not write campaign fixture: %s" % error_string(write_error))
		quit(4)
		return
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Generated campaign fixture did not round-trip through CampaignSave.read")
		quit(5)
		return
	print(JSON.stringify({"fixture": "route-consent", "path": output_path,
		"bytes": FileAccess.get_file_as_bytes(output_path).size(), "save_version": CampaignSave.VERSION,
		"round_trip": true}))
	quit(0)

func _write_report_history_fixture(directory: String) -> bool:
	# A real adjacent attack, so the retained battle record comes from the engine path.
	var game = AttackFixture._fixture()
	var attacker: Dictionary = game.selected_army(1)
	attacker.tile = AttackFixture.Target + Vector2i.LEFT
	attacker.heroes[0].scouting = 2
	game._update_scouting(1)
	var consent: Dictionary = game.preview_targeted_attack(1, AttackFixture.Target)
	if consent.get("status") != "ready" or game.commit_targeted_attack(1, AttackFixture.Target, consent).get("status") != "attacked":
		printerr("Report history fixture could not resolve its attack")
		return false
	if game.report_history(1, false).is_empty():
		printerr("Report history fixture retained no battle record")
		return false
	var output_path := directory.path_join("report-history.save")
	if CampaignSave.write(game, false, output_path) != OK:
		printerr("Could not write report history fixture")
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot() \
			or loaded.state.report_history(1, false).is_empty():
		printerr("Report history fixture did not round-trip")
		return false
	return true

func _write_settlement_heroes_fixture(directory: String) -> bool:
	var game := Game.new(1, 42)
	var army: Dictionary = game.selected_army(1)
	var second: Dictionary = Game.Heroes.create(game._next_hero_id, "Warden", "Mira")
	second.portrait_variant = "female"
	game._next_hero_id += 1
	second.equipment = {"boots": "boots_of_the_windwalker"}
	var third: Dictionary = Game.Heroes.create(game._next_hero_id, "Ranger", "Rowan")
	game._next_hero_id += 1
	army.heroes.append(second)
	army.heroes.append(third)
	army.combined_number = 1
	var output_path := directory.path_join("settlement-heroes.save")
	game.settle_hero_troops()  # heroes were added by hand
	if CampaignSave.write(game, false, output_path) != OK:
		printerr("Could not write settlement heroes fixture")
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Settlement heroes fixture did not round-trip")
		return false
	return true

## v0.11 screens fixture: the capital with a visiting hero and backpack artifacts, a friendly army beside the
## gate for Meet and Exchange, and all four improvement sites in view (one already used by the hero).
func _write_showcase_fixture(directory: String) -> bool:
	var game := Game.new(1, 42)
	var army: Dictionary = game.selected_army(1)
	var gate: Vector2i = army.tile
	var second: Dictionary = Game.Heroes.create(game._next_hero_id, "Warden", "Mira")
	second.portrait_variant = "female"
	game._next_hero_id += 1
	army.heroes.append(second)
	army.combined_number = 1
	army.heroes[0].backpack.append_array([Game.Artifacts.IRON_HELM, Game.Artifacts.SWORD])
	army.heroes[0].equipment = {"boots": Game.Artifacts.BOOTS}
	army.heroes[0].scouting = 6
	var neighbour := gate + Vector2i(2, 0)
	if not game.add_scenario_army(1, Game.Scenario.create_warlord_army(game._next_hero_id + 5, neighbour, {"spearmen": 6, "archers": 4})):
		printerr("Showcase fixture could not add the neighbouring army")
		return false
	var sites := {
		"defense_bonus": ["Fountain of Endurance", 0.05, "+5% troop defense", Vector2i(2, -3)],
		"scouting": ["Ranger's Lodge", 1, "+1 scouting", Vector2i(3, -3)],
		"experience": ["Library", 200, "+200 XP", Vector2i(4, -3)],
		"leadership": ["Warrior's Academy", 10, "+10 leadership", Vector2i(5, -3)],
	}
	for attribute: String in sites:
		var entry: Array = sites[attribute]
		var tile: Vector2i = gate + entry[3]
		game.terrain[tile] = Game.Movement.Terrain.GRASSLAND
		game.locations[tile] = {"name": entry[0], "guarded": false,
			"improvement": {"attribute": attribute, "bonus": entry[1], "description": entry[2]}}
		game._visible[1][tile] = true
		game._explored[1][tile] = true
	army.heroes[0].visited_improvements[gate + sites.defense_bonus[3]] = true
	game._update_scouting(1)
	var output_path := directory.path_join("showcase.save")
	game.settle_hero_troops()  # heroes were added by hand
	if CampaignSave.write(game, false, output_path) != OK:
		printerr("Could not write showcase fixture")
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Showcase fixture did not round-trip")
		return false
	# The hero screen spec also needs a second item for two slots, to swap one for the other (#556).
	army.heroes[0].backpack.append_array(["marching_boots", Game.Artifacts.HELM])
	if CampaignSave.write(game, false, directory.path_join("hero-artifacts.save")) != OK:
		printerr("Could not write hero artifacts fixture")
		return false
	return true

## v0.13 Raven Crown visual showcase (a TEST FIXTURE, never shipped): the Extra Small map with the whole northern half
## explored so its river, bridges, roads, forest, mountains and snow are in view, three extra owned hamlets for the Cities
## carousel, and seven heroes whose remaining movement is exactly 0, 1, 3, 6, 9, 12 and 15 points. One Orange army is
## in view so both kingdom banners show; the Orange half stays unexplored and the campaign rules, map and balance are untouched.
func _write_raven_showcase_fixture(directory: String) -> bool:
	var Settlement = load("res://scripts/core/settlement.gd")
	var Footprints = load("res://scripts/core/footprints.gd")
	var game := Game.new(1, 42)
	game.computer_faction = 2  # the reference configuration: Blue against the automatic Orange kingdom (TAD v0.14)
	var names := ["Eastford", "Westford", "Northbank"]
	var gates := [Vector2i(9, 7), Vector2i(14, 7), Vector2i(19, 7)]
	var data: Dictionary = game.snapshot()
	for index in 3:
		# Level a plain meadow under each hamlet so the showcase map reads cleanly (fixture only; scenario data is untouched).
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				data.terrain[gates[index] + Vector2i(dx, dy)] = Game.Movement.Terrain.GRASSLAND
				data.locations.erase(gates[index] + Vector2i(dx, dy))
		var hamlet: Dictionary = Settlement.create(gates[index], "Human", 1, {"spearmen": 3})
		hamlet.name = names[index]
		data.hamlets[gates[index]] = hamlet
	var cells: Dictionary = Footprints.build(data, data.scenario_id, data.map_size)
	if cells.is_empty():
		printerr("Raven showcase fixture footprints rejected the hamlets")
		return false
	Footprints.connect_roads(data.terrain, cells, data.locations)
	if not game.restore_snapshot(data):
		printerr("Raven showcase fixture snapshot was rejected")
		return false
	# Seven heroes with exact remaining movement.
	var targets := [6, 12, 1, 9, 0, 15, 3]
	var classes := ["Warlord", "Warden", "Ranger", "Warlord", "Ranger", "Warden", "Warlord"]
	var home: Vector2i = game.selected_army(1).tile
	var placed := 0
	var armies: Array = [game.selected_army(1)]
	for y in range(home.y - 1, home.y + 8):
		for x in range(home.x - 3, home.x + 6):
			if placed >= 6:
				break
			var tile := Vector2i(x, y)
			if tile == home or not game._is_free_army_tile(1, tile, {"spearmen": 4}) or game.footprint_cells.has(tile):
				continue
			var army: Dictionary = Game.Scenario.create_warlord_army(30 + placed, tile, {"spearmen": 4, "archers": 4})
			army.heroes[0] = Game.Heroes.create(30 + placed, classes[placed + 1], "%s %d" % [classes[placed + 1], placed + 2])
			# The scenario's three-hero faction limit is a campaign rule; this showcase deliberately exceeds it to fill the carousel.
			army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
			game._store_army(1, army)
			game._next_hero_id = maxi(game._next_hero_id, army.heroes[0].id + 1)
			armies.append(game.factions[1].armies[game.army_id_at(1, tile)])
			placed += 1
	if placed != 6:
		printerr("Raven showcase fixture could not place six more heroes (placed %d)" % placed)
		return false
	for index in armies.size():
		var army: Dictionary = armies[index]
		var base_points: int = Game.Movement.army_allowance(army) / Game.Movement.UNITS_PER_POINT
		var target: int = targets[index]
		var bonus := maxi(target - base_points, 0)
		army.heroes[0].movement_bonus = army.heroes[0].movement_bonus + bonus
		var points: int = Game.Movement.army_allowance(army) / Game.Movement.UNITS_PER_POINT
		army.movement_spent = Vector2i(points - target, points)
	# One visible Orange (computer) army in the explored north so the review shows both kingdoms' banners (TAD v0.14).
	var rival_tile := Vector2i(-1, -1)
	for y in range(home.y + 4, home.y + 8):
		for x in range(home.x + 3, home.x + 7):
			var candidate := Vector2i(x, y)
			if rival_tile.x < 0 and game._is_free_army_tile(2, candidate, {"spearmen": 6}) and not game.footprint_cells.has(candidate) 					and game.army_id_at(1, candidate) == 0 and not game.locations.has(candidate):
				rival_tile = candidate
	if rival_tile.x >= 0:
		var rival: Dictionary = Game.Scenario.create_warlord_army(90, rival_tile, {"spearmen": 6, "archers": 3})
		rival.heroes[0] = Game.Heroes.create(90, "Ranger", "Ranger of Orange")
		rival.troop_origins = Game.TroopRoster.from_counts(rival.troops, "Human")
		game._store_army(2, rival)
		game._next_hero_id = maxi(game._next_hero_id, 91)
		print("raven showcase: Orange army at %s" % rival_tile)
	else:
		printerr("raven showcase: no free tile for the Orange army")
	game._update_scouting(1)
	for y in range(0, 13):
		for x in range(0, game.map_size.x):
			game._explored[1][Vector2i(x, y)] = true
			game._visible[1][Vector2i(x, y)] = true
	var output_path := directory.path_join("raven-showcase.save")
	var raven_write: Error = CampaignSave.write(game, false, output_path)
	if raven_write != OK:
		printerr("Could not write Raven showcase fixture: %s" % error_string(raven_write))
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Raven showcase fixture did not round-trip")
		return false
	return true

func _write_capture_fixture(directory: String, with_friend := false) -> bool:
	# #575: Extra Small against the automatic Orange kingdom. A lightly held Orange hamlet lies two squares from the
	# selected Blue hero, who is ten points short of level 2, so the capture award also brings a level-up choice.
	# With a friend (army-management.save), a second Blue army stands one square behind the hero (#599, #557).
	var Settlement = load("res://scripts/core/settlement.gd")
	var Footprints = load("res://scripts/core/footprints.gd")
	var game := Game.new(1, 42)
	game.computer_faction = 2
	var data: Dictionary = game.snapshot()
	var gate := Vector2i(9, 7)
	for dy in range(-1, 2):
		for dx in range(-4, 5):
			data.terrain[gate + Vector2i(dx, dy)] = Game.Movement.Terrain.GRASSLAND
			data.locations.erase(gate + Vector2i(dx, dy))
	var hamlet: Dictionary = Settlement.create(gate, "Human", 2, {"spearmen": 1})
	hamlet.name = "Eastford"
	data.hamlets[gate] = hamlet
	var cells: Dictionary = Footprints.build(data, data.scenario_id, data.map_size)
	if cells.is_empty():
		printerr("Capture fixture footprints rejected the hamlet")
		return false
	Footprints.connect_roads(data.terrain, cells, data.locations)
	if not game.restore_snapshot(data):
		printerr("Capture fixture snapshot was rejected")
		return false
	var army: Dictionary = game.selected_army(1)
	army.tile = gate + Footprints.orientations(cells)[gate] * 2
	army.troops = {"spearmen": 20, "archers": 10}
	army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
	army.heroes[0].experience = Game.Heroes.experience_for_level(2) - 10
	if with_friend:
		var behind: Vector2i = army.tile + Footprints.orientations(cells)[gate]
		var friend: Dictionary = Game.Scenario.create_warlord_army(game._next_hero_id, behind, {"spearmen": 6, "cavalry": 2})
		friend.heroes[0] = Game.Heroes.create(game._next_hero_id, "Ranger", "Rowan")
		friend.troop_origins = Game.TroopRoster.from_counts(friend.troops, "Human")
		if not game.add_scenario_army(1, friend):
			printerr("Army management fixture could not place the friend at %s" % behind)
			return false
	game._update_scouting(1)
	for tile: Vector2i in cells:
		if cells[tile] == gate:
			game._explored[1][tile] = true
			game._visible[1][tile] = true
	if game.preview_combat_route(1, gate).is_empty():
		printerr("Capture fixture hero at %s cannot attack the hamlet at %s" % [army.tile, gate])
		return false
	var output_path := directory.path_join("army-management.save" if with_friend else "capture.save")
	if CampaignSave.write(game, false, output_path) != OK:
		printerr("Could not write capture fixture")
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Capture fixture did not round-trip")
		return false
	return true

func _write_combat_preview_fixture(directory: String) -> bool:
	# #503: a lone hero with a neutral guard three squares east (direct attack), a guard two squares north-east whose
	# zone squares are adjacent to it, a plain square for ordinary movement and a guard that nobody has scouted.
	# East is a sure defeat, so the second tap asks first; North is a sure victory, so it attacks at once (#562).
	var game := Game.new(1, 42)
	var gate: Vector2i = game.selected_army(1).tile
	for dx in range(-9, 10):
		for dy in range(-9, 10):
			var cell := gate + Vector2i(dx, dy)
			if game.terrain.has(cell) and not game.footprint_cells.has(cell) and absi(dx) + absi(dy) > 1:
				game.terrain[cell] = Game.Movement.Terrain.GRASSLAND
				game.locations.erase(cell)
	var guards := {"East Guard": Vector2i(3, 0), "North Guard": Vector2i(3, -3), "Hidden Guard": Vector2i(-2, 7)}
	for name: String in guards:
		game.locations[gate + guards[name]] = {"name": name, "guarded": true,
			"guardians": {"dragons": 1} if name == "East Guard" else {"spearmen": 2}, "neutral_encounter": true}
	game._update_scouting(1)
	game._visible[1].erase(gate + guards["Hidden Guard"])
	game._explored[1].erase(gate + guards["Hidden Guard"])
	var output_path := directory.path_join("combat-preview.save")
	if CampaignSave.write(game, false, output_path) != OK:
		printerr("Could not write combat preview fixture")
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Combat preview fixture did not round-trip")
		return false
	return true

func _write_gate_fixtures(directory: String) -> bool:
	var gate_game := Game.new(1, 42)
	var gate: Vector2i = gate_game.selected_army(1).tile
	var wall := gate + Vector2i.LEFT
	if not gate_game.move_direction(1, Vector2i.RIGHT):
		printerr("Could not move the fixture army off its castle gate")
		return false
	gate_game._visible[1][wall] = true
	gate_game._explored[1][wall] = true
	gate_game._visible[1].erase(gate)
	gate_game._explored[1].erase(gate)
	var hidden_path := directory.path_join("gate-target-unknown.save")
	var hidden_write: Error = CampaignSave.write(gate_game, false, hidden_path)
	if hidden_write != OK:
		printerr("Could not write unknown-gate fixture: %s" % error_string(hidden_write))
		return false
	gate_game._visible[1][gate] = true
	gate_game._explored[1][gate] = true
	var known_path := directory.path_join("gate-target-known.save")
	var known_write: Error = CampaignSave.write(gate_game, false, known_path)
	if known_write != OK:
		printerr("Could not write known-gate fixture: %s" % error_string(known_write))
		return false
	for save_path in [hidden_path, known_path]:
		var loaded: Dictionary = CampaignSave.read(save_path)
		if loaded.get("error") != OK:
			printerr("Gate fixture did not round-trip: %s" % save_path)
			return false
	var metadata := {"gate": {"x": gate.x, "y": gate.y}, "wall": {"x": wall.x, "y": wall.y},
		"focus": {"x": gate_game.selected_army(1).tile.x, "y": gate_game.selected_army(1).tile.y}}
	var metadata_file := FileAccess.open(directory.path_join("gate-target-fixture.json"), FileAccess.WRITE)
	if metadata_file == null:
		printerr("Could not write gate fixture metadata")
		return false
	metadata_file.store_string(JSON.stringify(metadata))
	metadata_file.close()
	return true

func _write_carousel_overflow_fixture(directory: String) -> bool:
	# Large scenario supports eight owned hero identities. Use distinct armies so
	# each contributes its 184-logical-pixel minimum carousel group width.
	var game = Game.new(1, 42, Game.LARGE)
	var home: Vector2i = game.selected_army(1).tile
	var added := 0
	for y in range(home.y - 8, home.y + 9):
		for x in range(home.x - 8, home.x + 9):
			if added >= 7:
				break
			var tile := Vector2i(x, y)
			if tile == home or not game._is_free_army_tile(1, tile, {"spearmen": 1}):
				continue
			var army = Game.Scenario.create_warlord_army(20 + added, tile, {"spearmen": 1})
			if not game.add_scenario_army(1, army):
				printerr("Could not add carousel overflow army %d at %s" % [20 + added, tile])
				return false
			added += 1
		if added >= 7:
			break
	var owned_armies: Array = game.army_roster(1, 1)
	var hero_count := 0
	for army_id in owned_armies:
		hero_count += game.factions[1].armies[army_id].heroes.size()
	if added != 7 or owned_armies.size() != 8 or hero_count != 8:
		printerr("Carousel fixture must contain eight owned one-hero cards: armies=%d heroes=%d" % [owned_armies.size(), hero_count])
		return false
	var output_path := directory.path_join("carousel-overflow.save")
	var write_error: Error = CampaignSave.write(game, false, output_path)
	if write_error != OK:
		printerr("Could not write carousel overflow fixture: %s" % error_string(write_error))
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Carousel overflow fixture did not round-trip through CampaignSave.read")
		return false
	print(JSON.stringify({"fixture": "carousel-overflow", "path": output_path,
		"owned_armies": owned_armies.size(), "hero_cards": hero_count, "round_trip": true}))
	return true

func _write_queue_fixture(directory: String) -> bool:
	var game := Game.new(1, 42)
	var home: Vector2i = game.selected_army(1).tile
	var second := Game.Scenario.create_warlord_army(3, home + Vector2i.RIGHT, {"spearmen": 1})
	if not game.add_scenario_army(1, second):
		printerr("Could not add the second actionable hero for queue navigation at %s" % (home + Vector2i.RIGHT))
		return false
	var queue_status: Dictionary = game.actions.status(game, 1, "")
	var hero_entries: Array = queue_status.entries.filter(func(key): return key is int)
	if hero_entries.size() < 2:
		printerr("Queue fixture does not expose two visible hero actions: %s" % JSON.stringify(queue_status))
		return false
	var output_path := directory.path_join("queue-navigation.save")
	var write_error: Error = CampaignSave.write(game, false, output_path)
	if write_error != OK:
		printerr("Could not write queue-navigation fixture: %s" % error_string(write_error))
		return false
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Queue-navigation fixture did not round-trip through CampaignSave.read")
		return false
	var metadata := {"home": {"x": home.x, "y": home.y}, "other": {"x": home.x + 1, "y": home.y}}
	var metadata_file := FileAccess.open(directory.path_join("queue-navigation-fixture.json"), FileAccess.WRITE)
	if metadata_file == null:
		printerr("Could not write queue-navigation fixture metadata")
		return false
	metadata_file.store_string(JSON.stringify(metadata))
	metadata_file.close()
	return true

func _write_crown_battle(directory: String) -> bool:
	var game := Game.new(1, 42)
	var army := game.selected_army(1)
	var rival := game.selected_army(2)
	rival.tile = army.tile + Vector2i.RIGHT
	rival.troops = {}
	rival.heroes[0].hp = 1
	game.buried_relic_recovered = true
	game._recover_artifact(2, rival.heroes[0], Game.Artifacts.HELM, rival.heroes, rival.tile)
	for tile: Vector2i in Game.Scenario.GUARDED_RELICS:
		Game.Artifacts.receive(army.heroes[0], Game.Scenario.GUARDED_RELICS[tile])
		game.factions[1].recovered_relics[Game.Scenario.GUARDED_RELICS[tile]] = true
		game.locations.erase(tile)
	game._update_scouting(1)
	game._update_scouting(2)
	if not _write_verified(game, directory.path_join("xs-crown.save")):
		return false
	for i in Game.AUTO_LOOT_LIMIT:
		army.heroes[0].backpack.append("guard_shield")
	return _write_verified(game, directory.path_join("xs-full.save")) and _write_two_cities(directory)

## The player owns both capitals; the rival's hero is still in the field.
func _write_two_cities(directory: String) -> bool:
	var game := Game.new(1, 42)
	game.selected_army(2).tile = game.selected_army(1).tile + Vector2i.RIGHT * 3  # out of the gate it no longer holds
	game.factions[2].capital.owner = 1
	game._update_scouting(1)
	return _write_verified(game, directory.path_join("two-cities.save")) and _write_won(directory)

## A campaign won against a Normal computer on day 12, with one battle lost.
func _write_won(directory: String) -> bool:
	var game := Game.new(1, 42)
	game.ai_difficulties = {2: 1}
	game.campaign_id = 4242
	game.day = 12
	game._campaign_stats[1].battles_lost = 1
	game.factions[2].armies.clear()
	for settlement: Dictionary in game.settlements():
		if settlement.owner == 2:
			settlement.owner = 1
	game._evaluate_victory()
	return game.winner == 1 and _write_verified(game, directory.path_join("xs-won.save"))

func _write_verified(game: Game, path: String) -> bool:
	if CampaignSave.write(game, false, path) != OK:
		return false
	var restored := CampaignSave.read(path)
	return restored.error == OK and restored.state.snapshot() == game.snapshot()

func _write_dragon_visit(directory: String) -> bool:
	var game := Game.new(1, 42)
	var army := game.selected_army(1)
	var lair := Vector2i(9, 15)
	army.heroes[0].leadership = 80
	army.tile = lair + Vector2i.LEFT
	game.terrain[army.tile] = Game.Movement.Terrain.GRASSLAND
	game.locations[lair].guarded = false
	game.locations[lair].guardians.clear()
	game.factions[1].gold = 1200
	army.troops = {"spearmen": 1}
	army.troop_origins = Game.TroopRoster.from_counts(army.troops, "Human")
	game._update_scouting(1)
	if not _write_verified(game, directory.path_join("xs-dragon.save")):
		return false
	return game.move_direction(1, Vector2i.RIGHT) and game.recruitment_limit(1, lair, "dragons", true) == 1
