class_name UiStyle
extends RefCounted

## Header glyphs, and the sizes of the canvas, the panels and a finger.

## Drawn header glyphs ("back" arrow and "close" cross) so no font has to supply them on the web build.
static var _glyphs: Dictionary = {}
static var _window_key: Array = []
static var _window_css := Vector2.ONE

static func glyph(kind: String) -> Texture2D:
    if _glyphs.has(kind):
        return _glyphs[kind]
    var size := 32
    var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
    var segments: Array = []
    if kind == "back":
        segments = [[Vector2(6, 16), Vector2(26, 16)], [Vector2(6, 16), Vector2(15, 7)], [Vector2(6, 16), Vector2(15, 25)]]
    elif kind == "previous":
        segments = [[Vector2(20, 6), Vector2(11, 16)], [Vector2(11, 16), Vector2(20, 26)]]
    elif kind == "next":
        segments = [[Vector2(12, 6), Vector2(21, 16)], [Vector2(21, 16), Vector2(12, 26)]]
    elif kind == "close":
        segments = [[Vector2(8, 8), Vector2(24, 24)], [Vector2(24, 8), Vector2(8, 24)]]
    elif kind == "change":
        segments = [[Vector2(9, 12), Vector2(16, 5)], [Vector2(16, 5), Vector2(23, 12)], [Vector2(9, 20), Vector2(16, 27)], [Vector2(16, 27), Vector2(23, 20)]]
    elif kind == "info":
        segments = [[Vector2(16, 15), Vector2(16, 23)], [Vector2(16, 9), Vector2(16, 9.5)]]
        for step in 24:
            segments.append([Vector2(16, 16) + Vector2.from_angle(step * TAU / 24.0) * 13.0, Vector2(16, 16) + Vector2.from_angle((step + 1) * TAU / 24.0) * 13.0])
    for y in size:
        for x in size:
            var nearest := 99.0
            for segment: Array in segments:
                var point := Vector2(x + 0.5, y + 0.5)
                var closest := Geometry2D.get_closest_point_to_segment(point, segment[0], segment[1])
                nearest = minf(nearest, point.distance_to(closest))
            var alpha := clampf(1.6 + 0.5 - nearest, 0.0, 1.0)
            if alpha > 0.0:
                image.set_pixel(x, y, Color(0.94, 0.96, 0.99, alpha))
    var texture := ImageTexture.create_from_image(image)
    _glyphs[kind] = texture
    return texture

## The logical canvas (TAD v0.15 §2). Up to PHONE_WIDTH points the shorter side of the screen is 640 logical pixels, as on
## every iPhone. A larger screen keeps that scale, so controls keep their size and the extra room shows more of the game.
const CANVAS_BASE := Vector2(640, 480)
const PHONE_WIDTH := 480.0

static func canvas_size(css: Vector2) -> Vector2i:
    if minf(css.x, css.y) <= PHONE_WIDTH:
        return Vector2i(CANVAS_BASE)
    return Vector2i((css * CANVAS_BASE.x / PHONE_WIDTH).round())

## Full-screen panels are as wide as this at most and stand in the middle of a larger screen.
## A narrow window, such as a phone or a split view, is filled from top to bottom.
const PANEL_SIZE := Vector2(860, 1440)

static func panel_margin(screen: Vector2, smallest: float) -> Vector2:
    if screen.x <= PANEL_SIZE.x + smallest * 2.0:
        return Vector2.ONE * smallest
    return ((screen - PANEL_SIZE) * 0.5).floor().max(Vector2.ONE * smallest)

## The size of a window in points, the unit of every size in this interface: CSS pixels in a browser, Apple's points in the
## iOS app. A window reports device pixels, up to three for each point (#722).
static func window_points(window: Window) -> Vector2:
    if OS.has_feature("web"):
        # Asked once per frame and window size: a city refresh needs this dozens of times.
        var key := [Engine.get_process_frames(), window.size]
        if key != _window_key:
            _window_key = key
            _window_css = Vector2(float(JavaScriptBridge.eval("window.innerWidth")), float(JavaScriptBridge.eval("window.innerHeight")))
        return _window_css
    if OS.has_feature("ios"):
        return to_points(window.size, DisplayServer.screen_get_scale(window.current_screen))
    return Vector2(window.size)

static func to_points(pixels: Vector2, pixels_per_point: float) -> Vector2:
    return pixels / maxf(pixels_per_point, 1.0)

## Points per logical pixel (the smaller axis ratio, because the canvas keeps its aspect).
static func scale_of(points: Vector2, view: Vector2) -> float:
    return maxf(minf(points.y / maxf(view.y, 1.0), points.x / maxf(view.x, 1.0)), 0.01)

## The same for the running canvas.
static func canvas_scale(node: Node) -> float:
    var window := node.get_window()
    while window != null and window.is_embedded() and window.get_parent() != null:
        window = window.get_parent().get_window()  # a dialog is drawn on the game's canvas; its own size says nothing
    if window == null:
        return 1.0
    return scale_of(window_points(window), window.get_visible_rect().size)

## Logical pixels at the left, top, right and bottom edge that belong to the device: the Dynamic Island, rounded corners
## and the home indicator of the iOS app. Set by main.gd. Zero in a browser, whose page keeps clear of them itself.
static var safe_insets := Vector4.ZERO

static func insets_of(screen: Vector2, safe: Rect2, logical_per_pixel: float) -> Vector4:
    if not safe.has_area():
        return Vector4.ZERO  # not known yet
    return (Vector4(safe.position.x, safe.position.y, screen.x - safe.end.x, screen.y - safe.end.y).max(Vector4.ZERO) * logical_per_pixel).ceil()

## The logical size a screen can use.
static func room(node: Node) -> Vector2:
    return node.get_viewport().get_visible_rect().size - Vector2(safe_insets.x + safe_insets.z, safe_insets.y + safe_insets.w)

## Stretches a background over the edges that the game itself keeps clear of.
static func cover_window(control: Control, to_the_bottom := true) -> void:
    control.offset_left = -safe_insets.x
    control.offset_top = -safe_insets.y
    control.offset_right = safe_insets.z
    control.offset_bottom = safe_insets.w if to_the_bottom else 0.0

## Logical height of a 44 CSS px touch target on this phone.
static func touch_px(node: Node) -> float:
    return clampf(ceilf(44.0 / canvas_scale(node)), 44.0, 96.0)  # capped like the map HUD so an extreme stretch cannot swallow the screen

## Keeps a control at least `base` logical px tall and at least 44 CSS px, following window size changes.
static func keep_touch_height(control: Control, base: float = 44.0, with_width := false) -> void:
    # Capture the instance id, not the node: a freed control must not leave a dead capture in a queued or connected call.
    var id := control.get_instance_id()
    var apply := func() -> void:
        var target := instance_from_id(id) as Control
        if target != null and target.is_inside_tree():
            target.custom_minimum_size.y = maxf(base, touch_px(target))
            if with_width:
                target.custom_minimum_size.x = maxf(target.custom_minimum_size.x, touch_px(target))
    control.tree_entered.connect(func() -> void:
        var target := instance_from_id(id) as Control
        if target == null:
            return
        var window := target.get_window()
        if window != null and not window.size_changed.is_connected(apply):
            window.size_changed.connect(apply)
        apply.call_deferred())
    control.tree_exiting.connect(func() -> void:
        var target := instance_from_id(id) as Control
        if target == null:
            return
        var window := target.get_window()
        if window != null and window.size_changed.is_connected(apply):
            window.size_changed.disconnect(apply))
    if control.is_inside_tree():
        apply.call_deferred()

## Gold-ringed round thumb with a navy centre, a navy track and a gold filled portion (approved Move troops mockup).
static func style_slider(slider: HSlider) -> void:
    var thumb := _thumb_texture(Color("e9c46a"), Color("14233a"), 30)
    var dim := _thumb_texture(Color("6d6a58"), Color("14233a"), 30)
    slider.add_theme_icon_override("grabber", thumb)
    slider.add_theme_icon_override("grabber_highlight", thumb)
    slider.add_theme_icon_override("grabber_disabled", dim)
    var track := StyleBoxFlat.new()
    track.bg_color = Color("0b1422")
    track.border_color = Color("3f5876")
    track.set_border_width_all(1)
    track.set_corner_radius_all(6)
    track.content_margin_top = 6
    track.content_margin_bottom = 6
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("c9a24a")
    fill.set_corner_radius_all(6)
    fill.content_margin_top = 6
    fill.content_margin_bottom = 6
    slider.add_theme_stylebox_override("slider", track)
    slider.add_theme_stylebox_override("grabber_area", fill)
    slider.add_theme_stylebox_override("grabber_area_highlight", fill)

static func _thumb_texture(ring: Color, centre: Color, diameter: int) -> ImageTexture:
    var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
    var middle := (diameter - 1) / 2.0
    for y in diameter:
        for x in diameter:
            var distance := Vector2(x, y).distance_to(Vector2(middle, middle))
            if distance <= middle - 0.5:
                image.set_pixel(x, y, ring if distance > middle - 5.0 else centre)
    return ImageTexture.create_from_image(image)
