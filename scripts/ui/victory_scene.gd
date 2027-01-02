extends Control

## The winning scene of a campaign (#962): a few seconds before the final screen, once per finished campaign. Steel: two
## swords clash, the kingdom's banners unroll and the victor raises the blade. Crown: the relics meet in the fire and the
## forged Crown shines. Presentation only: the final screen is ready beneath, and a tap, a key or Continue leads to it.
## Reduced motion skips the scene.

signal finished

const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Sounds = preload("res://scripts/ui/sounds.gd")

enum Kind { STEEL, CROWN }

const ART := {Kind.STEEL: "res://assets/story/05-war-for-the-relics.webp", Kind.CROWN: "res://assets/story/06-crown-reforged.webp"}
## Places in the paintings, as shares of their width and height.
const SWORD_TIP := Vector2(0.701, 0.150)
const SWORD_HILT := Vector2(0.589, 0.277)
const CROWN := Vector2(0.491, 0.283)
const BEAM_FROM := Vector2(0.497, 0.262)
## The part of each painting that a wide screen keeps in view.
const FOCUS := {Kind.STEEL: 0.262, Kind.CROWN: 0.315}

const CLASH := 0.75  # the blades meet
const MELD := 1.7  # the relics become the Crown
const SECONDS := {Kind.STEEL: 5.6, Kind.CROWN: 6.2}
const LEAVE_SECONDS := 0.35
## A tap meant for the screen before does not skip the scene.
const MISTAP_SECONDS := 0.4
const ZOOM := 0.07
const SPARKS := 46
const MOTES := 34

## The pictures of the relics have a dark ground; only what is brighter than it adds light.
const RELIC_SHADER := "shader_type canvas_item;
render_mode blend_add;
void fragment() { COLOR.rgb = max(COLOR.rgb - vec3(0.16, 0.13, 0.12), vec3(0.0)) * 1.25; }"

const STEEL_LIGHT := Color("eef3fa")
const STEEL_SHADE := Color("8795aa")
const EMBER := Color("ff9a3c")
const SHINE := Color("ffd98a")

var kind := Kind.STEEL
var heading := ""
var kingdom := ""
var cloth := Color.WHITE
var relics: Array = []
var skip_button: Button
var elapsed := 0.0
var _leaving := -1.0  # seconds since the scene began to fade, or -1
var _announced := false
var _struck := false
var _unit := 1.0
var _art: Texture2D
var _halo: GradientTexture2D
var _light: Control  # adds light to what lies beneath
var _hoard: Control  # the relics on their way
var _front: Control
var _seeds: Array[Vector4] = []

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    var random := RandomNumberGenerator.new()
    random.seed = 962
    for index in maxi(SPARKS, MOTES):
        _seeds.append(Vector4(random.randf(), random.randf(), random.randf(), random.randf()))
    var fade := Gradient.new()
    fade.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
    fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
    _halo = GradientTexture2D.new()
    _halo.gradient = fade
    _halo.width = 128
    _halo.height = 128
    _halo.fill = GradientTexture2D.FILL_RADIAL
    _halo.fill_from = Vector2(0.5, 0.5)
    _halo.fill_to = Vector2(1.0, 0.5)
    _light = _layer(_draw_light)
    var add := CanvasItemMaterial.new()
    add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    _light.material = add
    _hoard = _layer(_draw_relics)
    var shader := Shader.new()
    shader.code = RELIC_SHADER
    var glowing := ShaderMaterial.new()
    glowing.shader = shader
    _hoard.material = glowing
    _front = _layer(_draw_front)
    skip_button = Button.new()
    skip_button.name = "SkipVictoryScene"
    skip_button.text = tr("Continue")
    skip_button.pressed.connect(_skip)
    add_child(skip_button)
    resized.connect(func() -> void: fit(_unit))
    set_process(false)
    hide()

func _layer(paint: Callable) -> Control:
    var layer := Control.new()
    layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.draw.connect(paint)
    add_child(layer)
    return layer

## Whether the scene plays. Without it the fanfare sounds at once.
func play(scene: Kind, title: String, victor: String, color: Color, crown_relics: Array, css_unit: float) -> bool:
    _announced = false
    if ReducedMotion.enabled():
        _announce()
        return false
    kind = scene
    heading = title
    kingdom = victor
    cloth = color
    relics = crown_relics
    elapsed = 0.0
    _leaving = -1.0
    _struck = false
    _art = load(ART[kind])
    modulate.a = 1.0
    mouse_filter = Control.MOUSE_FILTER_STOP
    show()
    fit(css_unit)
    skip_button.grab_focus()
    set_process(true)
    return true

func fit(css_unit: float) -> void:
    _unit = css_unit
    if not visible:
        return
    RealmUi.style_button(skip_button, false, int(16 * _unit))
    for state: String in ["normal", "focus"]:
        skip_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
    var room := Vector2(132.0 * _unit, maxf(44.0 * _unit, UiStyle.touch_px(self)))
    skip_button.size = room
    var foot := size.y - UiStyle.safe_insets.w - room.y - 6.0 * _unit
    skip_button.position = Vector2((size.x - room.x) / 2.0, foot)
    if size.x > size.y:  # the title needs the middle of a low screen
        skip_button.position.x = size.x - UiStyle.safe_insets.z - room.x - 12.0 * _unit
    _redraw()

## Ends the scene at once, for a screen that replaces the final one.
func close() -> void:
    if not visible:
        return
    _announce()
    set_process(false)
    hide()
    _art = null
    finished.emit()

func _announce() -> void:
    if not _announced:
        _announced = true
        Sounds.play("victory")

func _skip() -> void:
    if elapsed < MISTAP_SECONDS or _leaving >= 0.0:
        return
    _announce()
    _leaving = 0.0
    mouse_filter = Control.MOUSE_FILTER_IGNORE  # the final screen answers while the scene fades

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        accept_event()
        _skip()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and is_visible_in_tree() and _leaving < 0.0:
        get_viewport().set_input_as_handled()
        if event.pressed and not event.echo:
            _skip()

func _process(delta: float) -> void:
    var step := minf(delta, 0.1)  # a slow frame swallows nothing
    elapsed += step
    if kind == Kind.STEEL and not _struck and elapsed >= CLASH and _leaving < 0.0:
        _struck = true
        Sounds.play("hit")
    if elapsed >= (CLASH + 0.35 if kind == Kind.STEEL else MELD):
        _announce()
    if _leaving >= 0.0:
        _leaving += step
    elif elapsed >= SECONDS[kind]:
        _skip()
    if _leaving >= LEAVE_SECONDS:
        close()
        return
    modulate.a = 1.0 - maxf(_leaving, 0.0) / LEAVE_SECONDS
    _redraw()

func _redraw() -> void:
    queue_redraw()
    _light.queue_redraw()
    _hoard.queue_redraw()
    _front.queue_redraw()

# ---- the painting ---------------------------------------------------------------------------------------------------

func _wide() -> bool:
    return size.x > size.y

## How far something that lasts from `begin` to `end` has come, 0 to 1.
func _at(begin: float, end: float) -> float:
    return clampf((elapsed - begin) / (end - begin), 0.0, 1.0)

static func _out(share: float) -> float:
    return 1.0 - pow(1.0 - share, 3.0)

## A little overshoot, for what lands.
static func _land(share: float) -> float:
    var back := share - 1.0
    return 1.0 + 2.7 * back * back * back + 1.7 * back * back

func _shake() -> Vector2:
    if kind != Kind.STEEL or elapsed < CLASH:
        return Vector2.ZERO
    var left := 1.0 - _at(CLASH, CLASH + 0.35)
    return Vector2(sin(elapsed * 95.0), cos(elapsed * 80.0)) * 5.0 * _unit * left * left

## Where the whole painting lies. It covers the screen, and a wide one keeps the raised sword or the Crown.
func _canvas() -> Rect2:
    var whole := _art.get_size()
    var zoom := 1.0 + ZOOM * smoothstep(0.0, SECONDS[kind], elapsed)
    var shown := whole * maxf(size.x / whole.x, size.y / whole.y) * zoom
    var at := (size - shown) * 0.5
    at.y = clampf(size.y * 0.44 - shown.y * FOCUS[kind], size.y - shown.y, 0.0) if _wide() else minf(0.0, (size.y - shown.y) * 0.2)
    if not _wide():  # the sword stands right of the middle
        at.x = clampf(size.x * 0.5 - shown.x * (0.56 if kind == Kind.STEEL else CROWN.x), size.x - shown.x, 0.0)
    return Rect2(at + _shake(), shown)

func _place(share: Vector2) -> Vector2:
    var canvas := _canvas()
    return canvas.position + canvas.size * share

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), RealmUi.PAGE)
    if _art == null:
        return
    var seen := 0.12 + 0.88 * _out(_at(CLASH, CLASH + 0.9) if kind == Kind.STEEL else _at(MELD, MELD + 0.8))
    if kind == Kind.CROWN and elapsed < MELD:
        seen = 0.05 + 0.15 * _at(0.0, MELD)
    draw_texture_rect(_art, _canvas(), false, Color(seen, seen, seen))
    var foot := size.y * (0.42 if _wide() else 0.52)
    var clear := Color(RealmUi.PAGE, 0.0)
    var dark := Color(RealmUi.PAGE, 0.92)
    draw_polygon(PackedVector2Array([Vector2(0, foot), Vector2(size.x, foot), Vector2(size.x, size.y * 0.8), Vector2(0, size.y * 0.8)]),
        PackedColorArray([clear, clear, dark, dark]))
    draw_rect(Rect2(0, size.y * 0.8, size.x, size.y * 0.2), dark)

# ---- light ----------------------------------------------------------------------------------------------------------

func _glow(at: Vector2, radius: float, color: Color) -> void:
    if radius > 0.0 and color.a > 0.0:
        _light.draw_texture_rect(_halo, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

func _flash(strength: float, color: Color) -> void:
    if strength > 0.0:
        _light.draw_rect(Rect2(Vector2.ZERO, size), Color(color, strength))

func _draw_light() -> void:
    if _art == null:
        return
    if kind == Kind.STEEL:
        _steel_light()
    else:
        _crown_light()

func _steel_light() -> void:
    if elapsed < CLASH:
        return
    var since := elapsed - CLASH
    var heart := _clash_point()
    _flash(0.7 * pow(1.0 - _at(CLASH, CLASH + 0.4), 3.0), Color("ffc27a"))
    _glow(heart, _reach() * (0.25 + 0.5 * _out(_at(CLASH, CLASH + 0.5))), Color(SHINE, 1.0 - _at(CLASH, CLASH + 0.6)))
    for index in SPARKS:
        var luck := _seeds[index]
        var life := 0.5 + 0.9 * luck.z
        if since >= life:
            continue
        var way := Vector2.from_angle(TAU * luck.x) * _reach() * (0.25 + 0.75 * luck.y)
        var fall := Vector2(0, _reach() * 0.9)
        var spot := heart + way * _out(since / life) + fall * since * since
        var before := maxf(since - 0.05, 0.0)
        var tail := heart + way * _out(before / life) + fall * before * before
        _light.draw_line(tail, spot, Color(EMBER.lerp(STEEL_LIGHT, luck.w), 1.0 - since / life), (1.2 + 1.6 * luck.w) * _unit)
    # A gleam runs up the raised blade and breaks at its tip.
    var climb := _at(1.7, 2.2)
    if climb > 0.0 and climb < 1.0:
        _glow(_place(SWORD_HILT.lerp(SWORD_TIP, climb)), 26.0 * _unit, Color(1, 1, 1, 0.9))
    if elapsed > 2.15:
        var burst := 1.0 - _at(2.15, 2.9)
        var steady := 0.35 + 0.1 * sin(elapsed * 4.0)
        _star(_place(SWORD_TIP), (34.0 + 90.0 * burst) * _unit, Color(SHINE, maxf(burst, steady)))
    _embers(_at(1.0, 1.8), EMBER)

func _crown_light() -> void:
    var heart := _place(CROWN)
    var gather := _at(0.0, MELD)
    if elapsed < MELD:
        _glow(heart, _reach() * (0.1 + 0.55 * gather * gather), Color(EMBER, 0.25 + 0.6 * gather))
        for index in relics.size():
            # Each relic leaves a trail of light on its way into the fire.
            for step in range(24, 0, -1):
                _glow(_relic_place(index, gather - step * 0.009), (1.0 - step * 0.034) * maxf(22.0 * _unit, _reach() * 0.055), Color(SHINE, 0.3 - step * 0.012))
            var spot := _relic_place(index, gather)
            _glow(spot, _relic_side() * 0.9, Color(SHINE, 0.4))
        return
    _flash(pow(1.0 - _at(MELD, MELD + 0.7), 3.0), Color("ffdc9a"))
    var awake := _out(_at(MELD, MELD + 1.0))
    var from := _place(BEAM_FROM)
    var far := size.length()
    for index in (12 if awake > 0.01 else 0):  # a ray without length cannot be drawn
        var luck := _seeds[index]
        var turn := TAU * (index + 0.4 * luck.x) / 12.0 + (elapsed - MELD) * 0.13
        var half := 0.05 + 0.06 * luck.y
        var strength := awake * (0.2 + 0.1 * sin(elapsed * 1.7 + luck.z * TAU))
        var warm := SHINE.lerp(EMBER, 0.35)
        var clear := Color(warm, 0.0)
        var bright := Color(warm, strength)
        # A kite that is bright along its middle and ends softly on every side.
        var middle := from + Vector2.from_angle(turn) * far * 0.4 * awake
        var point := from + Vector2.from_angle(turn) * far * awake
        for edge: float in [-half, half]:
            var side := from + Vector2.from_angle(turn + edge) * far * 0.45 * awake
            _light.draw_polygon(PackedVector2Array([from, side, middle]), PackedColorArray([bright, clear, bright]))
            _light.draw_polygon(PackedVector2Array([side, point, middle]), PackedColorArray([clear, clear, bright]))
    # A ring of light runs out over the land.
    var wave := _at(MELD, MELD + 1.1)
    if wave < 1.0:
        for ring in 6:
            _light.draw_arc(heart, far * 0.7 * _out(wave), 0.0, TAU, 72, Color(SHINE, 0.13 * (1.0 - wave)), (2.0 + 7.0 * ring) * _unit, true)
    _glow(heart, _reach() * (0.42 + 0.03 * sin(elapsed * 3.0)), Color(SHINE, 0.55 * awake))
    _star(from, (40.0 + 110.0 * (1.0 - _at(MELD, MELD + 0.9))) * _unit, Color(1.0, 0.95, 0.8, 0.8))
    _embers(_at(MELD, MELD + 0.8), SHINE)

func _relic_side() -> float:
    var gather := _at(0.0, MELD)
    return maxf(92.0 * _unit, _reach() * 0.24) * (1.0 - 0.5 * gather * gather)

func _draw_relics() -> void:
    if _art == null or kind != Kind.CROWN or elapsed >= MELD:
        return
    var side := _relic_side()
    for index in relics.size():
        var icon := ArtAssets.artifact_icon(relics[index])
        if icon != null:
            _hoard.draw_texture_rect(icon, Rect2(_relic_place(index, _at(0.0, MELD)) - Vector2.ONE * side / 2.0, Vector2.ONE * side), false,
                Color(1, 1, 1, _at(0.0, 0.3)))

## On a spiral from the edge of the picture to the heart of the fire.
func _relic_place(index: int, share: float) -> Vector2:
    share = clampf(share, 0.0, 1.0)
    var turn := TAU * index / maxi(relics.size(), 1) - PI / 2.0 + 4.4 * share * share
    return _place(CROWN) + Vector2.from_angle(turn) * _reach() * 0.62 * (1.0 - share * share * share)

func _star(at: Vector2, arm: float, color: Color) -> void:
    _glow(at, arm * 0.6, color)
    var end := Color(color, 0.0)
    for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
        var side := way.orthogonal() * arm * 0.045
        _light.draw_polygon(PackedVector2Array([at - side, at + way * arm, at + side]), PackedColorArray([color, end, color]))

## Motes of light that drift up from the foot of the picture.
func _embers(strength: float, color: Color) -> void:
    if strength <= 0.0:
        return
    for index in MOTES:
        var luck := _seeds[index]
        var way := fposmod(luck.y + elapsed * (0.06 + 0.09 * luck.z), 1.0)
        var spot := Vector2(size.x * luck.x + sin(elapsed * (0.8 + luck.w) + luck.x * TAU) * 14.0 * _unit, size.y * (1.0 - way))
        _glow(spot, (3.0 + 4.0 * luck.w) * _unit, Color(color, strength * 0.9 * sin(way * PI)))

func _reach() -> float:
    return minf(size.x, size.y) * 0.62

# ---- swords, banners and words ----------------------------------------------------------------------------------------

func _clash_point() -> Vector2:
    return Vector2(size.x * 0.5, size.y * 0.42)

func _draw_front() -> void:
    if _art == null:
        return
    if kind == Kind.STEEL:
        _draw_banners()
        _draw_swords()
    _draw_title()

func _draw_swords() -> void:
    var gone := _at(CLASH + 0.35, CLASH + 0.95)
    if gone >= 1.0:
        return
    var swing := _at(0.05, CLASH)
    swing = pow(swing, 1.7)  # faster and faster until the blades meet
    var recoil := sin(_at(CLASH, CLASH + 0.35) * PI) * 0.1
    var long := minf(size.y * 0.5, size.x * 0.85)
    for side: float in [-1.0, 1.0]:
        var hand := _clash_point() + Vector2(side * lerpf(size.x * 0.5 + long * 0.45, long * 0.34, swing), long * lerpf(0.1, 0.36, swing))
        var lean := -side * (lerpf(-0.9, 0.76, swing) - recoil)
        _front.draw_set_transform(hand + _shake(), lean, Vector2.ONE * long)
        _draw_sword(1.0 - gone)
    _front.draw_set_transform(Vector2.ZERO)

## One sword of length 1 that points up from its guard.
func _draw_sword(alpha: float) -> void:
    var tip := Vector2(0, -0.86)
    var light := Color(STEEL_LIGHT, alpha)
    var shade := Color(STEEL_SHADE, alpha)
    var gold := Color(RealmUi.GOLD_FILL, alpha)
    var brown := Color(Color("5a3320"), alpha)
    _front.draw_polygon(PackedVector2Array([Vector2(-0.032, 0), Vector2(-0.024, -0.76), tip, Vector2(0, 0)]), PackedColorArray([light, light, light, light]))
    _front.draw_polygon(PackedVector2Array([Vector2(0, 0), tip, Vector2(0.024, -0.76), Vector2(0.032, 0)]), PackedColorArray([shade, shade, shade, shade]))
    _front.draw_polyline(PackedVector2Array([Vector2(-0.032, 0), Vector2(-0.024, -0.76), tip, Vector2(0.024, -0.76), Vector2(0.032, 0)]),
        Color(Color("2a3344"), alpha), 0.007, true)  # also smooths the slanted edges
    _front.draw_rect(Rect2(-0.016, 0.02, 0.032, 0.15), brown)
    _front.draw_colored_polygon(PackedVector2Array([Vector2(-0.14, -0.022), Vector2(0, -0.008), Vector2(0.14, -0.022), Vector2(0.125, 0.018), Vector2(0, 0.03), Vector2(-0.125, 0.018)]), gold)
    _front.draw_circle(Vector2(0, 0.19), 0.03, gold)
    _front.draw_circle(Vector2(0, 0.19), 0.016, Color(Color("b3202c"), alpha))

## The banners of the kingdom that won, unrolled from the top edge.
func _draw_banners() -> void:
    var down := _land(_at(CLASH + 0.45, CLASH + 1.25))
    if elapsed < CLASH + 0.45:
        return
    var across := minf(size.x * 0.15, 92.0 * _unit)
    var drop := minf(size.y * (0.62 if _wide() else 0.36), across * 4.2) * down
    var inset := maxf(UiStyle.safe_insets.x, UiStyle.safe_insets.z) + size.x * 0.035
    for side: int in [0, 1]:
        var left := inset if side == 0 else size.x - inset - across
        var slices := 18
        for slice in slices:
            var a := float(slice) / slices
            var b := float(slice + 1) / slices
            var top := PackedVector2Array([_hang(left, across, drop, a, side), _hang(left, across, drop, b, side)])
            var wide := Vector2(across, 0)
            var hem := Vector2(across * 0.07, 0)
            _strip(top, Vector2.ZERO, wide, _lit(cloth, a, side), _lit(cloth, b, side))
            for edge: Vector2 in [Vector2.ZERO, wide - hem]:
                _strip(top, edge, hem, _lit(RealmUi.GOLD_FILL, a, side), _lit(RealmUi.GOLD_FILL, b, side))
        var foot := _hang(left, across, drop, 1.0, side)
        var tail := across * 0.55
        for half: int in [0, 1]:
            var outer := foot + Vector2(across * half, 0)
            var point := foot + Vector2(across * (0.07 if half == 0 else 0.93), tail)
            _front.draw_colored_polygon(PackedVector2Array([outer, foot + Vector2(across * 0.5, 0), point]), _lit(cloth, 1.0, side))
            _front.draw_line(foot + Vector2(across * 0.5, 0), point, RealmUi.GOLD_FILL, 2.0 * _unit, true)

func _strip(ends: PackedVector2Array, shift: Vector2, wide: Vector2, above: Color, below: Color) -> void:
    _front.draw_polygon(PackedVector2Array([ends[0] + shift, ends[0] + shift + wide, ends[1] + shift + wide, ends[1] + shift]),
        PackedColorArray([above, above, below, below]))

## The cloth in the light of its folds.
func _lit(color: Color, share: float, side: int) -> Color:
    return color.darkened(0.24 - 0.24 * sin(share * 8.0 - elapsed * 2.6 + side * 1.6))

func _hang(left: float, across: float, drop: float, share: float, side: int) -> Vector2:
    return Vector2(left + sin(share * 5.0 - elapsed * 2.4 + side) * across * 0.09 * share, drop * share)

func _draw_title() -> void:
    var begin := CLASH + 0.5 if kind == Kind.STEEL else MELD + 0.5
    var come := _at(begin, begin + 0.4)
    if come <= 0.0:
        return
    var font := RavenTheme.display_font()
    var room := size.x - UiStyle.safe_insets.x - UiStyle.safe_insets.z - 40.0 * _unit
    var points := int(maxf(54.0 * _unit, minf(size.x, size.y) * 0.095))
    var width := font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
    if width > room:
        points = int(points * room / width)
        width = font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
    var at := Vector2(size.x * 0.5, size.y * (0.8 if _wide() else 0.74))
    # Steel strikes the words into place; the Crown lets them rise.
    var scaled := lerpf(1.7, 1.0, _land(come)) if kind == Kind.STEEL else 1.0
    var rise := 0.0 if kind == Kind.STEEL else 18.0 * _unit * (1.0 - _out(come))
    _front.draw_set_transform(at + Vector2(0, rise), 0.0, Vector2.ONE * scaled)
    var from := Vector2(-width / 2.0, 0)
    _front.draw_string_outline(font, from, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, points, int(10 * _unit), Color(RealmUi.PAGE, 0.75 * come))
    _front.draw_string(font, from, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(RealmUi.GOLD, come))
    _front.draw_set_transform(Vector2.ZERO)
    var later := _at(begin + 0.35, begin + 0.8)
    var body := RavenTheme.body_font(false)
    var small := int(maxf(20.0 * _unit, points * 0.36))
    var half := body.get_string_size(kingdom, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x / 2.0
    _front.draw_string(body, at + Vector2(-half, small * 1.6), kingdom, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(RealmUi.TEXT, later))
