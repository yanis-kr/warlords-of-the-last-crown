extends StyleBox

## The main menu's plates (issue #769): a notched gold frame around blue enamel or dark leather. Drawn as shapes, so
## the edges stay sharp at every size and pixel density. Also draws the gold pictograms that stand on them.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const MenuPlate = preload("res://scripts/ui/menu_plate.gd")

const BLUE := Color("1c3a86")
const LEATHER := Color("3b2a20")
const OUTLINE := Color("150d07")

static var _faces: Dictionary = {}

var state := "normal"  # normal | hover | pressed | disabled | focus
var blue := false
var unit := 1.0  # canvas units per CSS pixel
var inset := 0.0  # the plate is narrower than the area that can be touched

static func create(is_blue: bool, for_state: String, css_unit: float) -> StyleBox:
    var plate := MenuPlate.new()
    plate.blue = is_blue
    plate.state = for_state
    plate.unit = css_unit
    plate.inset = 0.0 if is_blue else 8.0
    return plate

func _draw(item: RID, rect: Rect2) -> void:
    var area := rect.grow_individual(-inset * unit, 0.0, -inset * unit, 0.0)
    if state == "focus":
        _line(item, area.grow(-1.0 * unit), Color.WHITE, Color.WHITE, 2.5)
        return
    var tone := 1.0
    match state:
        "hover": tone = 1.22
        "pressed": tone = 0.72
        "disabled": tone = 0.55
    _fill(item, area, OUTLINE)
    _fill(item, area.grow(-1.2 * unit), _toned(RavenTheme.BRASS, tone))
    _line(item, area.grow(-1.7 * unit), _toned(RavenTheme.BRASS_LIGHT, tone), _toned(RavenTheme.BRASS_DARK, tone), 1.1)
    _fill(item, area.grow(-4.4 * unit), OUTLINE)
    _fill(item, area.grow(-5.4 * unit), _toned(BLUE if blue else LEATHER, tone), _face())
    _line(item, area.grow(-7.4 * unit), _toned(RavenTheme.BRASS, tone), _toned(RavenTheme.BRASS_DARK, tone), 0.9)

static func _toned(color: Color, tone: float) -> Color:
    return Color(minf(color.r * tone, 1.0), minf(color.g * tone, 1.0), minf(color.b * tone, 1.0), color.a)

## Clockwise from the left end of the top edge; every corner is cut off between two small steps.
func _shape(area: Rect2) -> PackedVector2Array:
    var cut := minf(11.0 * unit, area.size.y * 0.3)
    var step := cut * 0.3
    var a := area.position
    var b := area.end
    return PackedVector2Array([
        Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x - cut, a.y + step), Vector2(b.x - step, a.y + cut),
        Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut), Vector2(b.x - step, b.y - cut), Vector2(b.x - cut, b.y - step),
        Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x + cut, b.y - step), Vector2(a.x + step, b.y - cut),
        Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut), Vector2(a.x + step, a.y + cut), Vector2(a.x + cut, a.y + step)])

func _fill(item: RID, area: Rect2, color: Color, face: Texture2D = null) -> void:
    if area.size.x <= 0.0 or area.size.y <= 0.0:
        return
    var shape := _shape(area)
    var places := PackedVector2Array()
    if face != null:
        for point in shape:
            places.append((point - area.position) / area.size)
    RenderingServer.canvas_item_add_polygon(item, shape, PackedColorArray([color]), places,
        face.get_rid() if face != null else RID())

## A line along the frame, lit from above: the upper and the lower half have their own color.
func _line(item: RID, area: Rect2, upper: Color, lower: Color, css_width: float) -> void:
    if area.size.x <= 0.0 or area.size.y <= 0.0:
        return
    var shape := _shape(area)
    shape.append(shape[0])
    var colors := PackedColorArray()
    for point in shape:
        colors.append(upper if point.y < area.get_center().y else lower)
    RenderingServer.canvas_item_add_polyline(item, shape, colors, css_width * unit, true)

## Mottled and darker toward the edges, in gray: the plate's color tints it.
static func _face() -> Texture2D:
    if not _faces.has("face"):
        var noise := FastNoiseLite.new()
        noise.seed = 769
        noise.frequency = 0.05
        noise.fractal_octaves = 4
        var image := Image.create(192, 40, false, Image.FORMAT_RGB8)
        for y in 40:
            for x in 192:
                var edge := minf(minf(x, 191 - x) / 26.0, minf(y, 39 - y) / 12.0)
                var shade := (0.80 + noise.get_noise_2d(x, y) * 0.42) * lerpf(0.62, 1.0, clampf(edge, 0.0, 1.0))
                image.set_pixel(x, y, Color(shade, shade, shade))
        _faces["face"] = ImageTexture.create_from_image(image)
    return _faces["face"]

# ---- pictograms ------------------------------------------------------------------------------------------------

## Draws "castle", "swords", "book" or "gear" about 34 CSS pixels wide around `center`.
static func draw_icon(canvas: CanvasItem, icon: String, center: Vector2, css_unit: float) -> void:
    canvas.draw_set_transform(center, 0.0, Vector2.ONE * css_unit)
    match icon:
        "castle": _castle(canvas)
        "swords":
            for side: float in [1.0, -1.0]:
                canvas.draw_set_transform(center, 0.0, Vector2(side, 1.0) * css_unit)
                _sword(canvas)
        "book": _book(canvas)
        "gear": _gear(canvas)
    canvas.draw_set_transform(Vector2.ZERO)

static func _piece(canvas: CanvasItem, points: Array[Vector2], color := RavenTheme.BRASS_LIGHT) -> void:
    var shape := PackedVector2Array(points)
    canvas.draw_colored_polygon(shape, color)
    shape.append(shape[0])
    canvas.draw_polyline(shape, OUTLINE, 1.2, true)

static func _box(canvas: CanvasItem, x: float, y: float, w: float, h: float, color := RavenTheme.BRASS_LIGHT) -> void:
    _piece(canvas, [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], color)

static func _castle(canvas: CanvasItem) -> void:
    var shaded := RavenTheme.BRASS_LIGHT.lerp(RavenTheme.BRASS, 0.55)
    _box(canvas, -5, -8, 10, 22, shaded)  # the keep behind the wall
    _piece(canvas, [Vector2(-7, -8), Vector2(0, -19), Vector2(7, -8)], RavenTheme.BRASS)
    _piece(canvas, [Vector2(-12, 14), Vector2(-12, 0), Vector2(-8, 0), Vector2(-8, 3), Vector2(-4, 3), Vector2(-4, 0),
        Vector2(4, 0), Vector2(4, 3), Vector2(8, 3), Vector2(8, 0), Vector2(12, 0), Vector2(12, 14)])
    for side: float in [-1.0, 1.0]:
        var x := side * 13.0
        _box(canvas, x - 4, -4, 8, 18)
        _piece(canvas, [Vector2(x - 5.5, -4), Vector2(x, -13), Vector2(x + 5.5, -4)], RavenTheme.BRASS)
        canvas.draw_rect(Rect2(x - 1, 1, 2, 5), OUTLINE)
    canvas.draw_rect(Rect2(-1, -5, 2, 4), OUTLINE)
    canvas.draw_circle(Vector2(0, 8.5), 3.0, OUTLINE, true, -1.0, true)
    canvas.draw_rect(Rect2(-3, 8.5, 6, 5.5), OUTLINE)

## From the grip at the lower left to the point at the upper right.
static func _sword(canvas: CanvasItem) -> void:
    var along := Vector2(1, -1).normalized()
    var across := Vector2(1, 1).normalized()
    var at := func(forward: float, side: float) -> Vector2: return along * forward + across * side
    _piece(canvas, [at.call(-9, -2.3), at.call(15, -2.3), at.call(20.5, 0), at.call(15, 2.3), at.call(-9, 2.3)])
    canvas.draw_line(at.call(-8, 0), at.call(15, 0), RavenTheme.BRASS_DARK, 0.9, true)
    _piece(canvas, [at.call(-17, -1.5), at.call(-9, -1.5), at.call(-9, 1.5), at.call(-17, 1.5)], RavenTheme.BRASS_DARK)
    _piece(canvas, [at.call(-11, -6.5), at.call(-8, -6.5), at.call(-8, 6.5), at.call(-11, 6.5)], RavenTheme.BRASS)
    canvas.draw_circle(at.call(-18, 0), 3.0, OUTLINE, true, -1.0, true)
    canvas.draw_circle(at.call(-18, 0), 2.2, RavenTheme.BRASS, true, -1.0, true)

static func _book(canvas: CanvasItem) -> void:
    for side: float in [-1.0, 1.0]:
        _piece(canvas, [Vector2(0, -7), Vector2(side * 18, -9), Vector2(side * 18, 12), Vector2(0, 13)], RavenTheme.BRASS)
        _piece(canvas, [Vector2(0, -8), Vector2(side * 5, -11.5), Vector2(side * 10, -12), Vector2(side * 15.5, -10.5),
            Vector2(side * 15.5, 8.5), Vector2(side * 10, 7), Vector2(side * 5, 7.5), Vector2(0, 11)])
        for row in 4:
            var y := -6.5 + row * 3.7
            canvas.draw_line(Vector2(side * 3.5, y + 0.6), Vector2(side * 12.5, y - 1.0), RavenTheme.BRASS_DARK, 1.1, true)

static func _gear(canvas: CanvasItem) -> void:
    var rim: Array[Vector2] = []
    for tooth in 8:
        for corner: Vector2 in [Vector2(-0.27, 11.0), Vector2(-0.17, 16.0), Vector2(0.17, 16.0), Vector2(0.27, 11.0)]:
            rim.append(Vector2.from_angle(TAU * tooth / 8.0 + corner.x) * corner.y)
    _piece(canvas, rim)
    canvas.draw_arc(Vector2.ZERO, 8.4, 0.0, TAU, 40, RavenTheme.BRASS, 1.6, true)
    canvas.draw_circle(Vector2.ZERO, 5.6, OUTLINE, true, -1.0, true)
