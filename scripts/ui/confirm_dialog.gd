extends Control

## One question over whatever is on screen, with a named action and a way out. Used where going on would lose progress.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

var heading: Label
var message: Label
var confirm_button: Button
var cancel_button: Button
var _panel: PanelContainer
var _column: VBoxContainer
var css_unit := Callable()  # canvas px per CSS px, from the scene that owns this dialog
var _action := Callable()

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color(0.03, 0.02, 0.02, 0.72)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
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
    confirm_button = Button.new()
    confirm_button.name = "ConfirmAction"
    confirm_button.pressed.connect(_confirm)
    _column.add_child(confirm_button)
    cancel_button = Button.new()
    cancel_button.name = "CancelAction"
    cancel_button.pressed.connect(hide)
    _column.add_child(cancel_button)
    hide()

func ask(title: String, body: String, confirm_text: String, cancel_text: String, action: Callable) -> void:
    _action = action
    heading.text = title
    message.text = body
    confirm_button.text = confirm_text
    cancel_button.text = cancel_text
    var unit: float = css_unit.call() if css_unit.is_valid() else clampf(1.0 / UiStyle.canvas_scale(self), 0.5, 2.0)
    var style: StyleBoxTexture = RavenTheme.panel_style("parchment").duplicate()
    style.set_content_margin_all(24.0 * unit)
    _panel.add_theme_stylebox_override("panel", style)
    _panel.custom_minimum_size.x = minf(340.0 * unit, get_viewport_rect().size.x - 24.0 * unit)
    _column.add_theme_constant_override("separation", int(12 * unit))
    RavenTheme.title_label(heading, int(26 * unit))
    heading.add_theme_color_override("font_color", RavenTheme.INK)
    message.add_theme_font_size_override("font_size", int(16 * unit))
    RavenTheme.apply_brass_button(confirm_button, int(18 * unit))
    RavenTheme.apply_wood_button(cancel_button, int(18 * unit))
    for button: Button in [confirm_button, cancel_button]:
        button.custom_minimum_size.y = 52.0 * unit
    show()
    cancel_button.grab_focus()

func _confirm() -> void:
    hide()
    var action := _action
    _action = Callable()
    if action.is_valid():
        action.call()
