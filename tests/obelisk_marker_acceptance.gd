extends RefCounted

const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")

static func run(check: Callable) -> void:
    var obelisk := Image.load_from_file(ProjectSettings.globalize_path(
        "res://assets/map-markers/obelisk-reward.png"))
    check.call(obelisk.get_size() == Vector2i(256, 256)
        and obelisk.get_pixel(0, 0).a == 0.0
        and obelisk.get_used_rect().size.x > 100
        and obelisk.get_used_rect().size.y > 200,
        "obelisk marker is a transparent, upright high-resolution map sprite")
    check.call(TerrainBoard.OBELISK_REWARD != TerrainBoard.MARKER_ATLAS,
        "fragment landmark renderer uses original high-resolution artwork")
