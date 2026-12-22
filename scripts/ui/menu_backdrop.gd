extends Control

## The illustrated landscape behind the start screens. Shows the mountains, the river and the castle on the ridge in
## portrait, and darkens only what lies behind text.

const LANDSCAPE = preload("res://assets/backgrounds/menu-landscape-v1.png")
const FOCUS_X := 0.84  # which part of the wide painting a phone sees (0 = left edge, 1 = right edge)

var veil := 0.0:  # 0 = only the soft shade at the foot, 1 = fully dark
    set(value):
        veil = value
        queue_redraw()

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    resized.connect(queue_redraw)

func _draw() -> void:
    if size.x <= 0.0 or size.y <= 0.0:
        return
    var art := LANDSCAPE.get_size()
    var zoom := maxf(size.x / art.x, size.y / art.y)
    var seen := size / zoom
    draw_texture_rect_region(LANDSCAPE, Rect2(Vector2.ZERO, size), Rect2(Vector2((art.x - seen.x) * FOCUS_X, (art.y - seen.y) * 0.5), seen))
    if veil > 0.0:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08, veil))
    var clear := Color(0.05, 0.04, 0.03, 0.0)
    var shade := Color(0.05, 0.04, 0.03, 0.55)
    draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.45), Vector2(size.x, size.y * 0.45), size, Vector2(0, size.y)]),
        PackedColorArray([clear, clear, shade, shade]))
