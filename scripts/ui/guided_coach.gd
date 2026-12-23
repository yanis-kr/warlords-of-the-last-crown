extends Control
## Visual coaching for the Guided Lesson: dims the screen around the current target,
## rings it and bobs an arrow toward it. It never consumes input; the production
## controls and the board stay the only way to act, so this follows camera, zoom and
## safe-area changes simply by asking for the target rectangle every frame.

const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")

var target_provider := Callable()
var _target := Rect2()
var _time := 0.0
var tap_seconds := 0.45
var _tap: Tween
var _press := 0.0  # how far the shown tap is, 0 to 1
var from_below := false
var top_inset := 0.0
var bottom_inset := 0.0  # the coach card sits at the bottom edge and is never dimmed

func _init() -> void:
    name = "GuidedCoach"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    z_index = 20
    hide()

func start(provider: Callable) -> void:
    cancel_tap()
    target_provider = provider
    _target = Rect2()
    show()
    set_process(true)

## Shows a tap on the target, then runs the action. With reduced motion the action runs at once.
func tap(action: Callable) -> void:
    cancel_tap()
    if ReducedMotion.enabled() or tap_seconds <= 0.0:
        action.call()
        return
    _tap = create_tween()
    _tap.tween_property(self, "_press", 1.0, tap_seconds).from(0.0)
    _tap.tween_callback(func() -> void:
        cancel_tap()
        action.call())

func tapping() -> bool:
    return _tap != null

func cancel_tap() -> void:
    if _tap != null:
        _tap.kill()
    _tap = null
    _press = 0.0

func stop() -> void:
    cancel_tap()
    target_provider = Callable()
    _target = Rect2()
    hide()
    set_process(false)

func current_target() -> Rect2:
    return _target

func _process(delta: float) -> void:
    _time += delta
    _target = target_provider.call() if target_provider.is_valid() else Rect2()
    queue_redraw()

func _draw() -> void:
    if not _target.has_area():
        return
    var area := Rect2(Vector2.ZERO, size)
    var hole := _target.grow(6.0).intersection(area)
    var dim := Color(0.02, 0.05, 0.09, 0.35)
    var top := clampf(top_inset, 0.0, hole.position.y)
    draw_rect(Rect2(0, top, size.x, hole.position.y - top), dim)
    var floor_y := maxf(hole.end.y, size.y - bottom_inset)
    draw_rect(Rect2(0, hole.end.y, size.x, floor_y - hole.end.y), dim)
    draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dim)
    draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dim)
    var pulse := 0.5 + 0.5 * sin(_time * 5.0)
    draw_rect(hole.grow(pulse * 3.0), Color(1.0, 0.82, 0.38, 0.6 + 0.4 * pulse), false, 3.0)
    if _press > 0.0:  # a fingertip: a ring closes on the target, then spreads
        var reach := minf(minf(hole.size.x, hole.size.y) * 0.5, 40.0)
        var spread := absf(_press * 2.0 - 1.0)
        draw_circle(hole.get_center(), reach * 0.45, Color(1.0, 0.95, 0.8, 0.75))
        draw_arc(hole.get_center(), reach * (0.45 + 0.75 * spread), 0.0, TAU, 40, Color(1.0, 0.95, 0.8, 1.0 - 0.6 * spread), 4.0, true)
    # The arrow sits above the target (below it when the target hugs the top edge) and bobs toward it.
    var above := hole.position.y > 70.0 and not from_below
    var dir := 1.0 if above else -1.0
    var tip := Vector2(hole.get_center().x, (hole.position.y - 4.0 if above else hole.end.y + 4.0) - dir * (4.0 + 6.0 * pulse))
    var points := PackedVector2Array([tip, tip + Vector2(-12, -18 * dir), tip + Vector2(-5, -18 * dir),
        tip + Vector2(-5, -38 * dir), tip + Vector2(5, -38 * dir), tip + Vector2(5, -18 * dir),
        tip + Vector2(12, -18 * dir)])
    draw_colored_polygon(points, Color("ffd166"))
    draw_polyline(points + PackedVector2Array([points[0]]), Color("3a2a10"), 1.5, true)
