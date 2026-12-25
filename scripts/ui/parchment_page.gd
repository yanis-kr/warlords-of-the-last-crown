extends StyleBox

## The painted parchment sheet (#719). Its four corner ornaments keep their shape on a sheet of any size: a sheet too low
## or too narrow for them gets smaller ones. A StyleBoxTexture can only cut them off or stretch them there.

const PICTURE := preload("res://assets/raven_crown/interface/parchment.png")
const CORNER := 54.0  # the ornament, in pixels of the picture
const SHARE := 0.3  # the most of the sheet's shorter side that one ornament takes

static func corner_of(sheet: Vector2) -> float:
    return minf(CORNER, minf(sheet.x, sheet.y) * SHARE)

## The sheet as a grid of 4x4 points: the ornaments in the corners, plain border and paper between them.
static func grid(area: Rect2, corner: float) -> PackedVector2Array:
    var points := PackedVector2Array()
    for y: float in [area.position.y, area.position.y + corner, area.end.y - corner, area.end.y]:
        for x: float in [area.position.x, area.position.x + corner, area.end.x - corner, area.end.x]:
            points.append(Vector2(x, y))
    return points

func _draw(item: RID, rect: Rect2) -> void:
    if not rect.has_area():
        return
    var triangles := PackedInt32Array()
    for row in 3:
        for column in 3:
            var at := row * 4 + column
            triangles.append_array([at, at + 1, at + 5, at, at + 5, at + 4])
    RenderingServer.canvas_item_add_triangle_array(item, triangles, grid(rect, corner_of(rect.size)), PackedColorArray([Color.WHITE]),
        _places(PICTURE.get_size()), PackedInt32Array(), PackedFloat32Array(), PICTURE.get_rid())

## The same grid in the picture, as fractions of its size.
static func _places(picture: Vector2) -> PackedVector2Array:
    var places := grid(Rect2(Vector2.ZERO, picture), CORNER)
    for index in places.size():
        places[index] /= picture
    return places
