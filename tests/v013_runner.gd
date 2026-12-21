extends SceneTree

var failed := 0
func check(value: bool, description: String) -> void:
    if value:
        print("PASS: ", description)
    else:
        failed += 1
        printerr("FAIL: ", description)

func _initialize() -> void:
    preload("res://tests/v013_ai_audit.gd").run(check)
    quit(1 if failed > 0 else 0)
