extends SceneTree

const SOURCE := "res://assets/map-markers/obelisk-source.png"
const OUTPUT := "res://assets/map-markers/obelisk-reward.png"
const TARGET_SIZE := Vector2i(256, 256)

func _initialize() -> void:
    var image := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
    if image.is_empty() or image.detect_alpha() == Image.ALPHA_NONE:
        push_error("Obelisk source must be a transparent PNG")
        quit(1)
        return
    var side := maxi(image.get_size().x, image.get_size().y)
    var square := Image.create(side, side, false, Image.FORMAT_RGBA8)
    square.fill(Color.TRANSPARENT)
    var offset := Vector2i((side - image.get_size().x) / 2, (side - image.get_size().y) / 2)
    square.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
    square.resize(TARGET_SIZE.x, TARGET_SIZE.y, Image.INTERPOLATE_LANCZOS)
    var error := square.save_png(ProjectSettings.globalize_path(OUTPUT))
    if error != OK:
        push_error("Could not write compact obelisk sprite: %s" % error)
        quit(1)
        return
    print("Saved original obelisk artwork at %s" % OUTPUT)
    quit(0)
