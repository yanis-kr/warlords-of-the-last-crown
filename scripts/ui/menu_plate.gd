extends StyleBox

## The main menu's painted plates (issue #782): the project's gold frame around blue enamel or dark oak. The corners keep
## their shape at every size. Also draws the painted pictograms that stand on them. Art: tools/raven_crown/build_menu_art.py.

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const MenuPlate = preload("res://scripts/ui/menu_plate.gd")

const DETAIL := 3.0  # pixels of the painting per CSS pixel
const CORNER := 16.0  # CSS pixels
const ICONS: Array[String] = ["crown", "swords", "book", "gear"]  # their order in the picture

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
    if state == "focus":
        var cut := 9.0 * unit
        var a := rect.position + Vector2.ONE * unit
        var b := rect.end - Vector2.ONE * unit
        RenderingServer.canvas_item_add_polyline(item, PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y),
            Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
            Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut), Vector2(a.x + cut, a.y)]), PackedColorArray([Color.WHITE]), 2.5 * unit, true)
        return
    var art := ArtAssets.texture("ui_menu_plate_blue" if blue else "ui_menu_plate_dark")
    if art == null:
        return
    var tone := Color.WHITE
    match state:
        "hover": tone = Color(1.22, 1.22, 1.22)
        "pressed": tone = Color(0.72, 0.72, 0.72)
        "disabled": tone = Color(0.55, 0.55, 0.55)
    var corner := minf(CORNER * unit, minf(rect.size.x, rect.size.y) * 0.5)
    var cut := Vector2.ONE * CORNER * DETAIL
    var from := [Vector2.ZERO, cut, art.get_size() - cut, art.get_size()]
    var to := [rect.position, rect.position + Vector2.ONE * corner, rect.end - Vector2.ONE * corner, rect.end]
    for column in 3:
        for row in 3:
            var place := Rect2(Vector2(to[column].x, to[row].y), Vector2(to[column + 1].x - to[column].x, to[row + 1].y - to[row].y))
            var part := Rect2(Vector2(from[column].x, from[row].y), Vector2(from[column + 1].x - from[column].x, from[row + 1].y - from[row].y))
            RenderingServer.canvas_item_add_texture_rect_region(item, place, art.get_rid(), part, tone, false, false)

## Draws one of ICONS about `css_width` CSS pixels wide around `center`.
static func draw_icon(canvas: CanvasItem, icon: String, center: Vector2, css_unit: float, css_width := 42.0) -> void:
    var art := ArtAssets.texture("ui_menu_icons")
    if art == null:
        return
    var side := art.get_height()
    var size := Vector2.ONE * css_width * css_unit
    canvas.draw_texture_rect_region(art, Rect2(center - size * 0.5, size), Rect2(ICONS.find(icon) * side, 0, side, side))
