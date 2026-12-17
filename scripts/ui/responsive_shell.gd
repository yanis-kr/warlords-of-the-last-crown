extends MarginContainer

## A full available-area screen with a fixed heading and action row. Content in
## the middle may scroll without moving the primary actions off screen.
var heading: Label
var content: ScrollContainer
var actions: HBoxContainer
var column: VBoxContainer
var touch_actions: Array[Control] = []

func _ready() -> void:
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    var panel := PanelContainer.new()
    add_child(panel)
    var inset := MarginContainer.new()
    for side: String in ["left", "top", "right", "bottom"]:
        inset.add_theme_constant_override("margin_" + side, 12)
    panel.add_child(inset)
    column = VBoxContainer.new()
    column.add_theme_constant_override("separation", 8)
    inset.add_child(column)
    heading = Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 24)
    column.add_child(heading)
    content = ScrollContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(content)
    actions = HBoxContainer.new()
    column.add_child(actions)
    get_window().size_changed.connect(_resize_actions)

func add_action(button: Button) -> void:
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(button)
    track_action(button)

func add_header(control: Control) -> void:
    column.add_child(control)
    column.move_child(control, content.get_index())

func add_footer(control: Control) -> void:
    column.add_child(control)
    column.move_child(control, actions.get_index())

func track_action(button: Button) -> void:
    track_touch(button)

func track_touch(control: Control) -> void:
    touch_actions.append(control)
    _resize_actions()

func untrack_touch(control: Control) -> void:
    touch_actions.erase(control)

func _resize_actions() -> void:
    # Godot's web window size can be in device pixels. The iframe's innerHeight
    # is in CSS pixels, including when the enclosing page applies safe insets.
    var window_height := float(get_window().size.y)
    if OS.has_feature("web"):
        window_height = float(JavaScriptBridge.eval("window.innerHeight"))
    var height := maxf(44.0, ceilf(44.0 * get_viewport_rect().size.y / maxf(window_height, 1.0)))
    for control: Control in touch_actions:
        if not is_instance_valid(control):
            continue
        control.custom_minimum_size.y = height
