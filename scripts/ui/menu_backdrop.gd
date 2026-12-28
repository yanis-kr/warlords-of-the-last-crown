extends Control

## The illustrated landscape behind the start screens. Shows the mountains, the river and the castle on the ridge in
## portrait, and darkens only what lies behind text.

const LANDSCAPE = preload("res://assets/backgrounds/last-light.webp")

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
    # Anchor the castle on wide displays. Portrait keeps the sky and the forge in view.
    var portrait := size.y / size.x >= 1.38
    # Short browser viewports need the full stretch of land between castle and forge.
    if portrait:
        seen.y = maxf(seen.y, art.y * 0.81)
    var crop := (art - seen) * Vector2(0.5, 0.35)
    if portrait:  # the foot of the forge stands just above the fade; below the painting there is only navy
        crop.y = maxf(art.y * 0.60 - seen.y * 0.555, 0.0)
    var shown := minf(seen.y, art.y - crop.y)
    draw_texture_rect_region(LANDSCAPE, Rect2(0, 0, size.x, size.y * shown / seen.y), Rect2(crop, Vector2(seen.x, shown)))
    var navy := Color("061122")
    # The sky stays dark down to the line under the title, which needs a contrast of 4.5 (#787), and is clear at the castle.
    var sky := Color(navy, 0.62 if not portrait else 0.55)
    var held := size.y * 0.2
    draw_rect(Rect2(0, 0, size.x, held), sky)
    draw_polygon(PackedVector2Array([Vector2(0, held), Vector2(size.x, held),
        Vector2(size.x, size.y * 0.36), Vector2(0, size.y * 0.36)]),
        PackedColorArray([sky, sky, Color(navy, 0), Color(navy, 0)]))
    var begin := 0.51 if portrait else 0.38
    var end := 0.615 if portrait else 0.56
    draw_polygon(PackedVector2Array([Vector2(0, size.y * begin), Vector2(size.x, size.y * begin),
        Vector2(size.x, size.y * end), Vector2(0, size.y * end)]),
        PackedColorArray([Color(navy, 0.0), Color(navy, 0.0), navy, navy]))
    draw_rect(Rect2(0, size.y * end, size.x, size.y * (1.0 - end)), navy)
    if veil > 0.0:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08, veil))
