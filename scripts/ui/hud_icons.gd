extends RefCounted

## Small procedural HUD glyphs (scroll chevrons and the dial compass). The manifest names illustrated replacements
## (`ui_chevron_up`, `ui_chevron_down`, `ui_compass`); these are used until those files are delivered.

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const BRASS := Color("e8c26a")
const BRASS_DARK := Color("6b4a16")

static var _cache: Dictionary = {}

static func chevron(up: bool) -> Texture2D:
    var id := "ui_chevron_up" if up else "ui_chevron_down"
    var painted: Texture2D = ArtAssets.texture(id)
    if painted != null:
        return painted
    if _cache.has(id):
        return _cache[id]
    var image := Image.create(32, 18, false, Image.FORMAT_RGBA8)
    for x in 32:
        var rise := absf(float(x) - 15.5) * 0.62
        var y_tip := (3.0 + rise) if up else (14.0 - rise)
        for thickness in 4:
            var y := int(round(y_tip + (thickness if up else -thickness)))
            for dy in [-1, 0, 1]:
                var py: int = y + dy
                if py >= 0 and py < 18:
                    image.set_pixel(x, py, BRASS if thickness > 0 else BRASS_DARK)
    var texture := ImageTexture.create_from_image(image)
    _cache[id] = texture
    return texture

## The bar that stands for "make this smaller", as on a window.
static func minimize() -> Texture2D:
    if not _cache.has("minimize"):
        var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
        image.fill_rect(Rect2i(5, 14, 22, 6), BRASS_DARK)
        image.fill_rect(Rect2i(5, 14, 22, 4), BRASS)
        _cache["minimize"] = ImageTexture.create_from_image(image)
    return _cache["minimize"]

static func compass() -> Texture2D:
    var painted: Texture2D = ArtAssets.texture("ui_compass")
    if painted != null:
        return painted
    if _cache.has("compass"):
        return _cache["compass"]
    var size := 40
    var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
    var center := Vector2(size - 1, size - 1) * 0.5
    for y in size:
        for x in size:
            var offset := Vector2(x, y) - center
            var distance := offset.length()
            if distance <= 17.5 and distance >= 15.0:
                image.set_pixel(x, y, BRASS)
            elif distance < 15.0:
                image.set_pixel(x, y, Color(0.05, 0.08, 0.16, 0.9))
    # North needle (brass) and south needle (dark), a small hub and four cardinal ticks.
    for step in 13:
        var half_width := float(13 - step) * 0.32
        for dx in range(-int(half_width), int(half_width) + 1):
            image.set_pixel(int(center.x) + dx, int(center.y) - step, BRASS)
            image.set_pixel(int(center.x) + dx, int(center.y) + step, Color("8b95a8"))
    for tick: Vector2 in [Vector2(0, -19), Vector2(0, 19), Vector2(-19, 0), Vector2(19, 0)]:
        var at: Vector2 = center + tick
        for dx in range(-1, 2):
            for dy in range(-1, 2):
                var px := int(at.x) + dx
                var py := int(at.y) + dy
                if px >= 0 and px < size and py >= 0 and py < size:
                    image.set_pixel(px, py, BRASS)
    var texture := ImageTexture.create_from_image(image)
    _cache["compass"] = texture
    return texture
