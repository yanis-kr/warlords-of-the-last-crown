extends VBoxContainer
## Touch quantity control for troop transfers (#473): "N to move", a slider with -/+ buttons
## and 1 / Half / All presets. Drop-in for the SpinBox API the panels and tests use
## (value, min_value, max_value, value_changed), so engine contracts are untouched.

signal value_changed(value: float)

const TOUCH := 44.0

var min_value := 1.0:
    set(new_min):
        min_value = new_min
        if max_value < min_value:
            max_value = min_value
        if slider != null:
            slider.min_value = min_value
            value = value  # re-clamp through the setter
## Compact rows (one picker per troop line in exchange screens): minus, slider, plus and the number.
var compact := false:
    set(enabled):
        compact = enabled
        if heading != null:
            heading.visible = not enabled
            _presets.visible = not enabled and not idle
            value_label.visible = enabled
            slider.custom_minimum_size.x = 56 if enabled else 80
            _sync()
var max_value := 99.0:
    set(new_max):
        max_value = maxf(new_max, min_value)
        if slider != null:
            slider.max_value = max_value
            slider.editable = max_value > min_value
            _sync()
var sentence := "%d to move (of %d)"  # the heading: the chosen number and the most
var prefix := ""  # accepted for SpinBox compatibility; the heading carries the label
var value := 1.0:
    set(new_value):
        var clamped := clampf(roundf(new_value), min_value, max_value)
        if clamped == value and slider != null and slider.value == clamped:
            return
        value = clamped
        _sync()
        if not _silent:
            value_changed.emit(value)

var slider: HSlider
var heading: Label
var minus: Button
var plus: Button
var preset_one: Button
var preset_half: Button
var preset_all: Button
var _controls: Array[Control] = []
var _presets: HBoxContainer
var value_label: Label
var idle := false
var _silent := false
## SpinBox-compatible: a read-only picker shows the amount but cannot be changed.
var editable := true:
    set(enabled):
        editable = enabled
        for control: Control in [minus, plus, preset_one, preset_half, preset_all]:
            if control != null:
                control.disabled = not enabled
        if slider != null:
            slider.editable = enabled and max_value > min_value

func _init() -> void:
    name = "QuantityPicker"
    add_theme_constant_override("separation", 6)
    heading = Label.new()
    heading.name = "QuantityHeading"
    heading.add_theme_font_size_override("font_size", 16)
    heading.add_theme_color_override("font_color", Color("e9c46a"))
    add_child(heading)
    var row := HBoxContainer.new()
    _controls.append(row)
    row.add_theme_constant_override("separation", 6)
    add_child(row)
    minus = _button(row, "−", "Move one fewer")
    slider = HSlider.new()
    slider.name = "QuantitySlider"
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = 1.0
    slider.value = value
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.size_flags_vertical = Control.SIZE_FILL  # the track lines up with the - and + buttons, however tall they are
    slider.custom_minimum_size = Vector2(80, TOUCH)
    slider.accessibility_name = "Quantity to move"
    UiStyle.style_slider(slider)  # gold-ringed thumb and a gold fill, as in the approved Move troops mockup
    slider.value_changed.connect(func(new_value: float) -> void: value = new_value)
    row.add_child(slider)
    plus = _button(row, "+", "Move one more")
    value_label = Label.new()
    value_label.name = "QuantityValue"
    value_label.custom_minimum_size.x = 36
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    value_label.add_theme_color_override("font_color", Color("e9c46a"))
    value_label.visible = false
    row.add_child(value_label)
    minus.pressed.connect(func() -> void: value = value - 1.0)
    plus.pressed.connect(func() -> void: value = value + 1.0)
    var presets := HBoxContainer.new()
    _controls.append(presets)
    presets.add_theme_constant_override("separation", 6)
    _presets = presets
    add_child(presets)
    preset_one = _button(presets, "1", "Move one")
    preset_half = _button(presets, "Half", "Move half")
    preset_all = _button(presets, "All", "Move all")
    for button: Button in [preset_one, preset_half, preset_all]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preset_one.pressed.connect(func() -> void: value = 1.0)
    preset_half.pressed.connect(func() -> void: value = floorf(max_value / 2.0))
    preset_all.pressed.connect(func() -> void: value = max_value)
    _sync()

## Limit the picker to the units available in the selected source.
func set_available(count: int) -> void:
    max_value = maxf(float(count), min_value)
    if value > max_value:
        value = max_value

func _button(parent: Control, text: String, accessible: String) -> Button:
    var button := Button.new()
    button.text = text
    button.accessibility_name = accessible
    button.custom_minimum_size = Vector2(TOUCH, TOUCH)
    UiStyle.keep_touch_height(button, TOUCH, true)
    button.focus_mode = Control.FOCUS_NONE
    parent.add_child(button)
    return button

func _sync() -> void:
    if slider == null:
        return
    slider.set_value_no_signal(value)
    heading.text = "Tap a troop stack first" if idle else tr(sentence) % [int(value), int(max_value)]
    value_label.text = str(int(value))
    minus.disabled = not editable or value <= min_value
    plus.disabled = not editable or value >= max_value

## Before a stack is chosen only a hint shows; the controls appear with the selection.
func set_idle(waiting: bool) -> void:
    idle = waiting
    for control in _controls:
        control.visible = not waiting
    if not waiting:
        _presets.visible = not compact
    _sync()

## SpinBox-compatible: set the value without announcing a change.
func set_value_no_signal(new_value: float) -> void:
    _silent = true
    value = new_value
    _silent = false
