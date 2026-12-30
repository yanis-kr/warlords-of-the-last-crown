extends Control

## A window that has to be closed before the game goes on (TAD v0.15 section 9.4): only it gets taps, keys and focus.
## Put the visible part into `frame`, add this node beside the screens it covers and call show() or hide(); showing it
## blocks the game, however it happens. `spared` are controls outside it that keep working, such as the lesson's card.

## The player left by Escape or by a tap outside the frame.
signal dismissed

const Z := 15

var frame: Control
var first_focus: Control
var spared: Array[Control] = []
var closes_outside := true  # false for a question that needs a decision
var can_leave := true  # false while the game itself is busy, such as in a rival's turn
var _down := {}  # every finger, and the mouse as -1, that went down since the window opened
var _leaving := false
static var _open: Array[Control] = []  # the windows on screen, the last one in front
static var _resting := {}  # control -> its own focus behavior
var _return_focus: Control
var _focus_shown := false

## The window in front, which alone can be used now; null when the game is free.
static func front() -> Control:
    return null if _open.is_empty() else _open.back()

func _init() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = Z
    var shade := ColorRect.new()
    shade.name = "Shade"
    shade.color = Color(0.03, 0.02, 0.02, 0.6)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
    # In the lesson the window ends above the card, and so does its shade.
    resized.connect(func() -> void: UiStyle.cover_window(shade, offset_bottom >= 0.0))
    hide()
    visibility_changed.connect(_visibility_changed)
    tree_exiting.connect(func() -> void:
        _open.erase(self)
        _rest())

func _visibility_changed() -> void:
    if is_visible_in_tree() == _open.has(self):
        return
    _down.clear()
    _leaving = false
    if is_visible_in_tree():
        move_to_front()  # the control in front gets the taps
        _return_focus = get_viewport().gui_get_focus_owner()
        _focus_shown = _return_focus != null and _return_focus.has_focus(true)
        _open.append(self)
        _rest()
        if first_focus != null:
            first_focus.grab_focus(not _focus_shown)
        elif _return_focus != null:
            _return_focus.release_focus()  # nothing behind the window answers a key
        return
    var holder := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
    _open.erase(self)
    _rest()
    for other: Control in _open:  # opened from this one: it gives the focus back to where this one got it from
        if is_instance_valid(other._return_focus) and is_ancestor_of(other._return_focus):
            other._return_focus = _return_focus
    if holder != null and not is_ancestor_of(holder):
        return  # what opened next has it already
    if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
        _return_focus.grab_focus(not _focus_shown)
    elif holder != null:
        holder.release_focus()

## Everything beside the window in front can no longer be reached with Tab or the arrow keys.
static func _rest() -> void:
    for control: Variant in _resting:
        if is_instance_valid(control):
            control.focus_behavior_recursive = _resting[control]
    _resting.clear()
    if _open.is_empty():
        return
    var front: Control = _open.back()
    for other: Node in front.get_parent().get_children():
        if other is Control and other != front:
            _resting[other] = other.focus_behavior_recursive
            other.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
    for control: Control in front.spared:
        if not _resting.has(control):
            _resting[control] = control.focus_behavior_recursive
        control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED

## A tap outside ends the window only when the last finger is up, so nothing of that gesture reaches the game.
func _input(event: InputEvent) -> void:
    if not is_visible_in_tree():
        return
    var pointer := -2
    if event is InputEventScreenTouch:
        pointer = event.index
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
        pointer = -1
    if pointer == -2:
        return
    if event.pressed:
        _down[pointer] = true
        return
    _down.erase(pointer)
    if _leaving and _down.is_empty():
        dismiss.call_deferred()

func _gui_input(event: InputEvent) -> void:  # only what the frame did not get
    var pressed: bool = (event is InputEventScreenTouch or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT) \
        and event.pressed
    if pressed and closes_outside and not _down.is_empty():
        _leaving = true
    accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
    if not is_visible_in_tree():
        return
    if event.is_action_pressed("ui_cancel"):
        dismiss()
    get_viewport().set_input_as_handled()

## The page behind an open window was built again: the focus goes back to the same control of the new page.
func return_focus_to(control: Control) -> void:
    _return_focus = control

func return_focus() -> Control:
    return _return_focus if is_visible_in_tree() and is_instance_valid(_return_focus) else null

func dismiss() -> void:
    if can_leave and is_visible_in_tree():
        hide()
        dismissed.emit()
