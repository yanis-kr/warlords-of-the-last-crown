extends VBoxContainer
## Presentation for the Guided Tutorial (#189): chapter progress, prompt, expected
## result and Continue/Restart/Exit. Holds no rules; main.gd binds it to GuidedTutorial.

signal continue_pressed
signal restart_pressed
signal exit_pressed

var progress_label: Label
var prompt_label: Label
var result_label: Label
var continue_button: Button
var restart_button: Button
var exit_button: Button
var progress_bar: ProgressBar

func _init() -> void:
    name = "GuidedTutorialBar"
    add_theme_constant_override("separation", 4)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    add_child(row)
    var text := VBoxContainer.new()
    text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    text.add_theme_constant_override("separation", 0)
    row.add_child(text)
    progress_label = _label("GuidedProgress", text)
    progress_label.add_theme_font_size_override("font_size", 13)
    prompt_label = _label("GuidedPrompt", text)
    result_label = _label("GuidedResult", text)
    result_label.add_theme_font_size_override("font_size", 13)
    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 6)
    row.add_child(buttons)
    continue_button = _button(buttons, tr("Continue"), "GuidedContinue", continue_pressed)
    restart_button = _button(buttons, tr("Restart"), "GuidedRestart", restart_pressed)
    exit_button = _button(buttons, tr("Exit"), "GuidedExit", exit_pressed)
    exit_button.tooltip_text = tr("Exit the tutorial and return to the main menu")
    exit_button.accessibility_name = tr("Exit tutorial")
    progress_bar = ProgressBar.new()
    progress_bar.name = "GuidedProgressBar"
    progress_bar.show_percentage = false
    progress_bar.custom_minimum_size = Vector2(0, 6)
    progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(progress_bar)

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
    button.tooltip_text = text
    button.pressed.connect(func() -> void: target.emit())
    parent.add_child(button)
    return button

func show_step(step: Dictionary, completed := "") -> void:
    progress_label.text = tr("Step %d of %d · Chapter %d") % [step.number, step.total, step.chapter]
    prompt_label.text = step.explanation
    progress_bar.max_value = step.total
    progress_bar.value = step.number
    result_label.text = tr("Done: %s") % completed if not completed.is_empty() else ""
    continue_button.text = tr("Continue")
    continue_button.disabled = false

func show_failure(expected: String) -> void:
    result_label.text = tr("That did not work. Expected: %s. Try Continue again.") % expected
    continue_button.disabled = false

func show_finished(completed: String) -> void:
    progress_label.text = tr("Lesson complete")
    progress_bar.value = progress_bar.max_value
    prompt_label.text = tr("You have seen both the Steel and the Crown victories. Restart the lesson or exit to the main menu.")
    result_label.text = tr("Done: %s") % completed
    continue_button.disabled = true
