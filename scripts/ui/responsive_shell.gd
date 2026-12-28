extends MarginContainer

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

## A full available-area screen with a fixed heading and action row. Content in
## the middle may scroll without moving the primary actions off screen.
var heading: Label
var content: ScrollContainer
var actions: HBoxContainer
var column: VBoxContainer
var touch_actions: Array[Control] = []
var page: PanelContainer
var back_button: Button
var close_button: Button

func _ready() -> void:
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    page = PanelContainer.new()
    add_child(page)
    var inset := MarginContainer.new()
    for side: String in ["left", "top", "right", "bottom"]:
        inset.add_theme_constant_override("margin_" + side, 12)
    page.add_child(inset)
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

## Approved mockup header: back arrow, centred gold title, close cross. Both buttons call `leave`.
func use_mockup_header(leave: Callable) -> void:
    var row := HBoxContainer.new()
    column.add_child(row)
    column.move_child(row, heading.get_index())
    back_button = _header_button("back", "Back", leave)
    row.add_child(back_button)
    heading.reparent(row)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.clip_text = true
    heading.add_theme_color_override("font_color", RealmUi.GOLD)
    close_button = _header_button("close", "Close", leave)
    row.add_child(close_button)

func _header_button(kind: String, accessible: String, action: Callable) -> Button:
    var button := Button.new()
    button.icon = UiStyle.glyph(kind)
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.accessibility_name = accessible
    button.tooltip_text = accessible
    button.custom_minimum_size = Vector2(56, 44)
    UiStyle.keep_touch_height(button, 44.0, true)
    RealmUi.style_button(button, false, 16)
    button.pressed.connect(action)
    track_action(button)
    return button

## The night-blue look of the management screens (#837), for the page, the title and the two header buttons. Call it after
## use_mockup_header; the screen styles its own content with RealmUi.
func use_realm_style() -> void:
    page.add_theme_stylebox_override("panel", RealmUi.page_style())
    RealmUi.style_title(heading, 40)
    heading.add_theme_color_override("font_color", RealmUi.GOLD)
    for button: Button in [back_button, close_button]:
        if button != null:
            RealmUi.style_button(button)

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
    var scale := UiStyle.scale_of(UiStyle.window_points(get_window()), get_viewport_rect().size)
    var height := maxf(44.0, ceilf(44.0 / scale))
    for control: Control in touch_actions:
        if not is_instance_valid(control):
            continue
        control.custom_minimum_size.y = height
