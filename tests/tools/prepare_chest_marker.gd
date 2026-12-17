extends SceneTree

const SOURCE := "res://assets/map-markers/treasure-chest-source.png"
const OUTPUT := "res://assets/map-markers/treasure-chest.png"
const TARGET_SIZE := Vector2i(256, 256)

func _initialize() -> void:
    var image := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
    if image.is_empty() or image.get_size().x != image.get_size().y \
        or image.detect_alpha() == Image.ALPHA_NONE:
        push_error("Treasure chest source must be a square transparent PNG")
        quit(1)
        return
    image.resize(TARGET_SIZE.x, TARGET_SIZE.y, Image.INTERPOLATE_LANCZOS)
    var error := image.save_png(ProjectSettings.globalize_path(OUTPUT))
    if error != OK:
        push_error("Could not write compact treasure chest sprite: %s" % error)
        quit(1)
        return
    print("Saved original treasure chest artwork at %s" % OUTPUT)
    quit(0)
