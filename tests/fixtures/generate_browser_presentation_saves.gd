extends SceneTree

## Deterministic campaign saves for the v0.12 presentation browser acceptance (battle presenter, victory summary).
## Both come from the engine's own paths: a real adjacent-guard layout for the live battle and a real captured battle
## followed by the defeat of the last rival for the campaign summary.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Game = preload("res://scripts/core/game_state.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0].strip_edges().is_empty():
		printerr("Expected one absolute output directory after --")
		quit(2)
		return
	var directory := args[0]
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		printerr("Could not create fixture directory")
		quit(3)
		return
	if not _write(_battle_game(), directory.path_join("battle-presentation.save")) \
			or not _write(_victory_game(), directory.path_join("campaign-victory.save")):
		quit(4)
		return
	quit(0)

func _flat_game() -> Game:
	var game := Game.new(1, 42)
	var gate: Vector2i = game.selected_army(1).tile
	for dx in range(-9, 10):
		for dy in range(-9, 10):
			var cell := gate + Vector2i(dx, dy)
			if game.terrain.has(cell) and not game.footprint_cells.has(cell) and absi(dx) + absi(dy) > 1:
				game.terrain[cell] = Game.Movement.Terrain.GRASSLAND
				game.locations.erase(cell)
	return game

## One neutral guard three squares east of the hero; the hero army is the standard 8 spearmen and 8 archers, so the
## fight lasts several rounds and both armies lose troops.
func _battle_game() -> Game:
	var game := _flat_game()
	var gate: Vector2i = game.selected_army(1).tile
	game.locations[gate + Vector2i(3, 0)] = {"name": "East Guard", "guarded": true,
		"guardians": {"spearmen": 9, "archers": 5, "cavalry": 2}, "neutral_encounter": true}
	game._update_scouting(1)
	return game

func _victory_game() -> Game:
	var game := _flat_game()
	var army: Dictionary = game.selected_army(1)
	var rival: Dictionary = game.selected_army(2)
	var target: Vector2i = army.tile + Vector2i(2, 0)
	rival.tile = target
	rival.troops = {"spearmen": 4}
	game._update_scouting(1)
	army.tile = target + Vector2i.LEFT
	game._update_scouting(1)
	var consent: Dictionary = game.preview_targeted_attack(1, target)
	if consent.get("status") != "ready" or game.commit_targeted_attack(1, target, consent).get("status") != "attacked":
		printerr("Victory fixture could not resolve its battle")
		return null
	# The last rival is gone: no army and no settlement remains, so the engine's own evaluation ends the campaign.
	game.factions[2].armies.clear()
	for settlement: Dictionary in game.settlements():
		if settlement.owner == 2:
			settlement.owner = 1
	game._evaluate_victory()
	if game.campaign_outcome == Game.CampaignOutcome.ONGOING:
		printerr("Victory fixture did not end the campaign")
		return null
	return game

func _write(game: Game, path: String) -> bool:
	if game == null:
		return false
	if CampaignSave.write(game, false, path) != OK:
		printerr("Could not write %s" % path)
		return false
	var loaded: Dictionary = CampaignSave.read(path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("%s did not round-trip" % path)
		return false
	print(JSON.stringify({"fixture": path.get_file(), "bytes": FileAccess.get_file_as_bytes(path).size()}))
	return true
