extends StyleBox

## The main menu's calm buttons (issue #787): the main one is blue with a gold edge, the others are dark glass with a thin
## line, so the landscape shows through. Also draws the one-color icons on them. Everything is drawn; there are no pictures.

const MenuPlate = preload("res://scripts/ui/menu_plate.gd")
const CUT := 7.0  # CSS pixels taken off each corner
const GOLD := Color("e8c26a")
const ICONS: Array[String] = ["crown", "swords", "book", "gear"]

var state := "normal"  # normal | hover | pressed | disabled | focus
var blue := false
var unit := 1.0  # canvas units per CSS pixel

static func create(is_blue: bool, for_state: String, css_unit: float) -> StyleBox:
    var plate := MenuPlate.new()
    plate.blue = is_blue
    plate.state = for_state
    plate.unit = css_unit
    return plate

func _draw(item: RID, rect: Rect2) -> void:
    var edge := _outline(rect.grow(-unit))
    if state == "focus":
        _line(item, edge, Color.WHITE, 2.5)
        return
    var upper := Color(0.13, 0.24, 0.50, 0.96) if blue else Color(0.05, 0.07, 0.12, 0.66)
    var lower := Color(0.06, 0.12, 0.29, 0.96) if blue else Color(0.03, 0.04, 0.08, 0.76)
    match state:
        "hover":
            upper = upper.lightened(0.12)
            lower = lower.lightened(0.12)
        "pressed":
            upper = lower.darkened(0.25)
            lower = upper
    var colors := PackedColorArray()
    for point: Vector2 in edge:
        colors.append(upper.lerp(lower, clampf((point.y - rect.position.y) / maxf(rect.size.y, 1.0), 0.0, 1.0)))
    RenderingServer.canvas_item_add_polygon(item, edge, colors)
    var strength := 1.0 if blue else 0.5
    _line(item, edge, Color(GOLD, strength * (0.5 if state == "disabled" else 1.0)), 1.6 if blue else 1.0)

func _line(item: RID, edge: PackedVector2Array, color: Color, css_width: float) -> void:
    var closed := edge.duplicate()
    closed.append(edge[0])
    RenderingServer.canvas_item_add_polyline(item, closed, PackedColorArray([color]), css_width * unit, true)

func _outline(rect: Rect2) -> PackedVector2Array:
    var cut := minf(CUT * unit, minf(rect.size.x, rect.size.y) * 0.5)
    var a := rect.position
    var b := rect.end
    return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
        Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])

## Draws one of ICONS about `css_width` CSS pixels wide around `center`, on a grid of 24 by 24.
static func draw_icon(canvas: CanvasItem, icon: String, center: Vector2, css_unit: float, css_width := 26.0, color := GOLD) -> void:
    var u := css_width * css_unit / 24.0
    var line := func(points: Array, width := 1.7) -> void:
        var path := PackedVector2Array()
        for point: Vector2 in points:
            path.append(center + (point - Vector2(12, 12)) * u)
        canvas.draw_polyline(path, color, width * u, true)
    var dot := func(at: Vector2, radius: float) -> void:
        canvas.draw_circle(center + (at - Vector2(12, 12)) * u, radius * u, color, true, -1.0, true)
    match icon:
        "crown":
            line.call([Vector2(4.6, 17), Vector2(2.6, 7.6), Vector2(7.6, 11.6), Vector2(12, 5), Vector2(16.4, 11.6), Vector2(21.4, 7.6), Vector2(19.4, 17), Vector2(4.6, 17), Vector2(4.2, 15.2)])
            line.call([Vector2(5.2, 20), Vector2(18.8, 20)])
            for at: Vector2 in [Vector2(2.6, 6.6), Vector2(12, 3.8), Vector2(21.4, 6.6)]:
                dot.call(at, 1.5)
        "cup":
            line.call([Vector2(6.6, 3.6), Vector2(17.4, 3.6), Vector2(16.4, 11), Vector2(12, 14.4), Vector2(7.6, 11), Vector2(6.6, 3.6)])
            for side: float in [1.0, -1.0]:
                line.call([Vector2(12 + side * 5.2, 5.4), Vector2(12 + side * 9, 5.4), Vector2(12 + side * 8.2, 9.4), Vector2(12 + side * 4.6, 10.8)])
            line.call([Vector2(12, 14.4), Vector2(12, 18.6)])
            line.call([Vector2(7.4, 20), Vector2(16.6, 20)], 2.4)
        "swords":
            for side: float in [1.0, -1.0]:
                var x := func(value: float) -> float: return 12.0 + side * (value - 12.0)
                line.call([Vector2(x.call(3.2), 3.2), Vector2(x.call(17.2), 17.2)], 2.0)
                line.call([Vector2(x.call(13.6), 18.6), Vector2(x.call(18.6), 13.6)])
                line.call([Vector2(x.call(17.2), 17.2), Vector2(x.call(20.4), 20.4)], 2.4)
        "book":
            line.call([Vector2(12, 6.4), Vector2(9, 4.8), Vector2(2.8, 4.8), Vector2(2.8, 18), Vector2(9, 18), Vector2(12, 19.6), Vector2(15, 18), Vector2(21.2, 18), Vector2(21.2, 4.8), Vector2(15, 4.8), Vector2(12, 6.4), Vector2(12, 19.6)])
        "gear":
            var teeth := []
            for step in 33:
                var angle := TAU * (step - 0.5) / 32.0
                teeth.append(Vector2(12, 12) + Vector2.from_angle(angle) * (9.6 if step % 4 in [0, 1] else 7.2))
            line.call(teeth)
            var ring := []
            for step in 25:
                ring.append(Vector2(12, 12) + Vector2.from_angle(TAU * step / 24.0) * 3.2)
            line.call(ring)
