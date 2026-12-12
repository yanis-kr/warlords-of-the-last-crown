extends CenterContainer

## Skippable story shown after a new campaign is configured and before its first turn.
## It is presentation only: both controls continue to the same first playable turn.

signal finished

# 55 logical units stay at least 44 pixels tall when the 480-unit canvas fills a 390-pixel landscape viewport.
const CONTROL_MIN_HEIGHT := 55.0

const PARAGRAPHS: Array[String] = [
    "The First King is dead. His kingdom is divided, and the power of his Crown lies scattered among ancient relics.",
    "Whoever reunites them will awaken a power no army can withstand.",
    "Conquer your rivals or reclaim the Crown.",
]

var story: Label
var begin_button: Button
var skip_button: Button

func _ready() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 16)
    add_child(layout)
    story = Label.new()
    story.name = "IntroductionStory"
    story.custom_minimum_size.x = 520
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story.add_theme_font_size_override("font_size", 18)
    story.text = "\n\n".join(PARAGRAPHS.map(func(paragraph: String) -> String: return tr(paragraph)))
    layout.add_child(story)
    var controls := HBoxContainer.new()
    controls.alignment = BoxContainer.ALIGNMENT_CENTER
    controls.add_theme_constant_override("separation", 16)
    layout.add_child(controls)
    begin_button = _control(controls, "BeginCampaign", tr("Begin Campaign"))
    skip_button = _control(controls, "SkipIntroduction", tr("Skip Introduction"))

func open() -> void:
    show()
    begin_button.grab_focus()

func _control(container: Container, control_name: String, label: String) -> Button:
    var button := Button.new()
    button.name = control_name
    button.text = label
    button.custom_minimum_size = Vector2(200, CONTROL_MIN_HEIGHT)
    button.pressed.connect(_finish)
    container.add_child(button)
    return button

func _finish() -> void:
    hide()
    finished.emit()
