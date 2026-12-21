extends MarginContainer
## Presentation for the Guided Tutorial (#189, #470): a framed instruction card with the
## chapter progress, a plain-language prompt, the expected result and Show me / Restart / Exit.
## Holds no rules; main.gd binds it to GuidedTutorial.

signal continue_pressed
signal restart_pressed
signal exit_pressed

const FRAME_FILL := Color("1c2b3f")
const FRAME_EDGE := Color("8d7a4a")
const TITLE_COLOR := Color("e9c46a")

var progress_label: Label
var prompt_label: Label
var result_label: Label
var continue_button: Button
var restart_button: Button
var exit_button: Button
var progress_bar: ProgressBar
var _frame := StyleBoxFlat.new()

func _init() -> void:
    name = "GuidedTutorialBar"
    for side in ["left", "right", "top", "bottom"]:
        add_theme_constant_override("margin_" + side, 12)
    _frame.bg_color = FRAME_FILL
    _frame.border_color = FRAME_EDGE
    _frame.set_border_width_all(2)
    _frame.set_corner_radius_all(10)
    var inner := VBoxContainer.new()
    inner.add_theme_constant_override("separation", 4)
    add_child(inner)
    var head := HBoxContainer.new()
    inner.add_child(head)
    progress_label = _label("GuidedProgress", head)
    progress_label.add_theme_font_size_override("font_size", 15)
    progress_label.add_theme_color_override("font_color", TITLE_COLOR)
    exit_button = _button(head, tr("Exit"), "GuidedExit", exit_pressed)
    exit_button.custom_minimum_size = Vector2(64, 44)
    UiStyle.keep_touch_height(exit_button, 44.0, true)
    exit_button.tooltip_text = tr("Exit the tutorial and return to the main menu")
    exit_button.accessibility_name = tr("Exit tutorial")
    progress_bar = ProgressBar.new()
    progress_bar.name = "GuidedProgressBar"
    progress_bar.show_percentage = false
    progress_bar.custom_minimum_size = Vector2(0, 10)
    progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var track := StyleBoxFlat.new()
    track.bg_color = Color("0a1220")
    track.set_corner_radius_all(4)
    var fill := StyleBoxFlat.new()
    fill.bg_color = Color("e0a93a")
    fill.set_corner_radius_all(4)
    progress_bar.add_theme_stylebox_override("background", track)
    progress_bar.add_theme_stylebox_override("fill", fill)
    inner.add_child(progress_bar)
    prompt_label = _label("GuidedPrompt", inner)
    prompt_label.add_theme_font_size_override("font_size", 16)
    prompt_label.add_theme_color_override("font_color", Color("f1ead8"))
    result_label = _label("GuidedResult", inner)
    result_label.add_theme_font_size_override("font_size", 13)
    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 6)
    inner.add_child(buttons)
    restart_button = _button(buttons, tr("Restart"), "GuidedRestart", restart_pressed)
    restart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    continue_button = _button(buttons, tr("Show me"), "GuidedContinue", continue_pressed)
    continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    continue_button.size_flags_stretch_ratio = 2.0
    # Approved tutorial mockup: one gold call to action, quiet steel secondary buttons.
    UiStyle.gold_button(continue_button)
    UiStyle.steel_button(restart_button)
    UiStyle.steel_button(exit_button)

func _draw() -> void:
    draw_style_box(_frame, Rect2(Vector2(4, 4), size - Vector2(8, 8)))

func _label(label_name: String, parent: Control) -> Label:
    var label := Label.new()
    label.name = label_name
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(label)
    return label

func _button(parent: Control, text: String, button_name: String, target: Signal) -> Button:
    var button := Button.new()
    button.name = button_name
    button.text = text
    button.custom_minimum_size = Vector2(76, 44)
    UiStyle.keep_touch_height(button)
    button.tooltip_text = text
    button.pressed.connect(func() -> void: target.emit())
    parent.add_child(button)
    return button

func show_step(step: Dictionary, completed := "") -> void:
    progress_label.text = (tr("Step %d of %d · Chapter %d") % [step.number, step.total, step.chapter]).to_upper()
    prompt_label.text = step.explanation
    progress_bar.max_value = step.total
    progress_bar.value = step.number
    result_label.text = tr("Done: %s") % completed if not completed.is_empty() else ""
    continue_button.text = tr("Show me")
    continue_button.disabled = false

func show_failure(expected: String) -> void:
    result_label.text = tr("That did not work. Expected: %s. Try Show me again.") % expected
    continue_button.disabled = false

func show_finished(completed: String) -> void:
    progress_label.text = tr("Lesson complete")
    progress_bar.value = progress_bar.max_value
    prompt_label.text = tr("You have seen both the Steel and the Crown victories. Restart the lesson or exit to the main menu.")
    result_label.text = tr("Done: %s") % completed
    continue_button.disabled = true
