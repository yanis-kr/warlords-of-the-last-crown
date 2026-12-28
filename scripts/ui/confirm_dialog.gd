extends Control

## One question over whatever is on screen, with a named action and a way out. Used where going on would lose progress.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

var heading: Label
var message: Label
var confirm_button: Button
var cancel_button: Button
var choices: GridContainer  # the answers of choose()
var _panel: PanelContainer
var _column: VBoxContainer
var css_unit := Callable()  # canvas px per CSS px, from the scene that owns this dialog
var _action := Callable()
var _return_focus: Control
var _focus_shown := false
var _busy := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color(0.03, 0.02, 0.02, 0.72)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
    resized.connect(func() -> void: UiStyle.cover_window(shade))
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(center)
    _panel = PanelContainer.new()
    _panel.add_theme_stylebox_override("panel", RavenTheme.panel_style("parchment"))
    center.add_child(_panel)
    _column = VBoxContainer.new()
    _panel.add_child(_column)
    heading = Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _column.add_child(heading)
    message = Label.new()
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.add_theme_color_override("font_color", RavenTheme.INK)
    _column.add_child(message)
    choices = GridContainer.new()
    choices.name = "Choices"
    _column.add_child(choices)
    confirm_button = Button.new()
    confirm_button.name = "ConfirmAction"
    confirm_button.pressed.connect(_confirm)
    _column.add_child(confirm_button)
    cancel_button = Button.new()
    cancel_button.name = "CancelAction"
    cancel_button.pressed.connect(cancel)
    _column.add_child(cancel_button)
    hide()

## Tab and the arrows stay between the answers; everything behind the question is out of reach.
func _ring(buttons: Array[Button]) -> void:
    for index in buttons.size():
        var next: NodePath = buttons[index].get_path_to(buttons[(index + 1) % buttons.size()])
        var previous: NodePath = buttons[index].get_path_to(buttons[index - 1])
        for side: String in ["focus_next", "focus_neighbor_bottom", "focus_neighbor_right"]:
            buttons[index].set(side, next)
        for side: String in ["focus_previous", "focus_neighbor_top", "focus_neighbor_left"]:
            buttons[index].set(side, previous)

func ask(title: String, body: String, confirm_text: String, cancel_text: String, action: Callable) -> void:
    _clear_choices()
    confirm_button.show()
    _ring([confirm_button, cancel_button])
    _action = action
    confirm_button.text = confirm_text
    _open(title, body, cancel_text, [confirm_button])

## One question with several answers. Each is {"name": node name, "text": label, "action": what it does}.
func choose(title: String, body: String, answers: Array[Dictionary], cancel_text: String) -> void:
    _clear_choices()
    confirm_button.hide()
    _action = Callable()
    var buttons: Array[Button] = []
    for answer: Dictionary in answers:
        var button := Button.new()
        button.name = answer.name
        button.text = answer.text
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a small phone has no room for one line
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(func() -> void:
            _action = answer.action
            _confirm())
        choices.add_child(button)
        buttons.append(button)
    _ring(buttons + ([cancel_button] as Array[Button]))
    _open(title, body, cancel_text, buttons)

func _clear_choices() -> void:
    for child in choices.get_children():
        choices.remove_child(child)
        child.queue_free()

## What can be pressed now, in reading order.
func buttons() -> Array[Button]:
    var shown: Array[Button] = []
    shown.assign(choices.get_children() + [confirm_button, cancel_button])
    return shown.filter(func(button: Button) -> bool: return button.visible)

## Blocks the screen without an answer until done().
func wait(title: String) -> void:
    _clear_choices()
    confirm_button.hide()
    _action = Callable()
    _open(title, "", "", [])
    cancel_button.hide()
    _busy = true

func done() -> void:
    _busy = false
    _close()

func _open(title: String, body: String, cancel_text: String, answers: Array[Button]) -> void:
    heading.text = title
    message.text = body
    message.visible = not body.is_empty()
    cancel_button.text = cancel_text
    cancel_button.show()
    var unit: float = css_unit.call() if css_unit.is_valid() else clampf(1.0 / UiStyle.canvas_scale(self), 0.5, 2.0)
    var style: StyleBox = RavenTheme.panel_style("parchment").duplicate()
    style.set_content_margin_all(24.0 * unit)
    _panel.add_theme_stylebox_override("panel", style)
    # A phone on its side has no height for a list of answers.
    var room := UiStyle.room(self)
    choices.columns = 2 if answers.size() > 2 and room.y < 480.0 * unit and room.x >= 560.0 * unit else 1
    choices.visible = choices.get_child_count() > 0
    choices.add_theme_constant_override("h_separation", int(10 * unit))
    choices.add_theme_constant_override("v_separation", int(10 * unit))
    _panel.custom_minimum_size.x = minf((340.0 if choices.columns == 1 else 540.0) * unit, room.x - 24.0 * unit)
    _column.add_theme_constant_override("separation", int(12 * unit))
    RavenTheme.title_label(heading, int(26 * unit))
    heading.add_theme_color_override("font_color", RavenTheme.INK)
    message.add_theme_font_size_override("font_size", int(16 * unit))
    # The answer that loses nothing is the prominent one.
    for button in answers:
        RavenTheme.apply_wood_button(button, int((18 if button == confirm_button else 16) * unit))
    RavenTheme.apply_brass_button(cancel_button, int(18 * unit))
    for button: Button in answers + [cancel_button]:
        button.custom_minimum_size.y = 52.0 * unit
    _return_focus = get_viewport().gui_get_focus_owner()
    _focus_shown = _return_focus != null and _return_focus.has_focus(true)
    show()
    cancel_button.grab_focus(not _focus_shown)

## While waiting there is no answer to hold the focus, so no key may reach what is behind.
func _input(_event: InputEvent) -> void:
    if _busy:
        get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        cancel()

func cancel() -> void:
    if not _busy:
        _close()

func _close() -> void:
    hide()
    if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
        _return_focus.grab_focus(not _focus_shown)

func _confirm() -> void:
    _close()
    var action := _action
    _action = Callable()
    if action.is_valid():
        action.call()
