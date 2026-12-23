extends PanelContainer

const PANEL_ART = preload("res://assets/ui/command-panel-v1.png")
const FRAME_MARGIN := 42.0

var _panel_style := StyleBoxTexture.new()

func _ready() -> void:
    _panel_style.texture = PANEL_ART
    for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        _panel_style.set_texture_margin(side, FRAME_MARGIN)
        _panel_style.set_content_margin(side, 18.0 if side in [SIDE_LEFT, SIDE_RIGHT] else 14.0)
    add_theme_stylebox_override("panel", _panel_style)
