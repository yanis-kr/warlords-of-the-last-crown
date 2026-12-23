extends SceneTree
var failed := 0
func check(value: bool, description: String) -> void:
    if not value:
        failed += 1
        printerr("FAIL: ", description)
    else:
        print("PASS: ", description)
func _initialize() -> void:
    preload("res://tests/recruit_all_acceptance.gd").run(check)
    preload("res://tests/recruit_split_acceptance.gd").run(check)
    preload("res://tests/action_queue_acceptance.gd").run(check)
    quit(1 if failed else 0)
