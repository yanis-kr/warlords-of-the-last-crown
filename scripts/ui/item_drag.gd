extends Node

## Picking an item up and putting it on a target, by finger or mouse (#556). A finger must rest on the item first, so a
## swipe that starts on an item still scrolls the screen; a mouse picks up as soon as it moves. Presentation only: the
## owner supplies the sources and targets and decides what a drop does.
const UiStyle = preload("res://scripts/ui/ui_style.gd")

const HOLD := 0.3
## The most one frame adds to the rest: a single slow frame must not turn a swipe into a drag (#815).
const LONGEST_FRAME := 0.15
## Movement that still counts as resting, and the zone at the top and bottom that scrolls, as shares of a 44 pt target.
const SLACK := 0.25
const EDGE := 1.0
const SCROLL_SPEED := 900.0

## The item left its place, or came to rest without a target.
signal picked_up(item: Dictionary)
signal released(item: Dictionary)
signal dropped(item: Dictionary, target: Dictionary)

## () -> Array of {control: BaseButton, item: Dictionary, art: Texture2D}
var sources: Callable
## (item) -> Array of {control: Control, ...}; the rest of the dictionary is handed back in `dropped`.
var targets: Callable
## () -> bool: an open question covers the items.
var blocked: Callable
var scroll: ScrollContainer
## A screen that never scrolls: a finger lifts an item as soon as it moves, without resting first.
var at_once := false

var _source: Dictionary = {}
var _touch := false
## The browser numbers fingers as it likes, so the first one is not always 0.
var _finger := -1
var _start := Vector2.ZERO
var _at := Vector2.ZERO
var _rested_for := 0  # ms
var _seen_at := 0
var _lifted := false
var _moved := false
## An item lifted at the edge must not start the scrolling by itself: the finger has to leave the edge first.
var _edge_ready := false
var _ghost: TextureRect
var _frame: Panel

func _ready() -> void:
    _ghost = TextureRect.new()
    _ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _frame = Panel.new()
    var outline := StyleBoxFlat.new()
    outline.bg_color = Color(1.0, 0.81, 0.3, 0.25)
    outline.border_color = Color("ffcf4d")
    outline.set_border_width_all(6)
    outline.set_corner_radius_all(6)
    _frame.add_theme_stylebox_override("panel", outline)
    for overlay: Control in [_frame, _ghost]:
        overlay.top_level = true
        overlay.z_index = 100
        overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
        overlay.hide()
        add_child(overlay)
    set_process(false)

## Where the finger or pointer was last.
func at() -> Vector2:
    return _at

func is_carrying() -> bool:
    return _lifted

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        cancel()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and _source.is_empty():
            _finger = event.index
            _press(event.position, true)
        elif event.pressed:
            cancel()  # a second finger never moves an item
        elif _touch and event.index == _finger:
            if event.canceled:
                cancel()
            else:
                _at = event.position
                _release()
    elif event is InputEventScreenDrag and _touch and event.index == _finger:
        _move(event.position)
    elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
        if _lifted and event is InputEventMouseMotion:
            get_viewport().set_input_as_handled()  # the same finger again; the screen must not scroll under the item
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and _source.is_empty():
            _press(event.position, false)
        elif not event.pressed and not _touch:
            _at = event.position
            _release()
    elif event is InputEventMouseMotion and not _touch:
        _move(event.position)

func _press(position: Vector2, touch: bool) -> void:
    if not sources.is_valid() or (blocked.is_valid() and blocked.call()) or (scroll != null and not scroll.get_global_rect().has_point(position)):
        return
    for candidate: Dictionary in sources.call():
        var control: Control = candidate.control
        if control.is_visible_in_tree() and control.get_global_rect().has_point(position):
            _source = candidate
            _touch = touch
            _start = position
            _at = position
            _rested_for = 0
            _seen_at = Time.get_ticks_msec()
            _moved = false
            _edge_ready = false
            set_process(true)
            return

func _move(position: Vector2) -> void:
    if _source.is_empty():
        return
    _at = position
    _moved = _moved or position.distance_to(_start) > UiStyle.touch_px(_ghost) * SLACK
    if not _lifted:
        if not _moved:
            return
        if _touch and not at_once:
            _forget()  # a swipe: leave it to the scrolling screen
            return
        _lift()
    get_viewport().set_input_as_handled()
    _show_position()

func _process(delta: float) -> void:
    if _source.is_empty():
        set_process(false)
        return
    if not is_instance_valid(_source.control) or not _source.control.is_visible_in_tree():
        cancel()
        return
    if not _lifted:
        if _touch and _rested():
            _lift()
        return
    if scroll != null:
        var view := scroll.get_global_rect()
        var edge := UiStyle.touch_px(_ghost) * EDGE
        var up: bool = _at.y < view.position.y + edge
        var down: bool = _at.y > view.end.y - edge
        if not up and not down:
            _edge_ready = true
        elif _edge_ready and _target().is_empty():  # a place under the finger must not slide away
            scroll.scroll_vertical += ceili(SCROLL_SPEED * delta) * (-1 if up else 1)
    _show_position()

## By the clock, because the engine's own frame times fall behind when the phone is slow. Called once a frame.
func _rested() -> bool:
    var now := Time.get_ticks_msec()
    _rested_for += mini(now - _seen_at, int(LONGEST_FRAME * 1000.0))
    _seen_at = now
    return _rested_for >= HOLD * 1000.0

func _lift() -> void:
    _lifted = true
    # Disabling ends the press the button has already seen, so letting go never counts as a tap on it.
    _source.control.disabled = true
    _source.control.modulate.a = 0.45
    _ghost.texture = _source.art
    _ghost.size = _source.control.size * 1.25
    _ghost.show()
    picked_up.emit(_source.item)
    _show_position()

func _show_position() -> void:
    # Above the finger, where it can be seen; the finger itself decides the target.
    _ghost.global_position = _at - Vector2(_ghost.size.x / 2.0, _ghost.size.y * (0.9 if _touch else 0.5))
    var target := _target()
    _frame.visible = not target.is_empty()
    if not target.is_empty():
        var rect: Rect2 = target.control.get_global_rect().grow(4.0)
        _frame.global_position = rect.position
        _frame.size = rect.size

func _target() -> Dictionary:
    if scroll != null and not scroll.get_global_rect().has_point(_at):
        return {}  # what lies under the fixed bars cannot be seen
    for target: Dictionary in targets.call(_source.item):
        var control: Control = target.control
        if control.is_visible_in_tree() and control.get_global_rect().has_point(_at):
            return target
    return {}

func _release() -> void:
    if not _lifted:
        _forget()
        return
    var item: Dictionary = _source.item
    var control: BaseButton = _source.control
    var target := _target()
    _forget()
    if not _moved:
        control.pressed.emit()  # a slow tap is still a tap
        return
    released.emit(item)
    if not target.is_empty():
        dropped.emit(item, target)

func cancel() -> void:
    if _source.is_empty():
        return
    var item: Dictionary = _source.item
    var carried := _lifted
    _forget()
    if carried:
        released.emit(item)

func _forget() -> void:
    if _lifted and is_instance_valid(_source.control):
        _source.control.modulate.a = 1.0
        _source.control.set_deferred("disabled", false)  # after this release has passed the button
    _source = {}
    _lifted = false
    _touch = false
    _ghost.hide()
    _frame.hide()
    set_process(false)
