extends Control

## A kingdom's shield in its color, with a plain crown (#917).

var color := Color.WHITE
var edge := RealmUi.GOLD:
    set(value):
        edge = value
        queue_redraw()
var line := 1.5

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
    var deep := Color.from_hsv(color.h, minf(color.s * 1.9, 0.85), 0.72)
    var outline := PackedVector2Array()
    for point: Vector2 in [Vector2(0, 0.06), Vector2(0.5, 0), Vector2(1, 0.06), Vector2(1, 0.5), Vector2(0.86, 0.76),
            Vector2(0.5, 1), Vector2(0.14, 0.76), Vector2(0, 0.5)]:
        outline.append(point * size)
    draw_colored_polygon(outline, deep)
    draw_colored_polygon(PackedVector2Array([outline[1], outline[2], outline[3], outline[4], outline[5]]), deep.darkened(0.22))
    outline.append(outline[0])
    draw_polyline(outline, edge, line, true)
    var c := Vector2(0.5, 0.44) * size
    var r := size.x * 0.28
    draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.5), c + Vector2(-r * 0.45, r * 0.1),
        c + Vector2(0, -r * 0.8), c + Vector2(r * 0.45, r * 0.1), c + Vector2(r, -r * 0.5), c + Vector2(r, r * 0.7)]), RealmUi.GOLD)
