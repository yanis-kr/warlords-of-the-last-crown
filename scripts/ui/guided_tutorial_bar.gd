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

func _init() -> void:
    name = "GuidedTutorialBar"
    add_theme_constant_override("separation", 4)
    progress_label = _label("GuidedProgress")
    prompt_label = _label("GuidedPrompt")
    result_label = _label("GuidedResult")
    var buttons := HFlowContainer.new()
    buttons.add_theme_constant_override("separation", 8)
    add_child(buttons)
    continue_button = _button(buttons, tr("Continue"), "GuidedContinue", continue_pressed)
    restart_button = _button(buttons, tr("Restart Lesson"), "GuidedRestart", restart_pressed)
    exit_button = _button(buttons, tr("Exit Lesson"), "GuidedExit", exit_pressed)

func _label(label_name: String) -> Label:
    var label := Label.new()
    label.name = label_name
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    add_child(label)
    return label

func _button(parent: Control, text: String, button_name: String, target: Signal) -> Button:
    var button := Button.new()
    button.name = button_name
    button.text = text
    button.custom_minimum_size = Vector2(120, 44)
    button.pressed.connect(func() -> void: target.emit())
    parent.add_child(button)
    return button

func show_step(step: Dictionary, completed := "") -> void:
    progress_label.text = tr("Step %d of %d · Chapter %d") % [step.number, step.total, step.chapter]
    prompt_label.text = step.explanation
    result_label.text = tr("Done: %s") % completed if not completed.is_empty() else ""
    continue_button.text = tr("Continue")
    continue_button.disabled = false

func show_failure(expected: String) -> void:
    result_label.text = tr("That did not work. Expected: %s. Try Continue again.") % expected
    continue_button.disabled = false

func show_finished(completed: String) -> void:
    progress_label.text = tr("Lesson complete")
    prompt_label.text = tr("You have seen both the Steel and the Crown victories. Restart the lesson or exit to the main menu.")
    result_label.text = tr("Done: %s") % completed
    continue_button.disabled = true
