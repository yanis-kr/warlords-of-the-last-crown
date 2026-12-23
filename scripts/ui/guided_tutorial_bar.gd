extends MarginContainer
## The card of the Guided Tutorial (TAD v0.15 §6), below every screen of the game: which step this is, what to do next and
## why, and Next, Restart and Exit. It holds no rules; main.gd binds it to the lesson.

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
var _shown := []
var _frame := StyleBoxFlat.new()

func _init() -> void:
    name = "GuidedTutorialBar"
    _frame.bg_color = FRAME_FILL
    _frame.border_color = FRAME_EDGE
    _frame.set_border_width_all(2)
    _frame.set_corner_radius_all(10)
    var inner := VBoxContainer.new()
    inner.add_theme_constant_override("separation", 6)
    add_child(inner)
    var head := HBoxContainer.new()
    head.add_theme_constant_override("separation", 8)
    inner.add_child(head)
    progress_label = _label("GuidedProgress", head, TITLE_COLOR)
    progress_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    restart_button = _button(head, tr("Restart"), "GuidedRestart", restart_pressed)
    restart_button.accessibility_name = tr("Restart tutorial")
    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 10)
    inner.add_child(body)
    var words := VBoxContainer.new()
    words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    words.alignment = BoxContainer.ALIGNMENT_CENTER
    body.add_child(words)
    result_label = _label("GuidedResult", words, Color("a8d5a2"))
    prompt_label = _label("GuidedPrompt", words, Color("f1ead8"))
    continue_button = _button(body, tr("Next"), "GuidedContinue", continue_pressed)
    continue_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    exit_button = _button(body, "", "GuidedExit", exit_pressed)
    exit_button.icon = UiStyle.glyph("close")
    exit_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    exit_button.accessibility_name = tr("Exit tutorial")
    exit_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    UiStyle.gold_button(continue_button)
    UiStyle.steel_button(restart_button)
    UiStyle.steel_button(exit_button)
    resized.connect(_fit)
    visibility_changed.connect(_fit)

func _draw() -> void:
    draw_style_box(_frame, Rect2(Vector2.ZERO, size))

## Text and buttons keep their size in points on every screen.
func _fit() -> void:
    if not is_visible_in_tree():
        return
    var point := clampf(1.0 / UiStyle.canvas_scale(self), 0.5, 2.0)
    for side in ["left", "right", "top", "bottom"]:
        add_theme_constant_override("margin_" + side, int((10.0 if side in ["left", "right"] else 7.0) * point))
    for entry: Array in [[progress_label, 13], [result_label, 14], [prompt_label, 15], [restart_button, 13], [continue_button, 17]]:
        entry[0].add_theme_font_size_override("font_size", int(entry[1] * point))
    continue_button.custom_minimum_size.x = 84.0 * point

func _label(label_name: String, parent: Control, color: Color) -> Label:
    var label := Label.new()
    label.name = label_name
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label

func _button(parent: Control, text: String, button_name: String, target: Signal) -> Button:
    var button := Button.new()
    button.name = button_name
    button.text = text
    button.custom_minimum_size = Vector2(64, 44)
    UiStyle.keep_touch_height(button, 44.0, true)
    button.pressed.connect(func() -> void: target.emit())
    parent.add_child(button)
    return button

func shows(step: Dictionary, done: String) -> bool:
    return _shown == [step.number, done]

func show_step(step: Dictionary, instruction: String, done := "") -> void:
    _shown = [step.number, done]
    progress_label.text = tr("Step %d of %d · %s") % [step.number, step.total, tr(step.title)]
    result_label.text = done
    result_label.visible = not done.is_empty()
    prompt_label.text = instruction
    continue_button.text = tr("Next")

## False when the end is already shown.
func show_finished(done: String) -> bool:
    if _shown == ["finished"]:
        return false
    _shown = ["finished"]
    progress_label.text = tr("Lesson complete")
    result_label.text = done
    result_label.visible = not done.is_empty()
    prompt_label.text = tr("A kingdom also wins with the three Crown Relics. How to Play has a Game Guide that explains the rest.")
    continue_button.text = tr("Finish")
    return true
