extends RefCounted

## Drawn pictures for the rows of a battle round (#650). Shapes are filled polygons and circles in a 24-unit square,
## rendered once at 3x so they stay sharp, in colors that stand out on the night-blue plates.

const SIDE := 24.0
const PIXELS := 72
const STEEL := Color("b4c2d6")
const GRIP := Color("c08a52")
const SHIELD := Color("5f92d8")
const LEAF := Color("6cc07a")
const FIRE := Color("f08a4a")
const BONE := Color("d3cbbb")

static var _cache: Dictionary = {}

static func texture(kind: String) -> Texture2D:
    if not _cache.has(kind):
        _cache[kind] = _draw(_shapes(kind))
    return _cache[kind]

## Each shape is [color, polygon] or [color, center, radius].
static func _shapes(kind: String) -> Array:
    match kind:
        "attack":
            return [[STEEL, _poly([20, 2, 22, 4, 10, 17, 7, 14])], [GRIP, _poly([4, 12, 6, 10, 14, 18, 12, 20])],
                [GRIP, _poly([7, 15, 9, 17, 4, 22, 2, 20])]]
        "defense":
            return [[RealmUi.GOLD_FILL.darkened(0.55), _poly([12, 1, 21, 4, 21, 12, 17, 19, 12, 23, 7, 19, 3, 12, 3, 4])],
                [SHIELD, _poly([12, 3.5, 19, 6, 19, 12, 15.5, 17.5, 12, 20.5, 8.5, 17.5, 5, 12, 5, 6])],
                [RealmUi.GOLD_FILL.darkened(0.15), _poly([11, 5, 13, 5, 13, 18, 11, 18])], [RealmUi.GOLD_FILL.darkened(0.15), _poly([6, 9, 18, 9, 18, 11, 6, 11])]]
        "luck":
            return [[LEAF, Vector2(8, 7), 4.4], [LEAF, Vector2(16, 7), 4.4], [LEAF, Vector2(8, 14), 4.4], [LEAF, Vector2(16, 14), 4.4],
                [LEAF, _poly([11, 11, 13, 11, 16, 23, 13.5, 23])]]
        "damage":
            return [[FIRE, _poly([12, 1, 14.5, 7.5, 21, 4, 17.5, 10.5, 23, 13, 17, 14.5, 19, 21, 13, 17, 9, 23, 8.5, 16.5, 1, 17, 6, 12, 2, 6, 9, 8])]]
        "losses":
            return [[BONE, Vector2(12, 10), 8.0], [BONE, _poly([7, 14, 17, 14, 16, 21, 8, 21])],
                [RealmUi.PLATE, Vector2(8.8, 10.5), 2.2], [RealmUi.PLATE, Vector2(15.2, 10.5), 2.2],
                [RealmUi.PLATE, _poly([12, 13, 13.2, 15.5, 10.8, 15.5])]]
        "left":
            return [[BONE, Vector2(6, 9), 2.8], [BONE, Vector2(18, 9), 2.8], [BONE, _poly([1.5, 20, 3, 13, 9, 13, 10.5, 20])],
                [BONE, _poly([13.5, 20, 15, 13, 21, 13, 22.5, 20])], [SHIELD, Vector2(12, 6), 3.4],
                [SHIELD, _poly([6.5, 22, 8, 11, 16, 11, 17.5, 22])]]
    return []

static func _poly(numbers: Array) -> PackedVector2Array:
    var points := PackedVector2Array()
    for index in range(0, numbers.size(), 2):
        points.append(Vector2(numbers[index], numbers[index + 1]))
    return points

static func _draw(shapes: Array) -> Texture2D:
    var image := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
    var step := SIDE / PIXELS
    for y in PIXELS:
        for x in PIXELS:
            var pixel := Color(0, 0, 0, 0)
            var point := Vector2(x + 0.5, y + 0.5) * step
            for shape: Array in shapes:
                var cover := _cover(shape, point, step)
                if cover > 0.0:
                    pixel = Color(shape[0], cover) if pixel.a == 0.0 else Color(pixel.lerp(shape[0], cover), maxf(pixel.a, cover))
            image.set_pixel(x, y, pixel)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

static func _cover(shape: Array, point: Vector2, step: float) -> float:
    if shape.size() == 3:
        return clampf((shape[2] - point.distance_to(shape[1])) / step + 0.5, 0.0, 1.0)
    var hits := 0
    for offset: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
        if Geometry2D.is_point_in_polygon(point + offset * step, shape[1]):
            hits += 1
    return hits / 4.0
