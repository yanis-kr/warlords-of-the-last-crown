extends Control

## HoMM-style city view: a painted skyline with one tappable plot per building.
## Built buildings are drawn in colour, unbuilt ones as dim foundations with their cost.
signal building_selected(building: String)

const Construction = preload("res://scripts/core/construction.gd")
const BuildingIllustration = preload("res://scripts/ui/building_illustration.gd")
## Building plots around the castle, as cell centres in a 350 x 332 design space (#472): two either side of the
## castle, a row of four beneath it and two more centred below that.
const DESIGN := Vector2(350, 290)
const CELL := Vector2(82, 66)
const LAYOUT := [
    ["City Walls", 44, 36], ["Barracks", 44, 108], ["Town Hall", 306, 36], ["Archery Range", 306, 108],
    ["Stables", 44, 188], ["Tavern", 131, 188], ["Aerie", 219, 188], ["Siege Workshop", 306, 188],
    ["Market", 131, 258], ["City Hall", 219, 258],
]
const CASTLE = preload("res://assets/map-markers/castle-3x3-south.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const CASTLE_SIDE := 150.0

var city: Dictionary = {}
var plots: Dictionary = {}
var art: Dictionary = {}
var selected := ""

func _ready() -> void:
    custom_minimum_size = Vector2(0, 220)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    for entry: Array in LAYOUT:
        var illustration := BuildingIllustration.new()
        illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(illustration)
        art[entry[0]] = illustration
    resized.connect(_layout)

func show_city(site: Dictionary) -> void:
    city = site
    for building: String in art:
        art[building].show_building(building, site.get("civilization", "Human"))
    _layout()
    queue_redraw()

func status_of(building: String) -> String:
    if city.is_empty():
        return "locked"
    if Construction._has_building(city.get("buildings", []), building):
        return "built"
    if city.get("pending_construction", {}).get("building", "") == building:
        return "building"
    for requirement: String in Construction.BUILDINGS[building].requires:
        if not Construction._has_building(city.get("buildings", []), requirement):
            return "locked"
    return "available"

## Uniform scale for art and plots; the plots spread over whatever height the screen leaves (#472).
func _scale() -> float:
    return minf(maxf(size.x, 1.0) / DESIGN.x, maxf(size.y, 1.0) / DESIGN.y)

func _spread() -> Vector2:
    return Vector2(maxf(size.x, 1.0) / DESIGN.x, maxf(size.y, 1.0) / DESIGN.y)

func _layout() -> void:
    var unit := _scale()
    var spread := _spread()
    for entry: Array in LAYOUT:
        var rect := Rect2(Vector2(entry[1], entry[2]) * spread - CELL * unit * 0.5, CELL * unit)
        plots[entry[0]] = rect
        var illustration: Control = art[entry[0]]
        var side := 46.0 * unit
        illustration.size = Vector2(side, side)
        illustration.position = rect.position + Vector2((rect.size.x - side) * 0.5, 2.0 * unit)
        var status := status_of(entry[0])
        illustration.visible = false  # plots draw the mockup's simple glyphs; the illustration nodes remain for the construction panel

func _draw() -> void:
    var orc: bool = city.get("civilization", "Human") == "Orc"
    var unit := _scale()
    var horizon := size.y * 0.47
    var plate := ArtAssets.plate("city_orc" if orc else "city_human")
    if plate != null:
        # Raven Crown city illustration (A1, PR #583) across the top, painted meadow in shade below, and the live
        # building hotspots on top of both.
        var ground := ArtAssets.texture("meadow_ground_1")
        var tile_side := 96.0 * unit
        var y := 0.0
        while ground != null and y < size.y:
            var x := 0.0
            while x < size.x:
                draw_texture_rect(ground, Rect2(x, y, tile_side, tile_side), false, Color(0.62, 0.66, 0.55))
                x += tile_side
            y += tile_side
        var plate_height := minf(size.x * plate.get_height() / float(plate.get_width()), size.y)
        draw_texture_rect(plate, Rect2(0.0, 0.0, size.x, plate_height), false)
        for band in 6:
            draw_rect(Rect2(0.0, plate_height + band * 4.0 * unit, size.x, 4.0 * unit), Color(0.05, 0.07, 0.03, 0.30 - band * 0.05))
    else:
        draw_rect(Rect2(0, 0, size.x, horizon), Color("5a3b30") if orc else Color("7fb2d8"))
        draw_rect(Rect2(0, horizon * 0.6, size.x, horizon * 0.4), Color("8a5a44") if orc else Color("a8cfe6"))
        draw_rect(Rect2(0, horizon, size.x, size.y - horizon), Color("4a4028") if orc else Color("4c7a36"))
        draw_circle(Vector2(size.x * 0.5, horizon + 30.0 * unit), 170.0 * unit, Color(0, 0, 0, 0.12))
        var side := CASTLE_SIDE * unit
        draw_texture_rect(CASTLE, Rect2(Vector2((size.x - side) * 0.5, 4.0 * _spread().y), Vector2(side, side)), false)
    var font := get_theme_default_font()
    for entry: Array in LAYOUT:
        var rect: Rect2 = plots.get(entry[0], Rect2())
        var status := status_of(entry[0])
        var frame := Rect2(rect.position + Vector2((rect.size.x - 46.0 * unit) * 0.5, 2.0 * unit), Vector2(46.0, 46.0) * unit).grow(2.0)
        var border: Color = {"built": Color("8aa3c4"), "building": Color("ffd166"), "available": Color("e9c46a"),
            "locked": Color("4a4f57")}[status]
        var box := StyleBoxFlat.new()
        box.bg_color = {"built": Color("2b4a73"), "building": Color("6b5320"), "available": Color("5e4a1f"), "locked": Color("2c2f34")}[status]
        box.border_color = border
        box.set_border_width_all(3 if entry[0] == selected else 2)
        box.set_corner_radius_all(10)
        if entry[0] == selected:
            box.border_color = Color("ffd166")
            box.shadow_color = Color(1.0, 0.82, 0.4, 0.5)
            box.shadow_size = 6
        draw_style_box(box, frame)
        var ink: Color = {"built": Color("f3e3a8"), "building": Color("ffd166"), "available": Color("f0c75e"),
            "locked": Color("8a9099")}[status]
        _draw_glyph(entry[0], frame.get_center(), frame.size.x / 50.0, ink)
        var label_color: Color = {"built": Color("f3e3a8"), "building": Color("ffd166"),
            "available": Color("f4f4f4"), "locked": Color("c9d0d8")}[status]
        var caption: String = entry[0]
        if status == "available":
            caption += " %dg" % Construction.BUILDINGS[entry[0]].cost
        elif status == "building":
            caption += " Day %d" % city.pending_construction.completes_day
        var shadow := Vector2(1, 1)
        var origin := rect.position + Vector2(0, rect.size.y - 3)
        draw_string(font, origin + shadow, caption, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, Color(0, 0, 0, 0.8))
        draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, label_color)
        _draw_badge(Vector2(frame.end.x - 9.0, frame.position.y + 9.0), status)

## Simple vector glyph per building, as in the approved City Details mockup (#472). c is the tile centre, k the scale.
func _draw_glyph(building: String, c: Vector2, k: float, ink: Color) -> void:
    var w := 2.4 * k
    match building:
        "City Walls":
            draw_rect(Rect2(c + Vector2(-13, -2) * k, Vector2(26, 13) * k), ink)
            for x: float in [-13.0, -5.0, 3.0]:
                draw_rect(Rect2(c + Vector2(x, -9) * k, Vector2(5, 7) * k), ink)
        "Barracks":
            draw_line(c + Vector2(-8, 13) * k, c + Vector2(-8, -12) * k, ink, w)
            draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -12) * k, c + Vector2(12, -6) * k, c + Vector2(-8, 0) * k]), Color("d9534f"))
        "Town Hall":
            draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -2) * k, c + Vector2(0, -13) * k, c + Vector2(14, -2) * k]), ink)
            draw_rect(Rect2(c + Vector2(-11, -2) * k, Vector2(22, 14) * k), ink)
            draw_rect(Rect2(c + Vector2(-3, 3) * k, Vector2(6, 9) * k), Color(0, 0, 0, 0.45))
        "Archery Range":
            for radius: float in [13.0, 8.0, 3.0]:
                draw_arc(c, radius * k, 0.0, TAU, 24, ink, w)
        "Stables":
            draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 13) * k, c + Vector2(-6, -2) * k, c + Vector2(-2, -12) * k,
                c + Vector2(4, -13) * k, c + Vector2(12, -2) * k, c + Vector2(5, 0) * k, c + Vector2(4, 13) * k]), ink)
        "Tavern":
            draw_rect(Rect2(c + Vector2(-9, -8) * k, Vector2(16, 20) * k), ink)
            draw_arc(c + Vector2(8, 2) * k, 6.0 * k, -PI / 2.0, PI / 2.0, 12, ink, w)
        "Aerie":
            draw_arc(c + Vector2(-7, 2) * k, 9.0 * k, PI * 1.05, PI * 1.9, 12, ink, w)
            draw_arc(c + Vector2(7, 2) * k, 9.0 * k, PI * 1.1, PI * 1.95, 12, ink, w)
            draw_circle(c + Vector2(0, 0) * k, 3.0 * k, ink)
        "Siege Workshop":
            draw_line(c + Vector2(-11, 11) * k, c + Vector2(7, -7) * k, ink, w * 1.4)
            draw_rect(Rect2(c + Vector2(2, -13) * k, Vector2(12, 8) * k), ink)
        "Market":
            draw_circle(c, 12.0 * k, ink)
            draw_line(c + Vector2(-5, -3) * k, c + Vector2(5, -3) * k, Color(0, 0, 0, 0.55), w)
            draw_line(c + Vector2(-5, 3) * k, c + Vector2(5, 3) * k, Color(0, 0, 0, 0.55), w)
            draw_line(c + Vector2(0, -7) * k, c + Vector2(0, 7) * k, Color(0, 0, 0, 0.55), w)
        "City Hall":
            draw_colored_polygon(PackedVector2Array([c + Vector2(-14, -4) * k, c + Vector2(0, -14) * k, c + Vector2(14, -4) * k]), ink)
            for x: float in [-10.0, -3.0, 4.0]:
                draw_rect(Rect2(c + Vector2(x, -2) * k, Vector2(6, 13) * k), ink)

## Status badge in a plot corner: built tick, building hourglass, available plus, locked padlock (#472).
func _draw_badge(center: Vector2, status: String) -> void:
    var fill: Color = {"built": Color("2f8f4e"), "building": Color("c8941e"),
        "available": Color("3a6ea5"), "locked": Color("4a4f57")}[status]
    draw_circle(center, 11.0, Color(0, 0, 0, 0.55))
    draw_circle(center, 9.5, fill)
    draw_arc(center, 9.5, 0.0, TAU, 20, Color("e9dca8"), 1.5, true)
    var ink := Color("fff6d6")
    match status:
        "built":
            draw_polyline(PackedVector2Array([center + Vector2(-4, 0), center + Vector2(-1, 3.5), center + Vector2(4.5, -3.5)]), ink, 2.2, true)
        "building":
            draw_polyline(PackedVector2Array([center + Vector2(-3.5, -4.5), center + Vector2(3.5, -4.5), center + Vector2(-3.5, 4.5), center + Vector2(3.5, 4.5), center + Vector2(-3.5, -4.5)]), ink, 1.8, true)
        "available":
            draw_line(center + Vector2(-4.5, 0), center + Vector2(4.5, 0), ink, 2.2, true)
            draw_line(center + Vector2(0, -4.5), center + Vector2(0, 4.5), ink, 2.2, true)
        "locked":
            draw_rect(Rect2(center + Vector2(-4, -0.5), Vector2(8, 6)), ink)
            draw_arc(center + Vector2(0, -1.0), 3.0, PI, TAU, 8, ink, 1.8, true)

func _gui_input(event: InputEvent) -> void:
    var pressed := false
    var at := Vector2.ZERO
    if event is InputEventScreenTouch and event.pressed:
        pressed = true
        at = event.position
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        pressed = true
        at = event.position
    if not pressed:
        return
    for building: String in plots:
        if plots[building].has_point(at):
            selected = building
            queue_redraw()
            building_selected.emit(building)
            accept_event()
            return
