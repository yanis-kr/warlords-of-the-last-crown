class_name TerrainDecals
extends RefCounted

## Small painted details for open ground (TAD v0.13 A4): grass tufts, meadow flowers and stones. The sprites are
## drawn once from code into a 4x2 atlas of 32 px cells (soft anti-aliased brush strokes, no shipped bitmaps) and
## scattered by a hash of the tile coordinate, so the same tile always looks the same on every device and every
## day. Presentation only: nothing here reads or changes game state.

const CELL := 32
const COLUMNS := 4
const KINDS := 8
const TUFT_A := 0
const TUFT_B := 1
const FLOWER_YELLOW := 2
const FLOWER_PURPLE := 3
const FLOWER_WHITE := 4
const FLOWER_BLUE := 5
const STONES := 6
const ROCK := 7

static var _atlas: ImageTexture

static func atlas() -> ImageTexture:
    if _atlas == null:
        _atlas = ImageTexture.create_from_image(_paint())
    return _atlas

static func region(kind: int) -> Rect2:
    return Rect2(Vector2(kind % COLUMNS, kind / COLUMNS) * CELL, Vector2(CELL, CELL))

## Deterministic 0..1 values for a tile; `salt` separates independent choices.
static func hash01(tile: Vector2i, salt: int) -> float:
    var h := (tile.x * 73856093) ^ (tile.y * 19349663) ^ (salt * 83492791)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return float(h & 0xffff) / 65535.0

## Up to three decals for a tile: [{kind, offset (0..1 within the tile), scale}]. Roughly 55% of grass tiles are bare.
static func scatter(tile: Vector2i) -> Array[Dictionary]:
    var placed: Array[Dictionary] = []
    var roll := hash01(tile, 1)
    if roll < 0.40:
        return placed
    var count := 1 if roll < 0.75 else (2 if roll < 0.93 else 3)
    for index in count:
        var pick := hash01(tile, 10 + index)
        var kind := TUFT_A
        if pick < 0.30:
            kind = TUFT_A
        elif pick < 0.50:
            kind = TUFT_B
        elif pick < 0.62:
            kind = FLOWER_YELLOW
        elif pick < 0.72:
            kind = FLOWER_PURPLE
        elif pick < 0.82:
            kind = FLOWER_WHITE
        elif pick < 0.88:
            kind = FLOWER_BLUE
        elif pick < 0.95:
            kind = STONES
        else:
            kind = ROCK
        placed.append({
            "kind": kind,
            "offset": Vector2(0.18 + hash01(tile, 20 + index) * 0.64, 0.22 + hash01(tile, 30 + index) * 0.6),
            "scale": 0.42 + hash01(tile, 40 + index) * 0.2,
        })
    return placed

# ---- painting --------------------------------------------------------------------------------------------------

static func _paint() -> Image:
    var image := Image.create(CELL * COLUMNS, CELL * (KINDS / COLUMNS), false, Image.FORMAT_RGBA8)
    image.fill(Color(0, 0, 0, 0))
    _tuft(image, TUFT_A, [Color("2f5d1c"), Color("4f8a2c"), Color("7fb04a")], 7, 11)
    _tuft(image, TUFT_B, [Color("3b6e22"), Color("689c36"), Color("a2c862")], 5, 29)
    _flower(image, FLOWER_YELLOW, Color("f2cf3d"), Color("c99a16"), 3, 5)
    _spike(image, FLOWER_PURPLE, Color("a07ad0"), Color("6c4a9a"))
    _flower(image, FLOWER_WHITE, Color("fbf6e4"), Color("c9c2a8"), 4, 17)
    _flower(image, FLOWER_BLUE, Color("6fa4e8"), Color("3d6cb2"), 3, 23)
    _stones(image, STONES)
    _rock(image, ROCK)
    return image

static func _origin(kind: int) -> Vector2:
    return Vector2(kind % COLUMNS, kind / COLUMNS) * CELL

static func _blend(image: Image, x: int, y: int, color: Color, strength: float) -> void:
    if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height() or strength <= 0.0:
        return
    var below := image.get_pixel(x, y)
    var alpha := clampf(strength * color.a, 0.0, 1.0)
    var out_alpha := alpha + below.a * (1.0 - alpha)
    if out_alpha <= 0.0:
        return
    var rgb := (Vector3(color.r, color.g, color.b) * alpha + Vector3(below.r, below.g, below.b) * below.a * (1.0 - alpha)) / out_alpha
    image.set_pixel(x, y, Color(rgb.x, rgb.y, rgb.z, out_alpha))

static func _disc(image: Image, kind: int, center: Vector2, radius: float, color: Color) -> void:
    var base := _origin(kind)
    for y in range(int(center.y - radius - 1), int(center.y + radius + 2)):
        for x in range(int(center.x - radius - 1), int(center.x + radius + 2)):
            var edge := radius + 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(center)
            _blend(image, int(base.x) + x, int(base.y) + y, color, clampf(edge, 0.0, 1.0))

static func _stroke(image: Image, kind: int, from: Vector2, to: Vector2, width: float, color: Color) -> void:
    var base := _origin(kind)
    var low := Vector2(minf(from.x, to.x), minf(from.y, to.y)) - Vector2.ONE * (width + 1.0)
    var high := Vector2(maxf(from.x, to.x), maxf(from.y, to.y)) + Vector2.ONE * (width + 1.0)
    for y in range(int(low.y), int(high.y) + 1):
        for x in range(int(low.x), int(high.x) + 1):
            var point := Vector2(x + 0.5, y + 0.5)
            var nearest := Geometry2D.get_closest_point_to_segment(point, from, to)
            var edge := width * 0.5 + 0.5 - point.distance_to(nearest)
            _blend(image, int(base.x) + x, int(base.y) + y, color, clampf(edge, 0.0, 1.0))

static func _tuft(image: Image, kind: int, greens: Array, blades: int, seed_value: int) -> void:
    var root := Vector2(CELL * 0.5, CELL * 0.84)
    _disc(image, kind, root + Vector2(0, 1), 6.0, Color(0.05, 0.12, 0.03, 0.28))
    for blade in blades:
        var t := float(blade) / float(blades - 1) - 0.5
        var lean := t * 13.0 + (hash01(Vector2i(blade, seed_value), 3) - 0.5) * 4.0
        var height := 12.0 + hash01(Vector2i(blade, seed_value), 5) * 8.0
        var tip := root + Vector2(lean, -height)
        var control := root + Vector2(lean * 0.35, -height * 0.55)
        var color: Color = greens[blade % greens.size()]
        _stroke(image, kind, root, control, 2.2, color.darkened(0.12))
        _stroke(image, kind, control, tip, 1.5, color)

static func _flower(image: Image, kind: int, petal: Color, heart: Color, stems: int, seed_value: int) -> void:
    _tuft(image, kind, [Color("3f7326"), Color("5f9a33")], 4, seed_value)
    for stem in stems:
        var angle := (float(stem) / float(stems) - 0.5) * 1.7
        var base := Vector2(CELL * 0.5 + (hash01(Vector2i(stem, seed_value), 7) - 0.5) * 8.0, CELL * 0.84)
        var top := base + Vector2(sin(angle) * 8.0, -9.0 - hash01(Vector2i(stem, seed_value), 9) * 8.0)
        _stroke(image, kind, base, top, 1.2, Color("3b6a24"))
        for petal_index in 5:
            var around := TAU * float(petal_index) / 5.0
            _disc(image, kind, top + Vector2(cos(around), sin(around)) * 2.1, 1.7, petal)
        _disc(image, kind, top, 1.3, heart)

static func _spike(image: Image, kind: int, light: Color, dark: Color) -> void:
    _tuft(image, kind, [Color("3f7326"), Color("5f9a33")], 4, 41)
    for stem in 3:
        var base := Vector2(CELL * 0.5 + (stem - 1) * 5.0, CELL * 0.84)
        var height := 14.0 + stem % 2 * 4.0
        _stroke(image, kind, base, base + Vector2((stem - 1) * 1.6, -height), 1.2, Color("3b6a24"))
        for bead in 6:
            var y := base.y - 5.0 - float(bead) * (height - 5.0) / 6.0
            var x := base.x + (stem - 1) * 1.6 * float(bead) / 6.0
            _disc(image, kind, Vector2(x + (bead % 2) * 1.4 - 0.7, y), 1.9 - float(bead) * 0.12, light if bead % 2 == 0 else dark)

static func _stones(image: Image, kind: int) -> void:
    for stone in [[Vector2(11, 22), 4.6], [Vector2(19, 23.5), 3.4], [Vector2(15, 18.5), 3.0]]:
        var center: Vector2 = stone[0]
        var radius: float = stone[1]
        _disc(image, kind, center + Vector2(0.8, 1.6), radius + 0.8, Color(0.03, 0.05, 0.02, 0.30))
        _disc(image, kind, center, radius, Color("8b8a82"))
        _disc(image, kind, center + Vector2(-radius * 0.28, -radius * 0.32), radius * 0.62, Color("b5b3a7"))
        _disc(image, kind, center + Vector2(radius * 0.38, radius * 0.4), radius * 0.5, Color("66655f"))

static func _rock(image: Image, kind: int) -> void:
    var center := Vector2(CELL * 0.5, CELL * 0.64)
    _disc(image, kind, center + Vector2(1.5, 5.5), 11.5, Color(0.03, 0.05, 0.02, 0.32))
    _disc(image, kind, center, 11.0, Color("767468"))
    _disc(image, kind, center + Vector2(3.5, 3.0), 8.2, Color("5f5e55"))
    _disc(image, kind, center + Vector2(-3.4, -3.4), 7.6, Color("9a988b"))
    _disc(image, kind, center + Vector2(-5.0, -5.4), 3.6, Color("c4c1b2"))
    _stroke(image, kind, center + Vector2(-2, 1), center + Vector2(4, -3), 0.9, Color("4d4c45"))
    for moss in [Vector2(5.5, 5.0), Vector2(7.5, 1.0), Vector2(2.5, 7.5)]:
        _disc(image, kind, center + moss, 2.0, Color("6e8f3c"))
