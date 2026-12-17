extends SceneTree

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const AttackFixture = preload("res://tests/targeted_attack_acceptance.gd")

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
