extends VBoxContainer

const PANEL_ART = preload("res://assets/ui/command-panel-v1.png")
const FRAME_MARGIN := 42.0

var _panel_style := StyleBoxTexture.new()

func _ready() -> void:
    _panel_style.texture = PANEL_ART
    for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        _panel_style.set_texture_margin(side, FRAME_MARGIN)
    resized.connect(queue_redraw)

func _draw() -> void:
    draw_style_box(_panel_style, Rect2(Vector2.ZERO, size))
