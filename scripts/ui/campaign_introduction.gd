extends Control

## The illustrated story (#898): six paintings with a caption each, before the first campaign started on this device and
## again from The Legend. Presentation only: Skip on any picture and Begin Campaign lead to the same first turn.

signal finished
signal presentation_changed

const UiStyle = preload("res://scripts/ui/ui_style.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")

const PREFERENCE_PATH := "user://preferences.cfg"
const SCENES: Array[Dictionary] = [
    {"art": "res://assets/story/01-first-kingdom.webp",
        "caption": "Long ago, the First King united the rival kingdoms beneath a single Crown."},
    {"art": "res://assets/story/02-the-fall.webp",
        "caption": "When he died, every lord reached for the Crown, and the First Kingdom fell."},
    {"art": "res://assets/story/03-breaking-the-crown.webp",
        "caption": "At the Ancient Forge, its guardians broke the Crown, sealed its power in relics and scattered them across the land."},
    {"art": "res://assets/story/04-first-relic.webp",
        "caption": "Centuries later, a wanderer uncovers a relic, and its light wakes again."},
    {"art": "res://assets/story/05-war-for-the-relics.webp",
        "caption": "Rival warlords march. The way to the other relics leads through their armies."},
    {"art": "res://assets/story/06-crown-reforged.webp",
        "caption": "It is said that one ruler will reforge the Crown and unite the land. Conquer your rivals or reclaim the Crown. The fate of the kingdom is yours to decide."},
]
const FADE_SECONDS := 0.6
const ZOOM_SECONDS := 14.0
const ZOOM := 0.06
## At least this part of a painting's height is always seen, and what is cut off comes mostly from its dark foot.
const LEAST_SEEN := 0.66
## On a tall phone a painting loses at most this much of its width to fill the glass up to the top.
const LEAST_WIDTH := 0.8
const CROP_FROM_TOP := 0.3

var page := 0
var replay := false  # opened from The Legend, not before a campaign
var story: Label
var begin_button: Button  # Next, and Begin Campaign on the last picture
var skip_button: Button
var picture_rect := Rect2()
var _controls: BoxContainer
var _textures := {}
var _before := -1  # the picture that fades out
var _shown := 0.0  # seconds this picture has been on the screen
var _wide := false
var _unit := 1.0

## Whether this device has seen the story.
static func seen(path := PREFERENCE_PATH) -> bool:
    var config := ConfigFile.new()
    return config.load(path) == OK and config.get_value("story", "seen", false) is bool and config.get_value("story", "seen", false)

static func mark_seen(path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)  # keeps the other preferences
    config.set_value("story", "seen", true)
    config.save(path)

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    story = Label.new()
    story.name = "IntroductionStory"
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    story.clip_text = true  # or its height follows a width it no longer has; fit() makes room for every line
    story.mouse_filter = Control.MOUSE_FILTER_IGNORE
    story.add_theme_color_override("font_color", RealmUi.TEXT)
    story.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    add_child(story)
    _controls = BoxContainer.new()
    _controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_controls)
    skip_button = _control("SkipIntroduction", _finish)
    begin_button = _control("BeginCampaign", _next)
    resized.connect(func() -> void: fit(_unit))
    set_process(false)

func open(css_unit: float, again := false) -> void:
    replay = again
    _before = -1
    show()
    _turn_to(0)
    fit(css_unit)
    begin_button.grab_focus()

## css_unit: canvas px per CSS px. Called again when the window changes.
func fit(css_unit: float) -> void:
    _unit = css_unit
    if story == null or not visible or size.x <= 0.0 or size.y <= 0.0:
        return
    _wide = size.x > size.y
    var margin := 16.0 * _unit
    var gap := 14.0 * _unit
    var insets := UiStyle.safe_insets
    var font_size := int((20 if minf(size.x, size.y) >= 600.0 * _unit else 18) * _unit)
    story.add_theme_font_size_override("font_size", font_size)
    story.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _wide else HORIZONTAL_ALIGNMENT_CENTER
    RealmUi.style_button(begin_button, true, int(18 * _unit))
    RealmUi.style_button(skip_button, false, int(16 * _unit))
    var tall := maxf(52.0 * _unit, UiStyle.touch_px(self))
    for button: Button in [skip_button, begin_button]:
        button.custom_minimum_size.y = tall

    var full := size.y + insets.y + insets.w  # the painting reaches the edges of the glass
    var picture := Vector2(minf(full / 1.5, size.x * 0.5), full)
    var width := minf(size.x - picture.x - margin * 3.0, 460.0 * _unit) if _wide else minf(size.x - margin * 2.0, 480.0 * _unit)
    # One size for every page, so the buttons stay under the finger.
    var widest := maxf(skip_button.get_combined_minimum_size().x, _widest_action())
    _controls.vertical = widest * 2.0 + gap > width
    _controls.add_theme_constant_override("separation", int(gap))
    var controls := tall * 2.0 + gap if _controls.vertical else tall
    var words := _caption_height(width, font_size)
    if _wide:
        var left := maxf((size.x - picture.x - margin * 2.0 - width) / 2.0, 0.0)
        picture_rect = Rect2(Vector2(left if left > margin else -insets.x, -insets.y), picture)
        var top := maxf((size.y - words - gap - controls) / 2.0, 0.0)
        var column := picture_rect.end.x + margin * 1.5
        story.position = Vector2(column, top)
        _controls.position = Vector2(column, top + words + gap)
    else:
        var column := (size.x - width) / 2.0
        _controls.position = Vector2(column, size.y - margin - controls)
        story.position = Vector2(column, _controls.position.y - gap - words)
        # The dark foot of the painting lies behind the first line.
        var height := minf(story.position.y + 20.0 * _unit + insets.y, (size.x + insets.x + insets.z) * 1.5 / LEAST_WIDTH)
        var across := minf(size.x + insets.x + insets.z, height / (1.5 * LEAST_SEEN))
        picture_rect = Rect2((size.x - across) / 2.0, story.position.y + 20.0 * _unit - height, across, height)
    story.size = Vector2(width, words)
    _controls.size = Vector2(width, controls)
    queue_redraw()

func _process(delta: float) -> void:
    _shown += minf(delta, 0.1)  # a slow frame does not swallow the fade
    if _shown >= FADE_SECONDS:
        _before = -1
        if page + 1 < SCENES.size():
            _art(page + 1)  # ready before the next tap, and loaded when nothing moves much
    if _shown >= (FADE_SECONDS if ReducedMotion.enabled() else ZOOM_SECONDS):
        set_process(false)
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    # A tap on the painting turns the page too, but never begins the campaign.
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and page < SCENES.size() - 1:
        accept_event()
        _next()

func _draw() -> void:
    var insets := UiStyle.safe_insets
    draw_rect(Rect2(-insets.x, -insets.y, size.x + insets.x + insets.z, size.y + insets.y + insets.w), RealmUi.PAGE)
    var still := ReducedMotion.enabled()
    var zoom := 1.0 if still else 1.0 + ZOOM * smoothstep(0.0, ZOOM_SECONDS, _shown)
    if _before >= 0:
        _paint(_before, 1.0 if still else 1.0 + ZOOM * 0.5, 1.0)
    _paint(page, zoom, 1.0 if still or _before < 0 else clampf(_shown / FADE_SECONDS, 0.0, 1.0))
    var clear := Color(RealmUi.PAGE, 0.0)
    var soft := picture_rect.size * 0.2
    if _wide:
        _shade(Rect2(picture_rect.end.x - soft.x, picture_rect.position.y, soft.x + 1.0, picture_rect.size.y), clear, RealmUi.PAGE, true)
    else:
        _shade(Rect2(picture_rect.position.x, picture_rect.end.y - soft.y, picture_rect.size.x, soft.y + 1.0), clear, RealmUi.PAGE, false)
        if picture_rect.end.x < size.x - 1.0:
            _shade(Rect2(picture_rect.end.x - soft.x, picture_rect.position.y, soft.x + 1.0, picture_rect.size.y), clear, RealmUi.PAGE, true)
    if picture_rect.position.y > 1.0:  # an even taller window
        _shade(Rect2(picture_rect.position - Vector2(0.0, 1.0), Vector2(picture_rect.size.x, soft.y)), RealmUi.PAGE, clear, false)
    if picture_rect.position.x > 1.0:
        _shade(Rect2(picture_rect.position.x - 1.0, picture_rect.position.y, soft.x, picture_rect.size.y), RealmUi.PAGE, clear, true)

func _paint(index: int, zoom: float, alpha: float) -> void:
    var art := _art(index)
    if art == null or picture_rect.size.x <= 0.0 or picture_rect.size.y <= 0.0:
        return
    var whole := art.get_size()
    var shown := picture_rect.size / maxf(picture_rect.size.x / whole.x, picture_rect.size.y / whole.y) / zoom
    draw_texture_rect_region(art, picture_rect, Rect2((whole - shown) * Vector2(0.5, CROP_FROM_TOP), shown), Color(1, 1, 1, alpha))

func _shade(area: Rect2, from: Color, to: Color, across: bool) -> void:
    draw_polygon(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]),
        PackedColorArray([from, to, to, from] if across else [from, from, to, to]))

## Paintings are large, so only those in use stay in memory.
func _art(index: int) -> Texture2D:
    if not _textures.has(index):
        _textures[index] = load(SCENES[index].art)
    return _textures[index]

func _turn_to(index: int) -> void:
    page = index
    _shown = 0.0
    story.text = tr(SCENES[page].caption)
    skip_button.text = tr("Skip Introduction")
    begin_button.text = _action(page)
    for kept: int in _textures.keys():
        if kept != page and kept != _before:
            _textures.erase(kept)
    set_process(true)
    queue_redraw()
    presentation_changed.emit()

func _next() -> void:
    if page + 1 >= SCENES.size():
        _finish()
        return
    _before = -1 if ReducedMotion.enabled() else page
    _turn_to(page + 1)

func _finish() -> void:
    hide()
    set_process(false)
    _textures.clear()
    finished.emit()

func _action(index: int) -> String:
    return tr("Next") if index + 1 < SCENES.size() else tr("Close") if replay else tr("Begin Campaign")

func _widest_action() -> float:
    var shown := begin_button.text
    var widest := 0.0
    for index in [0, SCENES.size() - 1]:
        begin_button.text = _action(index)
        widest = maxf(widest, begin_button.get_combined_minimum_size().x)
    begin_button.text = shown
    return widest

func _caption_height(width: float, font_size: int) -> float:
    var font := story.get_theme_font("font")
    var line := font.get_height(font_size)
    var lines := 1
    for scene in SCENES:
        # A little narrower than the label, so that rounding never costs a line.
        var words := font.get_multiline_string_size(tr(scene.caption), HORIZONTAL_ALIGNMENT_LEFT, width - 4.0 * _unit, font_size)
        lines = maxi(lines, roundi(words.y / line))
    return ceilf(lines * (line + story.get_theme_constant("line_spacing")) + 4.0 * _unit)

func _control(control_name: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = control_name
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    _controls.add_child(button)
    return button
