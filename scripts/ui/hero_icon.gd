class_name HeroIcon
extends Control

## Small vector glyphs for the hero sheet (#471): stat and equipment icons drawn in code so they stay crisp
## at every scale and need no extra art files. Presentation only.

const GOLD := Color("f0c35a")
const STEEL := Color("b9c7d8")
const BLUE := Color("4f8fe0")
const BROWN := Color("b9763a")
const TEAL := Color("3fc9b0")

var kind := "attack":
    set(value):
        kind = value
        queue_redraw()
## Painted artifact illustration (A1, PR #583). When set it replaces the vector glyph.
var art: Texture2D = null:
    set(value):
        art = value
        queue_redraw()
var tint := Color.WHITE:
    set(value):
        tint = value
        queue_redraw()

static func make(icon_kind: String, pixel_size: float = 28.0) -> HeroIcon:
    var icon := HeroIcon.new()
    icon.kind = icon_kind
    icon.custom_minimum_size = Vector2(pixel_size, pixel_size)
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _p(x: float, y: float) -> Vector2:
    return Vector2(x, y) * minf(size.x, size.y) + (size - Vector2.ONE * minf(size.x, size.y)) / 2.0

func _poly(points: Array, color: Color) -> void:
    var packed := PackedVector2Array()
    for point: Vector2 in points:
        packed.append(_p(point.x, point.y))
    draw_colored_polygon(packed, color * tint)

func _line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
    draw_line(_p(a.x, a.y), _p(b.x, b.y), color * tint, width * minf(size.x, size.y), true)

func _circle(center: Vector2, radius: float, color: Color) -> void:
    draw_circle(_p(center.x, center.y), radius * minf(size.x, size.y), color * tint)

func _draw() -> void:
    if art != null:
        var side := minf(size.x, size.y)
        draw_texture_rect(art, Rect2((size - Vector2.ONE * side) / 2.0, Vector2.ONE * side), false, tint)
        return
    match kind:
        "attack", "weapon":
            _line(Vector2(0.22, 0.82), Vector2(0.78, 0.2), STEEL if kind == "weapon" else GOLD, 0.11)
            _line(Vector2(0.3, 0.55), Vector2(0.48, 0.73), BROWN, 0.1)
            _line(Vector2(0.2, 0.86), Vector2(0.3, 0.76), BROWN, 0.12)
            _poly([Vector2(0.78, 0.12), Vector2(0.9, 0.12), Vector2(0.9, 0.24), Vector2(0.8, 0.3)], STEEL)
        "defense", "shield":
            _poly([Vector2(0.14, 0.14), Vector2(0.86, 0.14), Vector2(0.86, 0.5), Vector2(0.5, 0.92), Vector2(0.14, 0.5)], BLUE)
            _poly([Vector2(0.5, 0.2), Vector2(0.8, 0.2), Vector2(0.8, 0.48), Vector2(0.5, 0.84)], BLUE.lightened(0.25))
        "leadership":
            _poly([Vector2(0.08, 0.78), Vector2(0.08, 0.3), Vector2(0.3, 0.55), Vector2(0.5, 0.18), Vector2(0.7, 0.55),
                Vector2(0.92, 0.3), Vector2(0.92, 0.78)], GOLD)
        "scouting":
            _poly([Vector2(0.04, 0.5), Vector2(0.25, 0.28), Vector2(0.5, 0.2), Vector2(0.75, 0.28), Vector2(0.96, 0.5),
                Vector2(0.75, 0.72), Vector2(0.5, 0.8), Vector2(0.25, 0.72)], Color("e8eef6"))
            _circle(Vector2(0.5, 0.5), 0.17, BLUE)
            _circle(Vector2(0.5, 0.5), 0.07, Color("0a1422"))
        "helmet":
            _poly([Vector2(0.14, 0.7), Vector2(0.14, 0.45), Vector2(0.28, 0.24), Vector2(0.5, 0.16), Vector2(0.72, 0.24),
                Vector2(0.86, 0.45), Vector2(0.86, 0.7)], STEEL)
            _poly([Vector2(0.14, 0.7), Vector2(0.86, 0.7), Vector2(0.86, 0.8), Vector2(0.14, 0.8)], STEEL.darkened(0.25))
        "armor":
            _poly([Vector2(0.3, 0.16), Vector2(0.7, 0.16), Vector2(0.92, 0.3), Vector2(0.8, 0.46), Vector2(0.74, 0.4),
                Vector2(0.74, 0.86), Vector2(0.26, 0.86), Vector2(0.26, 0.4), Vector2(0.2, 0.46), Vector2(0.08, 0.3)], STEEL)
        "ring":
            draw_arc(_p(0.5, 0.58), 0.26 * minf(size.x, size.y), 0.0, TAU, 28, GOLD * tint, 0.1 * minf(size.x, size.y), true)
            _poly([Vector2(0.5, 0.06), Vector2(0.62, 0.2), Vector2(0.5, 0.32), Vector2(0.38, 0.2)], TEAL)
        "amulet":
            _line(Vector2(0.2, 0.14), Vector2(0.5, 0.62), GOLD, 0.05)
            _line(Vector2(0.8, 0.14), Vector2(0.5, 0.62), GOLD, 0.05)
            _circle(Vector2(0.5, 0.72), 0.16, TEAL)
        "boots", "movement":
            _poly([Vector2(0.3, 0.1), Vector2(0.56, 0.1), Vector2(0.56, 0.52), Vector2(0.9, 0.7), Vector2(0.9, 0.9),
                Vector2(0.3, 0.9)], BROWN)
        _:
            _circle(Vector2(0.5, 0.5), 0.2, STEEL)
