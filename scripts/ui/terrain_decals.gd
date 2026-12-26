class_name TerrainDecals
extends RefCounted

## Drawn helpers for the map: the soft dot, the mist over unexplored land and the hash that places scenery, so the same
## tile always looks the same on every device and every day. Presentation only: nothing here reads or changes game state.

const DOT_SIZE := 64
const DOT_REACH := 32.0 / 30.0  # half the image over the disc's radius, leaving a clear border for filtering

const MIST_SIZE := 128
const MIST_SPAN := 4  # cells covered by one repeat of the mist
const MIST_DARK := Color("1b212c")
const MIST_LIGHT := Color("414a59")

static var _mist: ImageTexture
static var _dot: ImageTexture

## A white disc with a one-pixel soft edge, tinted and scaled by the caller.
static func dot() -> ImageTexture:
    if _dot == null:
        var image := Image.create(DOT_SIZE, DOT_SIZE, false, Image.FORMAT_RGBA8)
        var middle := Vector2.ONE * DOT_SIZE * 0.5
        var radius := middle.x / DOT_REACH
        for y in DOT_SIZE:
            for x in DOT_SIZE:
                var edge := radius + 0.5 - (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(middle)
                image.set_pixel(x, y, Color(1, 1, 1, clampf(edge, 0.0, 1.0)))
        _dot = ImageTexture.create_from_image(image)
    return _dot

## Seamless drifting mist for unexplored land. It is one repeating image chosen only from the tile coordinate, so it says
## nothing about the terrain, settlements or armies underneath.
static func mist() -> ImageTexture:
    if _mist == null:
        var image := Image.create(MIST_SIZE, MIST_SIZE, false, Image.FORMAT_RGB8)
        for y in MIST_SIZE:
            for x in MIST_SIZE:
                var at := Vector2(x, y) / float(MIST_SIZE)
                var cloud := _periodic_noise(at, 4) * 0.55 + _periodic_noise(at, 8) * 0.30 + _periodic_noise(at, 16) * 0.15
                image.set_pixel(x, y, MIST_DARK.lerp(MIST_LIGHT, smoothstep(0.25, 0.80, cloud)))
        _mist = ImageTexture.create_from_image(image)
    return _mist

static func _periodic_noise(at: Vector2, cells: int) -> float:
    var scaled := at * cells
    var low := Vector2i(scaled.floor())
    var blend := scaled - Vector2(low)
    blend = blend * blend * (Vector2.ONE * 3.0 - blend * 2.0)
    var corner := func(offset: Vector2i) -> float:
        return hash01(Vector2i(posmod(low.x + offset.x, cells), posmod(low.y + offset.y, cells)), 90 + cells)
    return lerpf(lerpf(corner.call(Vector2i.ZERO), corner.call(Vector2i.RIGHT), blend.x),
        lerpf(corner.call(Vector2i.DOWN), corner.call(Vector2i.ONE), blend.x), blend.y)

## Deterministic 0..1 values for a tile; `salt` separates independent choices.
static func hash01(tile: Vector2i, salt: int) -> float:
    var h := (tile.x * 73856093) ^ (tile.y * 19349663) ^ (salt * 83492791)
    h = (h ^ (h >> 13)) * 1274126177
    h = h ^ (h >> 16)
    return float(h & 0xffff) / 65535.0
