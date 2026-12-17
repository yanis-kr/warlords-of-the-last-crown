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
	var army = game.selected_army(1)
	army.heroes[0].scouting = 9
	army.movement_spent = Vector2i(Game.Movement.army_allowance(army) - 4,
		Game.Movement.army_allowance(army))
	var consent: Dictionary = game.preview_targeted_attack(1, AttackFixture.Target, 13)
	var committed: Dictionary = game.commit_targeted_attack(1, AttackFixture.Target, consent)
	if committed.get("status") != "day_stop" or game.targeted_attack_intent(1).is_empty():
		printerr("The authoritative targeted-attack contract did not create the expected day-stop intent")
		quit(4)
		return
	# Keep an unchanged-force copy for visible direct-continuation/handoff
	# acceptance. The primary artifact below remains the changed-force case.
	var unchanged_game = Game.new()
	if not unchanged_game.restore_snapshot(game.snapshot()):
		printerr("Could not clone the accepted persistent-order state")
		quit(8)
		return
	if not unchanged_game.end_turn(1) or not unchanged_game.end_turn(2):
		printerr("Could not advance unchanged-force fixture through the visible turn boundary")
		quit(8)
		return
	var unchanged_intent := unchanged_game.targeted_attack_intent(1)
	var unchanged_verification = Game.new()
	if not unchanged_verification.restore_snapshot(unchanged_game.snapshot()):
		printerr("Could not clone unchanged-force intent for continuation validation")
		quit(8)
		return
	var unchanged_continuation: Dictionary = unchanged_verification.continue_targeted_attack(1)
	if unchanged_intent.is_empty() or unchanged_continuation.get("status") == "reconfirm":
		printerr("Unchanged-force intent did not persist without renewed consent after handoff")
		quit(8)
		return
	var unchanged_path := output_path.get_basename() + "-unchanged.save"
	var unchanged_write: Error = CampaignSave.write(unchanged_game, true, unchanged_path)
	if unchanged_write != OK:
		printerr("Could not write unchanged-force persistent-order fixture: %s" % error_string(unchanged_write))
		quit(8)
		return
	var unchanged_loaded: Dictionary = CampaignSave.read(unchanged_path)
	if unchanged_loaded.get("error") != OK or not unchanged_loaded.get("awaiting_handoff", false) \
			or unchanged_loaded.state.snapshot() != unchanged_game.snapshot():
		printerr("Unchanged-force persistent-order fixture did not round-trip through CampaignSave.read")
		quit(9)
		return
	# Change the known target's force after saving the approach order. The
	# authoritative continuation contract must pause and require new consent.
	game.selected_army(2).troops = {"spearmen": 80}
	var revalidation := game.continue_targeted_attack(1)
	if revalidation.get("status") != "reconfirm" or game.targeted_attack_intent(1).is_empty():
		printerr("Changed target force did not require fresh consent")
		quit(7)
		return
	var write_error: Error = CampaignSave.write(game, false, output_path)
	if write_error != OK:
		printerr("Could not write campaign fixture: %s" % error_string(write_error))
		quit(5)
		return
	var loaded: Dictionary = CampaignSave.read(output_path)
	if loaded.get("error") != OK or loaded.state.snapshot() != game.snapshot():
		printerr("Generated campaign fixture did not round-trip through CampaignSave.read")
		quit(6)
		return
	print(JSON.stringify({"fixture": "persistent-attack-day-stop-reconfirm", "path": output_path,
		"bytes": FileAccess.get_file_as_bytes(output_path).size(), "save_version": CampaignSave.VERSION,
		"status": committed.status, "revalidation": revalidation.status,
		"intent": game.targeted_attack_intent(1), "unchanged_intent": unchanged_intent,
		"unchanged_continuation": unchanged_continuation.status, "round_trip": true}))
	quit(0)
