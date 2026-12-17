extends RefCounted

const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")

static func run(check: Callable) -> void:
    var chest := Image.load_from_file(ProjectSettings.globalize_path(
        "res://assets/map-markers/treasure-chest.png"))
    check.call(chest.get_size() == Vector2i(256, 256)
        and chest.get_pixel(0, 0).a == 0.0
        and chest.get_used_rect().size.x > 200
        and chest.get_used_rect().size.y > 200,
        "treasure chest sprite is a transparent, high-resolution square map marker")
    check.call(TerrainBoard.CHEST_REWARD != TerrainBoard.MARKER_ATLAS,
        "treasure landmark renderer uses original high-resolution artwork")
