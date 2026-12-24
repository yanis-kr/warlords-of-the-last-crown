extends PanelContainer

## A small parchment card over the map that says what was just gained (#654): picture, name and one or two short lines.
## It takes no taps, leaves by itself and is replaced by the next one. Reduced motion skips only the fades.

const CityUi = preload("res://scripts/ui/city_ui.gd")
const Motion = preload("res://scripts/ui/motion.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const SECONDS := 3.0

var heading: Label
var lines: Label

static func present(parent: Control, picture: Texture2D, title: String, text: PackedStringArray) -> PanelContainer:
    dismiss(parent)
    var notice = new()
    parent.add_child(notice)
    notice._fill(picture, title, text)
    return notice

static func current(parent: Control) -> Control:
    for child: Node in parent.get_children():
        if child.has_meta("gain_notice") and not child.is_queued_for_deletion():
            return child
    return null

static func dismiss(parent: Control) -> void:
    var notice := current(parent)
    if notice != null:
        parent.remove_child(notice)
        notice.queue_free()

func _init() -> void:
    name = "GainNotice"
    set_meta("gain_notice", true)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    accessibility_live = AccessibilityServer.LIVE_POLITE
    add_theme_stylebox_override("panel", RavenTheme.page_style())

func _fill(picture: Texture2D, title: String, text: PackedStringArray) -> void:
    var points := CityUi.unit(self)
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", int(10 * points))
    add_child(row)
    if picture != null:
        row.add_child(CityUi.picture(picture, 48 * points, 48 * points))
    var words := VBoxContainer.new()
    words.mouse_filter = Control.MOUSE_FILTER_IGNORE
    words.alignment = BoxContainer.ALIGNMENT_CENTER
    words.add_theme_constant_override("separation", 0)
    row.add_child(words)
    heading = CityUi.label(title, 17 * points, RavenTheme.INK, true)
    lines = CityUi.label("\n".join(text), 14 * points, RavenTheme.INK)
    for label: Label in [heading, lines]:
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.custom_minimum_size.x = 210 * points
        words.add_child(label)
    lines.visible = not text.is_empty()
    # Under the one-line hint, centered.
    set_anchors_preset(Control.PRESET_CENTER_TOP)
    grow_horizontal = Control.GROW_DIRECTION_BOTH
    offset_left = 0
    offset_right = 0
    offset_top = 44 * points
    Motion.arrive(self)
    get_tree().create_timer(SECONDS).timeout.connect(_leave)

## The card in one line, for the question that follows it.
func news() -> String:
    var first := lines.text.get_slice("\n", 0)
    return heading.text if first.is_empty() or heading.text.begins_with("+") else "%s · %s" % [heading.text, first]

func says(words: String) -> bool:
    return (heading.text + "\n" + lines.text).contains(words)

func _leave() -> void:
    queue_free()

## Where an item went after a pickup: worn at once, or in a backpack. Read from the heroes, not assumed.
static func holder_line(heroes: Array, artifact_id: String) -> String:
    for hero: Dictionary in heroes:
        if hero.get("equipment", {}).values().has(artifact_id):
            return TranslationServer.translate("Worn by %s") % hero.name
        if hero.get("backpack", []).has(artifact_id):
            return TranslationServer.translate("In %s's backpack") % hero.name
    return ""
