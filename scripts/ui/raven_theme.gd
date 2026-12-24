class_name RavenTheme
extends RefCounted

## "Raven's Chart" look (TAD v0.13 section 3): carved dark wood, brass frames, parchment panels and a navy
## heraldic ribbon. Every texture is generated from code at start-up (deterministic, no shipped bitmaps), then
## cached; sizes are small (<= 128 px) and used as nine-slice StyleBoxTexture skins, so the web download is
## unaffected. Callers use the `*_style()` helpers or take the whole `build()` Theme from the root control.

const WOOD_DARK := Color("1d130c")
const WOOD := Color("3a2616")
const WOOD_LIGHT := Color("5a3b22")
const BRASS := Color("c9973a")
const BRASS_LIGHT := Color("f1d08a")
const BRASS_DARK := Color("6b4a16")
const PARCHMENT := Color("e8d9b0")
const PARCHMENT_DARK := Color("cdb88a")
const INK := Color("2b1d12")
const NAVY := Color("14244a")
const NAVY_DEEP := Color("0c1630")
const CREAM := Color("f6e7c1")
const DANGER := Color("b3412f")

const FONT_REGULAR := "res://assets/fonts/gelasio-regular.ttf"
const FONT_BOLD := "res://assets/fonts/gelasio-bold.ttf"
const FONT_DISPLAY := "res://assets/fonts/pirata-one.ttf"

static var _cache: Dictionary = {}
static var _theme: Theme

static func build() -> Theme:
    if _theme != null:
        return _theme
    var theme := Theme.new()
    theme.default_font = body_font(false)
    theme.default_font_size = 18
    theme.set_color("font_color", "Label", CREAM)
    theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
    theme.set_constant("shadow_offset_x", "Label", 0)
    theme.set_constant("shadow_offset_y", "Label", 1)
    theme.set_stylebox("panel", "PanelContainer", panel_style("wood"))
    theme.set_stylebox("panel", "Panel", panel_style("wood"))
    for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        theme.set_stylebox(state, "Button", button_style("wood", state))
    theme.set_color("font_color", "Button", CREAM)
    theme.set_color("font_hover_color", "Button", Color.WHITE)
    theme.set_color("font_pressed_color", "Button", BRASS_LIGHT)
    theme.set_color("font_focus_color", "Button", CREAM)
    theme.set_color("font_disabled_color", "Button", Color("8a7a60"))
    theme.set_font("font", "Button", body_font(true))
    theme.set_font_size("font_size", "Button", 16)
    _theme = theme
    return theme

static func body_font(bold: bool) -> Font:
    var key := "font_bold" if bold else "font_regular"
    if _cache.has(key):
        return _cache[key]
    var variation := FontVariation.new()
    var base: Font = load(FONT_BOLD if bold else FONT_REGULAR)
    variation.base_font = base
    variation.opentype_features = {"lnum": 1, "pnum": 1}  # lining, proportional figures
    _cache[key] = variation
    return variation

static func display_font() -> Font:
    if not _cache.has("font_display"):
        _cache["font_display"] = load(FONT_DISPLAY)
    return _cache["font_display"]

## Short titles only (Pirata One): headings such as "Day 8" or panel names.
static func title_label(label: Label, size := 26) -> void:
    label.add_theme_font_override("font", display_font())
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", BRASS_LIGHT)

## Section heading on a navy heraldic band, used between parchment panels.
static func ribbon(text: String, size := 28) -> Label:
    var label := Label.new()
    label.text = text
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label(label, size)
    label.add_theme_color_override("font_color", CREAM)
    var band: StyleBoxTexture = panel_style("navy").duplicate()
    band.set_content_margin_all(4.0)
    label.add_theme_stylebox_override("normal", band)
    return label

# ---- skins -----------------------------------------------------------------------------------------------------

const A1_TOOLBAR := "res://assets/raven_crown/interface/toolbar-style.tres"
const A1_TEXTURES := {"wood": "res://assets/raven_crown/interface/carved-wood.png",
    "parchment": "res://assets/raven_crown/interface/parchment.png"}

## The adventure toolbar: A1's painted oak-and-brass strip (PR #581) when present, else the procedural wood skin.
static func toolbar_style() -> StyleBox:
    if ResourceLoader.exists(A1_TOOLBAR):
        var painted: StyleBoxTexture = (load(A1_TOOLBAR) as StyleBoxTexture).duplicate()
        painted.set_content_margin_all(4.0)
        painted.content_margin_left = 6.0
        painted.content_margin_right = 6.0
        return painted
    var box: StyleBoxTexture = panel_style("wood").duplicate()
    box.set_content_margin_all(4.0)
    return box

## kind: "wood" (HUD and carousels), "parchment" (reading panels), "navy" (selection ribbon), "slot" (troop slot).
static func panel_style(kind: String) -> StyleBoxTexture:
    var key := "panel_" + kind
    if _cache.has(key):
        return _cache[key]
    var box := StyleBoxTexture.new()
    var edge := 14.0 if kind != "slot" else 8.0
    if A1_TEXTURES.has(kind) and ResourceLoader.exists(A1_TEXTURES[kind]):
        # A1's painted carved oak and parchment (interface pack, PR #581) replace the procedural fill and frame.
        box.texture = load(A1_TEXTURES[kind])
        edge = 18.0
    else:
        box.texture = ImageTexture.create_from_image(_panel_image(kind))
    box.set_texture_margin_all(edge)
    box.set_content_margin_all(edge - 2.0)
    box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
    box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
    _cache[key] = box
    return box

## The painted corner ornament of parchment.png, in pixels of the picture.
const PARCHMENT_CORNER := 54.0

## Parchment for blocks of text: wider margins keep the words clear of the painted corner ornaments.
static func page_style() -> StyleBoxTexture:
    if not _cache.has("page"):
        var page: StyleBoxTexture = panel_style("parchment").duplicate()
        page.set_content_margin_all(26.0)
        page.content_margin_left = 30.0
        _cache["page"] = page
    return _cache["page"]

## kind: "wood" (secondary) or "brass" (primary); state: normal | hover | pressed | disabled | focus.
static func button_style(kind: String, state: String) -> StyleBox:
    var key := "button_%s_%s" % [kind, state]
    if _cache.has(key):
        return _cache[key]
    var box := StyleBoxTexture.new()
    box.texture = ImageTexture.create_from_image(_button_image(kind, state))
    box.set_texture_margin_all(10.0)
    box.content_margin_left = 8.0
    box.content_margin_right = 8.0
    box.content_margin_top = 8.0
    box.content_margin_bottom = 8.0
    if state == "focus":
        var focus := StyleBoxFlat.new()
        focus.draw_center = false
        focus.border_color = BRASS_LIGHT
        focus.set_border_width_all(2)
        focus.set_corner_radius_all(6)
        _cache[key] = focus
        return focus
    _cache[key] = box
    return box

static func apply_brass_button(button: Button, size := 20) -> void:
    button.begin_bulk_theme_override()
    for state: String in ["normal", "hover", "pressed", "disabled"]:
        button.add_theme_stylebox_override(state, button_style("brass", state))
    for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(color_name, INK)
    button.add_theme_color_override("font_disabled_color", Color("e3cf9f"))
    button.add_theme_font_override("font", body_font(true))
    button.add_theme_font_size_override("font_size", size)
    button.end_bulk_theme_override()

static func apply_wood_button(button: Button, size := 16) -> void:
    button.begin_bulk_theme_override()
    for state: String in ["normal", "hover", "pressed", "disabled"]:
        button.add_theme_stylebox_override(state, button_style("wood", state))
    for color_name: String in ["font_color", "font_focus_color"]:
        button.add_theme_color_override(color_name, CREAM)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", BRASS_LIGHT)
    button.add_theme_font_override("font", body_font(true))
    button.add_theme_font_size_override("font_size", size)
    button.end_bulk_theme_override()

# ---- procedural textures ---------------------------------------------------------------------------------------

static func _noise(seed_value: int, frequency: float) -> FastNoiseLite:
    var noise := FastNoiseLite.new()
    noise.seed = seed_value
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = frequency
    return noise

static func _wood_color(x: int, y: int, base: Color, grain: FastNoiseLite, speckle: FastNoiseLite, vertical := false) -> Color:
    var along := float(x) if not vertical else float(y)
    var across := float(y) if not vertical else float(x)
    # Long grain lines: noise stretched along the plank, with a few darker growth rings.
    var line := grain.get_noise_2d(along * 0.18, across * 1.6)
    var ring := sin(across * 0.55 + grain.get_noise_2d(along * 0.05, across * 0.3) * 5.0) * 0.5 + 0.5
    var fine := speckle.get_noise_2d(float(x), float(y))
    var shade := 1.0 + line * 0.16 + (ring - 0.5) * 0.10 + fine * 0.05
    return Color(clampf(base.r * shade, 0.0, 1.0), clampf(base.g * shade, 0.0, 1.0), clampf(base.b * shade, 0.0, 1.0), 1.0)

static func _parchment_color(x: int, y: int, w: int, h: int, blotch: FastNoiseLite, fiber: FastNoiseLite) -> Color:
    var base := PARCHMENT
    var cloud := blotch.get_noise_2d(float(x), float(y))
    var strand := fiber.get_noise_2d(float(x) * 0.6, float(y) * 2.4)
    var shade := 1.0 + cloud * 0.07 + strand * 0.03
    # Gently darker toward the edges, like aged vellum.
    var dx := minf(float(x), float(w - 1 - x)) / float(w) * 2.0
    var dy := minf(float(y), float(h - 1 - y)) / float(h) * 2.0
    shade -= (1.0 - clampf(minf(dx, dy) * 3.0, 0.0, 1.0)) * 0.10
    return Color(clampf(base.r * shade, 0.0, 1.0), clampf(base.g * shade, 0.0, 1.0), clampf(base.b * shade, 0.0, 1.0), 1.0)

static func _brass_at(depth: int, light: bool) -> Color:
    # depth 0 = outer edge ... 3 = inner. Lit from the top-left.
    match depth:
        0: return BRASS_DARK.darkened(0.4)
        1: return BRASS_LIGHT if light else BRASS_DARK
        2: return BRASS if light else BRASS_DARK.lightened(0.15)
        _: return BRASS_DARK.darkened(0.25)
    return BRASS

static func _frame(image: Image, border: int, studs: bool) -> void:
    var w := image.get_width()
    var h := image.get_height()
    for y in h:
        for x in w:
            var depth := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
            if depth >= border:
                continue
            var lit := (x < w / 2 and depth == x) or (y < h / 2 and depth == y)
            image.set_pixel(x, y, _brass_at(mini(depth, 3), lit))
    if not studs:
        return
    for corner: Vector2i in [Vector2i(border + 3, border + 3), Vector2i(w - border - 4, border + 3),
            Vector2i(border + 3, h - border - 4), Vector2i(w - border - 4, h - border - 4)]:
        for y in range(-3, 4):
            for x in range(-3, 4):
                var distance := Vector2(x, y).length()
                if distance <= 3.2:
                    var tone := BRASS_LIGHT if (x + y) < 0 else BRASS_DARK.lightened(0.2)
                    image.set_pixel(corner.x + x, corner.y + y, tone.lerp(BRASS, clampf(distance / 3.2, 0.0, 1.0) * 0.6))

static func _panel_image(kind: String) -> Image:
    var size := 64 if kind != "slot" else 32
    var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
    var grain := _noise(11, 0.5)
    var speckle := _noise(23, 0.9)
    var blotch := _noise(5, 0.06)
    for y in size:
        for x in size:
            match kind:
                "parchment":
                    image.set_pixel(x, y, _parchment_color(x, y, size, size, blotch, grain))
                "navy":
                    var glow := 1.0 + blotch.get_noise_2d(float(x), float(y)) * 0.18 + (1.0 - float(y) / float(size)) * 0.18
                    image.set_pixel(x, y, Color(NAVY.r * glow, NAVY.g * glow, NAVY.b * glow, 1.0))
                "slot":
                    var inner := 1.0 + speckle.get_noise_2d(float(x), float(y)) * 0.12
                    image.set_pixel(x, y, Color(NAVY_DEEP.r * inner, NAVY_DEEP.g * inner, NAVY_DEEP.b * inner, 1.0))
                _:
                    image.set_pixel(x, y, _wood_color(x, y, WOOD, grain, speckle))
    _frame(image, 3 if kind != "slot" else 2, kind != "slot" and kind != "parchment")
    if kind == "parchment":
        _frame(image, 2, false)
    return image

static func _button_image(kind: String, state: String) -> Image:
    var size := 48
    var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
    var grain := _noise(31, 0.5)
    var speckle := _noise(47, 0.9)
    var base := WOOD_LIGHT if kind == "wood" else BRASS
    var factor := 1.0
    match state:
        "hover": factor = 1.12
        "pressed": factor = 0.82
        "disabled": factor = 0.6
    for y in size:
        for x in size:
            var color := _wood_color(x, y, base, grain, speckle)
            if kind == "brass":
                # A top-lit metal gradient with a faint horizontal brushing.
                var lift := (0.5 - float(y) / float(size)) * 0.35
                color = Color(clampf(base.r * (1.0 + lift) * (1.0 + speckle.get_noise_2d(float(x) * 0.15, float(y) * 2.0) * 0.06), 0.0, 1.0),
                    clampf(base.g * (1.0 + lift) * (1.0 + speckle.get_noise_2d(float(x) * 0.15, float(y) * 2.0) * 0.06), 0.0, 1.0),
                    clampf(base.b * (1.0 + lift), 0.0, 1.0), 1.0)
            image.set_pixel(x, y, Color(clampf(color.r * factor, 0.0, 1.0), clampf(color.g * factor, 0.0, 1.0), clampf(color.b * factor, 0.0, 1.0), 1.0))
    var border := 3 if kind == "wood" else 4
    for y in size:
        for x in size:
            var depth := mini(mini(x, size - 1 - x), mini(y, size - 1 - y))
            if depth >= border:
                continue
            var lit := (x < size / 2 and depth == x) or (y < size / 2 and depth == y)
            var tone := _brass_at(mini(depth, 3), lit)
            if kind == "brass":
                tone = BRASS_LIGHT.lerp(Color.WHITE, 0.2) if (depth == 1 and lit) else (BRASS_DARK.darkened(0.3) if depth != 1 else BRASS_DARK)
            if state == "disabled":
                tone = tone.darkened(0.45)
            image.set_pixel(x, y, tone)
    return image
