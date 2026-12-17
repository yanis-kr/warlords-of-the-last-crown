extends SceneTree

const Game := preload("res://scripts/core/game_state.gd")
const CampaignSave := preload("res://scripts/core/campaign_save.gd")
const AttackFixture := preload("res://tests/targeted_attack_acceptance.gd")
const Grass := Game.Movement.Terrain.GRASSLAND
const Forest := Game.Movement.Terrain.FOREST
const Hills := Game.Movement.Terrain.HILLS
const Mountains := Game.Movement.Terrain.MOUNTAINS
const Road := Game.Movement.Terrain.ROAD
const Water := Game.Movement.Terrain.WATER

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].strip_edges().is_empty():
		printerr("Expected one absolute output path after --")
		quit(2)
		return
	var game = AttackFixture._fixture()
	game.locations.clear()
	game.factions[1].scouted_landmarks.clear()
	for tile: Vector2i in game.terrain:
		game.terrain[tile] = Grass
	for x in range(4, 9):
		for y in range(5, 11):
			if (x + y) % 2 == 0:
				game.terrain[Vector2i(x, y)] = Forest
	for y in range(5, 11):
		game.terrain[Vector2i(9, y)] = Hills
	for x in range(13, 17):
		for y in range(5, 12):
			game.terrain[Vector2i(x, y)] = Mountains
	for y in range(7, 10):
		game.terrain[Vector2i(10, y)] = Water
	game.terrain[Vector2i(12, 8)] = Water
	for x in [9, 11, 13, 14]:
		game.terrain[Vector2i(x, 8)] = Road
	game.selected_army(1).tile = Vector2i(7, 8)
	game.selected_army(1).troops = {"cavalry": 4}
	game.selected_army(1).heroes[0].scouting = 5
	game.selected_army(2).tile = Vector2i(15, 10)
	game.selected_army(2).troops = {"spearmen": 3}
	var monster := Vector2i(8, 10)
	game.locations[monster] = {"name": "Wandering monster", "guarded": true,
		"guardians": {"spearmen": 2}, "neutral_encounter": true}
	game._update_scouting(1)
	for x in range(3, 18):
		for y in range(4, 14):
			var tile := Vector2i(x, y)
			if not game._visible[1].has(tile):
				game._explored[1][tile] = true
	var output_path: String = args[0]
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_path.get_base_dir())
	if mkdir_error != OK:
		printerr("Cannot create fixture directory: %s" % error_string(mkdir_error))
		quit(3)
		return
	var write_error: Error = CampaignSave.write(game, false, output_path)
	if write_error != OK:
		printerr("Cannot write map fixture: %s" % error_string(write_error))
		quit(4)
		return
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Map fixture did not round-trip through CampaignSave.read")
		quit(5)
		return
	print(JSON.stringify({"fixture": "illustrated-map", "path": output_path,
		"bytes": FileAccess.get_file_as_bytes(output_path).size(),
		"save_version": CampaignSave.VERSION, "round_trip": true}))
	quit(0)
