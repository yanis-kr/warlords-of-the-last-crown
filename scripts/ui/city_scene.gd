extends Control

## HoMM-style city view: a painted skyline with one tappable plot per building.
## Built buildings are drawn in colour, unbuilt ones as dim foundations with their cost.
signal building_selected(building: String)

const Construction = preload("res://scripts/core/construction.gd")
const BuildingIllustration = preload("res://scripts/ui/building_illustration.gd")
const LAYOUT := [
    ["City Walls", 0, 0], ["Town Hall", 1, 0], ["Aerie", 2, 0], ["Siege Workshop", 3, 0],
    ["Barracks", 0, 1], ["Archery Range", 1, 1], ["Stables", 2, 1], ["Tavern", 3, 1],
    ["Market", 0, 2], ["City Hall", 1, 2],
]
const COLUMNS := 4
const ROWS := 3

var city: Dictionary = {}
var plots: Dictionary = {}
var art: Dictionary = {}
var selected := ""

func _ready() -> void:
    custom_minimum_size = Vector2(0, 232)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

func _layout() -> void:
    var cell := Vector2(size.x / COLUMNS, (size.y - 8.0) / ROWS)
    for entry: Array in LAYOUT:
        var rect := Rect2(Vector2(entry[1] * cell.x, entry[2] * cell.y + 4.0), cell)
        plots[entry[0]] = rect
        var illustration: Control = art[entry[0]]
        var side := minf(cell.x, cell.y - 16.0)
        illustration.size = Vector2(side, side)
        illustration.position = rect.position + Vector2((cell.x - side) * 0.5, 0.0)
        var status := status_of(entry[0])
        illustration.modulate = Color.WHITE if status == "built" else Color(1, 1, 1, 0.9 if status == "building" else 0.32 if status == "locked" else 0.55)

func _draw() -> void:
    var orc: bool = city.get("civilization", "Human") == "Orc"
    draw_rect(Rect2(Vector2.ZERO, size), Color("3a2a22") if orc else Color("1f3b52"))
    draw_rect(Rect2(0, size.y * 0.55, size.x, size.y * 0.45), Color("2c2a22") if orc else Color("23402f"))
    for row in range(ROWS):
        var y: float = 4.0 + (row + 1) * (size.y - 8.0) / ROWS - 14.0
        draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.35), 2.0)
    var font := get_theme_default_font()
    for entry: Array in LAYOUT:
        var rect: Rect2 = plots.get(entry[0], Rect2())
        var status := status_of(entry[0])
        var label_color: Color = {"built": Color("f3e3a8"), "building": Color("ffd166"),
            "available": Color("d8d8d8"), "locked": Color("8a8a8a")}[status]
        var caption: String = entry[0]
        if status == "available":
            caption += "  %dg" % Construction.BUILDINGS[entry[0]].cost
        elif status == "building":
            caption += "  Day %d" % city.pending_construction.completes_day
        elif status == "locked":
            pass
        draw_string(font, rect.position + Vector2(2, rect.size.y - 3), caption, HORIZONTAL_ALIGNMENT_CENTER,
            rect.size.x - 4, 12, label_color)
        if entry[0] == selected:
            draw_rect(rect.grow(-2), Color("ffd166"), false, 2.0)
        _draw_badge(Vector2(rect.end.x - 16.0, rect.position.y + 14.0), status)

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
