extends SceneTree

var failed := 0
func check(value: bool, description: String) -> void:
    if value:
        print("PASS: ", description)
    else:
        failed += 1
        printerr("FAIL: ", description)

func _initialize() -> void:
    preload("res://tests/v012_milestone_a_acceptance.gd").run(check)
    await preload("res://tests/v012_report_layout_acceptance.gd").run(check, self)
    preload("res://tests/v012_artifact_combat_acceptance.gd").run(check)
    preload("res://tests/v012_visit_audit_acceptance.gd").run(check)
    preload("res://tests/v012_milestone_b_acceptance.gd").run(check)
    await preload("res://tests/v012_milestone_c_acceptance.gd").run(check, self)
    preload("res://tests/action_queue_acceptance.gd").run(check)
    quit(1 if failed > 0 else 0)
