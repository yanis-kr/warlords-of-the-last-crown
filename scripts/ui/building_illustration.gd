extends Control

# Original project illustrations drawn in Godot. No third-party art is used.
const PLANS := {
    "Barracks": {"wings": [[-19, 18, 17], [0, 25, 25], [19, 18, 17]], "detail": "banner"},
    "Archery Range": {"wings": [[-14, 25, 19]], "detail": "target"},
    "Stables": {"wings": [[0, 48, 19]], "detail": "doors"},
    "Aerie": {"wings": [[0, 25, 37]], "detail": "perch"},
    "Siege Workshop": {"wings": [[0, 42, 27]], "detail": "wheel"},
    "Tavern": {"wings": [[-10, 34, 29], [17, 19, 16]], "detail": "sign"},
    "Market": {"wings": [], "detail": "stalls"},
    "Town Hall": {"wings": [[-15, 21, 21], [7, 24, 34]], "detail": "banner"},
    "City Hall": {"wings": [[-20, 19, 28], [0, 24, 43], [20, 19, 28]], "detail": "banner"},
    "City Walls": {"wings": [[0, 48, 15], [-21, 13, 30], [21, 13, 30]], "detail": "battlements"},
}

const HUMAN := {"wall": Color("c8c1a9"), "shade": Color("8b8778"), "roof": Color("467b91"),
    "accent": Color("e5bd72"), "dark": Color("23363e")}
const ORC := {"wall": Color("9b7259"), "shade": Color("654739"), "roof": Color("a9583f"),
    "accent": Color("edab75"), "dark": Color("3c2927")}
const GROUND := 22.0

var building := ""
var civilization := ""

func show_building(building_name: String, original_civilization: String) -> void:
    building = building_name
    civilization = original_civilization
    queue_redraw()

func _draw() -> void:
    if not PLANS.has(building):
        return
    var orc := civilization == "Orc"
    var palette := ORC if orc else HUMAN
    var scale_factor := minf(size.x, size.y) / 80.0
    draw_set_transform(size * 0.5, 0.0, Vector2.ONE * scale_factor)
    draw_rect(Rect2(-39, -37, 78, 74), Color("202b38"))
    draw_line(Vector2(-32, GROUND), Vector2(32, GROUND), palette.shade, 2.0)
    var plan: Dictionary = PLANS[building]
    for wing: Array in plan.wings:
        _draw_wing(wing[0], wing[1], wing[2], palette, orc, plan.detail == "battlements")
    _draw_detail(plan.detail, palette, orc)

func _draw_wing(center: float, width: float, height: float, palette: Dictionary,
        orc: bool, battlements: bool) -> void:
    var left := center - width * 0.5
    var right := center + width * 0.5
    var top := GROUND - height
    draw_rect(Rect2(left, top, width, height), palette.wall)
    draw_rect(Rect2(right - width * 0.23, top, width * 0.23, height), palette.shade)
    if battlements:
        for tooth in range(3):
            var x := left + width * (tooth + 0.5) / 3.0
            if orc:
                _polygon([Vector2(x - 2, top), Vector2(x + 1, top - 8), Vector2(x + 2, top)], palette.roof)
            else:
                draw_rect(Rect2(x - 2, top - 4, 4, 5), palette.wall)
        return
    if orc:
        _polygon([Vector2(left - 4, top + 1), Vector2(center - 3, top - 8),
            Vector2(right - 5, top - 6), Vector2(right + 5, top + 1)], palette.roof)
        draw_line(Vector2(right - 6, top - 3), Vector2(right + 2, top - 11), palette.accent, 1.5, true)
        draw_line(Vector2(left + 2, top + 1), Vector2(left + 6, GROUND - 1), palette.dark, 2.0)
    else:
        _polygon([Vector2(left - 3, top + 1), Vector2(center, top - 10),
            Vector2(right + 3, top + 1)], palette.roof)
        draw_line(Vector2(left + 2, top + 6), Vector2(right - 2, top + 6), palette.shade, 1.0)
    draw_rect(Rect2(center - 3, GROUND - 9, 6, 9), palette.dark)

func _draw_detail(detail: String, palette: Dictionary, orc: bool) -> void:
    match detail:
        "banner":
            draw_rect(Rect2(-3, -9, 6, 10), palette.roof)
            draw_line(Vector2(0, -7), Vector2(0, -2), palette.accent, 2.0)
        "target":
            draw_line(Vector2(18, 9), Vector2(18, GROUND), palette.wall, 2.0)
            for ring: Array in [[7.0, palette.dark], [5.0, palette.accent], [2.0, palette.roof]]:
                draw_circle(Vector2(18, 9), ring[0], ring[1], true, -1, true)
        "doors":
            for x in [-14, 11]:
                draw_rect(Rect2(x - 3, GROUND - 11, 8, 11), palette.dark)
        "perch":
            draw_line(Vector2(-14, -4), Vector2(14, -4), palette.accent, 3.0)
            draw_rect(Rect2(-5, -13, 10, 8), palette.dark)
        "wheel":
            draw_circle(Vector2(20, 15), 6.0, palette.accent, false, 2.0, true)
            draw_line(Vector2(15, 15), Vector2(25, 15), palette.accent, 1.5)
            draw_line(Vector2(20, 10), Vector2(20, 20), palette.accent, 1.5)
        "sign":
            draw_line(Vector2(-25, 0), Vector2(-32, 0), palette.accent, 2.0)
            draw_rect(Rect2(-32, 1, 6, 6), palette.roof)
        "stalls":
            for x in [-16, 14]:
                draw_rect(Rect2(x - 11, 6, 22, 16), palette.wall)
                draw_rect(Rect2(x - 7, 10, 14, 6), palette.dark)
                var ridge := 5.0 if orc else 0.0
                _polygon([Vector2(x - 13, 7), Vector2(x - 8, -2), Vector2(x + 7, -2 - ridge),
                    Vector2(x + 13, 7)], palette.roof)
                draw_line(Vector2(x - 11, 7), Vector2(x + 11, 7), palette.accent, 1.5)

func _polygon(points: Array, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array(points), color)
