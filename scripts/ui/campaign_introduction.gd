extends CenterContainer

## Skippable story shown after a new campaign is configured and before its first turn.
## It is presentation only: both controls continue to the same first playable turn.

signal finished

const UiStyle = preload("res://scripts/ui/ui_style.gd")

# 55 logical units stay at least 44 pixels tall when the 480-unit canvas fills a 390-pixel landscape viewport.
const CONTROL_MIN_HEIGHT := 55.0

const PARAGRAPHS: Array[String] = [
    "The First King is dead. His kingdom is divided, and the power of his Crown lies scattered among ancient relics.",
    "Whoever reunites them will awaken a power no army can withstand.",
    "Conquer your rivals or reclaim the Crown.",
]

var story: Label
var _panel: PanelContainer
var begin_button: Button
var skip_button: Button

func _ready() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    _panel = PanelContainer.new()
    add_child(_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 24)
    _panel.add_child(layout)
    story = Label.new()
    story.name = "IntroductionStory"
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story.add_theme_color_override("font_color", RealmUi.TEXT)
    story.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    story.text = "\n\n".join(PARAGRAPHS.map(func(paragraph: String) -> String: return tr(paragraph)))
    layout.add_child(story)
    var controls := VBoxContainer.new()
    controls.add_theme_constant_override("separation", 12)
    layout.add_child(controls)
    begin_button = _control(controls, "BeginCampaign", tr("Begin Campaign"))
    skip_button = _control(controls, "SkipIntroduction", tr("Skip Introduction"))

func open(css_unit: float) -> void:
    fit(css_unit)
    show()
    begin_button.grab_focus()

## css_unit: canvas px per CSS px. Called again when the window changes.
func fit(css_unit: float) -> void:
    # A phone held sideways has width to spare and no height; the narrowest one has little of either.
    var room := UiStyle.room(self)
    var sideways := room.x > room.y and room.y < 500.0 * css_unit
    var margin := (16.0 if sideways or room.x < 360.0 * css_unit else 30.0) * css_unit
    _panel.add_theme_stylebox_override("panel", RealmUi.window_style(margin))
    story.custom_minimum_size.x = minf((560.0 if sideways else 288.0) * css_unit, room.x - 2.0 * margin - 16.0 * css_unit)
    story.add_theme_font_size_override("font_size", int(18 * css_unit))
    RealmUi.style_button(begin_button, true, int(20 * css_unit))
    RealmUi.style_button(skip_button, false, int(18 * css_unit))
    for button: Button in [begin_button, skip_button]:
        button.custom_minimum_size.y = maxf(CONTROL_MIN_HEIGHT, 52.0 * css_unit)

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
