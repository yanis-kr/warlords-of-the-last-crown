extends VBoxContainer
## Touch quantity control for troop transfers (#473): "N to move", a slider with -/+ buttons
## and 1 / Half / All presets. Drop-in for the SpinBox API the panels and tests use
## (value, min_value, max_value, value_changed), so engine contracts are untouched.

signal value_changed(value: float)

const TOUCH := 44.0

var min_value := 1.0
var max_value := 99.0:
    set(new_max):
        max_value = maxf(new_max, min_value)
        if slider != null:
            slider.max_value = max_value
            slider.editable = max_value > min_value
            _sync()
var prefix := ""  # accepted for SpinBox compatibility; the heading carries the label
var value := 1.0:
    set(new_value):
        var clamped := clampf(roundf(new_value), min_value, max_value)
        if clamped == value and slider != null and slider.value == clamped:
            return
        value = clamped
        _sync()
        value_changed.emit(value)

var slider: HSlider
var heading: Label
var minus: Button
var plus: Button
var preset_one: Button
var preset_half: Button
var preset_all: Button
var _controls: Array[Control] = []
var idle := false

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
    slider.custom_minimum_size = Vector2(80, TOUCH)
    slider.accessibility_name = "Quantity to move"
    slider.value_changed.connect(func(new_value: float) -> void: value = new_value)
    row.add_child(slider)
    plus = _button(row, "+", "Move one more")
    minus.pressed.connect(func() -> void: value = value - 1.0)
    plus.pressed.connect(func() -> void: value = value + 1.0)
    var presets := HBoxContainer.new()
    _controls.append(presets)
    presets.add_theme_constant_override("separation", 6)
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
    button.focus_mode = Control.FOCUS_NONE
    parent.add_child(button)
    return button

func _sync() -> void:
    if slider == null:
        return
    slider.set_value_no_signal(value)
    heading.text = "Tap a troop stack first" if idle else "%d to move (of %d)" % [int(value), int(max_value)]
    minus.disabled = value <= min_value
    plus.disabled = value >= max_value

## Before a stack is chosen only a hint shows; the controls appear with the selection.
func set_idle(waiting: bool) -> void:
    idle = waiting
    for control in _controls:
        control.visible = not waiting
    _sync()
