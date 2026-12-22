class_name StatusBadge
extends Control

## Building status icon (TAD v0.12 3.1): a round badge with a procedural glyph and a distinct
## background per status, drawn in code like HeroIcon so it stays crisp and needs no atlas.
## Always pair with a text label; colour is never the only signal.

const COLORS := {
    "built": Color("2f8f4e"), "available": Color("d9a93c"), "building": Color("3a6ea5"),
    "need_gold": Color("e08a2e"), "locked": Color("8a9099"), "busy": Color("6e7681"),
    "occupied": Color("6e7681"), "battle": Color("b23a3a"), "levelup": Color("7a4fb0"), "troops": Color("3a8f8f"),
    "visitor": Color("2f6fc4"), "plus": Color("d9a93c"), "queued": Color("7d6a45"),
}
const INK := Color("0b1422")

var status_id := "available":
    set(value):
        status_id = value
        queue_redraw()

static func make(id: String, pixel_size: float = 28.0) -> StatusBadge:
    var badge := StatusBadge.new()
    badge.status_id = id
    badge.custom_minimum_size = Vector2(pixel_size, pixel_size)
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return badge

func _p(x: float, y: float) -> Vector2:
    var side := minf(size.x, size.y)
    return Vector2(x, y) * side + (size - Vector2.ONE * side) / 2.0

func _draw() -> void:
    var side := minf(size.x, size.y)
    var color: Color = COLORS.get(status_id, COLORS.locked)
    draw_circle(_p(0.5, 0.5), side * 0.48, INK)
    draw_circle(_p(0.5, 0.5), side * 0.42, color.darkened(0.25))
    draw_arc(_p(0.5, 0.5), side * 0.42, 0.0, TAU, 32, color.lightened(0.2), maxf(1.0, side * 0.04), true)
    var ink := Color("f4f0e0")
    var w := side * 0.09
    match status_id:
        "built":
            draw_polyline(PackedVector2Array([_p(0.28, 0.52), _p(0.44, 0.68), _p(0.74, 0.34)]), ink, w * 1.3, true)
        "queued":
            # Calendar page: work can begin on a later day.
            draw_rect(Rect2(_p(0.28, 0.32), Vector2(0.44, 0.42) * side), ink)
            draw_rect(Rect2(_p(0.28, 0.44), Vector2(0.44, 0.05) * side), color.darkened(0.4))
            draw_line(_p(0.40, 0.24), _p(0.40, 0.38), ink, w, true)
            draw_line(_p(0.60, 0.24), _p(0.60, 0.38), ink, w, true)
            draw_rect(Rect2(_p(0.52, 0.56), Vector2(0.12, 0.11) * side), color.darkened(0.4))
        "plus":
            draw_line(_p(0.28, 0.5), _p(0.72, 0.5), ink, w * 1.5, true)
            draw_line(_p(0.5, 0.28), _p(0.5, 0.72), ink, w * 1.5, true)
        "available":
            # Hammer: diagonal handle and a block head.
            draw_line(_p(0.34, 0.70), _p(0.64, 0.38), ink, w, true)
            draw_colored_polygon(PackedVector2Array([_p(0.50, 0.22), _p(0.78, 0.40), _p(0.68, 0.52), _p(0.40, 0.34)]), ink)
        "building":
            # Hourglass.
            draw_colored_polygon(PackedVector2Array([_p(0.30, 0.24), _p(0.70, 0.24), _p(0.52, 0.50), _p(0.48, 0.50)]), ink)
            draw_colored_polygon(PackedVector2Array([_p(0.48, 0.50), _p(0.52, 0.50), _p(0.70, 0.76), _p(0.30, 0.76)]), ink.darkened(0.25))
            draw_line(_p(0.28, 0.24), _p(0.72, 0.24), ink, w, true)
            draw_line(_p(0.28, 0.76), _p(0.72, 0.76), ink, w, true)
        "need_gold":
            draw_circle(_p(0.5, 0.5), side * 0.24, ink)
            draw_circle(_p(0.5, 0.5), side * 0.16, color.darkened(0.1))
            draw_line(_p(0.5, 0.40), _p(0.5, 0.60), ink, w * 0.8, true)
        "locked":
            draw_rect(Rect2(_p(0.32, 0.46), Vector2(0.36, 0.28) * side), ink)
            draw_arc(_p(0.5, 0.46), side * 0.14, PI, TAU, 16, ink, w, true)
        "battle":
            draw_line(_p(0.28, 0.72), _p(0.72, 0.28), ink, w, true)
            draw_line(_p(0.28, 0.28), _p(0.72, 0.72), ink, w, true)
        "levelup":
            draw_colored_polygon(PackedVector2Array([_p(0.5, 0.2), _p(0.76, 0.5), _p(0.6, 0.5), _p(0.6, 0.78), _p(0.4, 0.78), _p(0.4, 0.5), _p(0.24, 0.5)]), ink)
        "visitor":
            # Shield: a visiting hero stands at the gate.
            draw_colored_polygon(PackedVector2Array([_p(0.26, 0.24), _p(0.74, 0.24), _p(0.74, 0.54), _p(0.64, 0.70),
                _p(0.5, 0.80), _p(0.36, 0.70), _p(0.26, 0.54)]), ink)
        "troops":
            draw_circle(_p(0.5, 0.36), side * 0.12, ink)
            draw_colored_polygon(PackedVector2Array([_p(0.28, 0.76), _p(0.34, 0.54), _p(0.66, 0.54), _p(0.72, 0.76)]), ink)
        _:
            # Clock (busy / occupied).
            draw_arc(_p(0.5, 0.5), side * 0.26, 0.0, TAU, 24, ink, w * 0.8, true)
            draw_line(_p(0.5, 0.5), _p(0.5, 0.32), ink, w * 0.8, true)
            draw_line(_p(0.5, 0.5), _p(0.64, 0.56), ink, w * 0.8, true)
