class_name RealmUi
extends RefCounted

## The look of the in-game management screens (#837): night-blue pages, gold headings, quiet blue buttons and one filled
## gold choice. Kingdom, City, Hero, Recruitment, World and Campaign share these pieces. A screen opts in with
## `ResponsiveShell.use_realm_style()`; the Menu and the screens around a campaign use the pieces directly. The small
## windows over the map (#850) use `window_style()`, and so do the map's own controls (#853) with `box()` and `style_button()`. Presentation only, no rules.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")

const PAGE_TOP := Color("17304d")
const PAGE := Color("081427")
const PLATE := Color("152b43")
const PLATE_DOWN := Color("0d1d30")
const EDGE := Color("50677f")
const RULE := Color("50677f99")
const TEXT := Color("f4efe2")
const QUIET := Color("b9c4d2")
const GOLD := Color("f8d78e")
const GOLD_FILL := Color("f0c87b")
const ON_GOLD := Color("1b1a26")
const GOOD := Color("84d9ab")
const BAD := Color("ff9d7a")
## What needs the player's eye, such as the slowest troop. Always beside a word, never color alone.
const WARN := Color("ffc360")
## A button that works but has nothing to give now, such as Recruit in a full city: solid gray, never the faint dark of one that is off.
const SPENT := Color("4d535b")
const SPENT_EDGE := Color("8b929b")
const SPENT_TEXT := Color("dfe2e6")
const TRACK := Color("2b3a4e")

## Sizes in canvas units; the canvas is 640 wide on every phone.
const SECTION := 22
const BODY := 21
const CAPTION := 17

static var _page: StyleBoxTexture
static var _theme: Theme

## The default look of every control that no screen styles itself.
static func theme() -> Theme:
    if _theme != null:
        return _theme
    _theme = Theme.new()
    _theme.default_font = RavenTheme.body_font(false)
    _theme.default_font_size = 18
    _theme.set_color("font_color", "Label", TEXT)
    _theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
    _theme.set_constant("shadow_offset_x", "Label", 0)
    _theme.set_constant("shadow_offset_y", "Label", 1)
    for kind: String in ["PanelContainer", "Panel"]:
        _theme.set_stylebox("panel", kind, box(PAGE.lightened(0.03), EDGE, 1, 16.0))
    var plain := Button.new()
    style_button(plain, false, 16)
    for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
        _theme.set_stylebox(state, "Button", plain.get_theme_stylebox(state))
    for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
        _theme.set_color(color_name, "Button", plain.get_theme_color(color_name))
    _theme.set_font("font", "Button", RavenTheme.body_font(true))
    _theme.set_font_size("font_size", "Button", 16)
    plain.free()
    return _theme

## The page behind a whole screen. It is shared: duplicate it before changing a margin.
static func page_style() -> StyleBox:
    if _page == null:
        var fade := Gradient.new()
        fade.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
        fade.colors = PackedColorArray([PAGE_TOP, PAGE.lightened(0.03), PAGE])
        var texture := GradientTexture2D.new()
        texture.gradient = fade
        texture.width = 4
        texture.height = 256
        texture.fill_from = Vector2.ZERO
        texture.fill_to = Vector2(0, 1)
        _page = StyleBoxTexture.new()
        _page.texture = texture
        _page.set_content_margin_all(12.0)
    return _page

static func box(fill: Color, edge: Color, width := 2, margin := 8.0) -> StyleBoxFlat:
    var made := StyleBoxFlat.new()
    made.bg_color = fill
    made.border_color = edge
    made.set_border_width_all(width)
    made.set_corner_radius_all(6)
    made.set_content_margin_all(margin)
    return made

## A small window over the map or a page: a solid night-blue card with a gold edge.
static func window_style(margin := 20.0) -> StyleBoxFlat:
    var made := box(PAGE.lightened(0.03), GOLD_FILL.darkened(0.25), 2, margin)
    made.shadow_color = Color(0, 0, 0, 0.45)
    made.shadow_size = 8
    return made

## The display heading of a window.
static func style_title(title: Label, size := 26) -> void:
    title.add_theme_font_override("font", RavenTheme.display_font())
    title.add_theme_font_size_override("font_size", size)
    title.add_theme_color_override("font_color", GOLD)

static func label(text: String, size := BODY, color := TEXT, bold := false) -> Label:
    var made := Label.new()
    made.text = text
    made.mouse_filter = Control.MOUSE_FILTER_IGNORE
    made.add_theme_font_size_override("font_size", size)
    made.add_theme_color_override("font_color", color)
    if bold:
        made.add_theme_font_override("font", RavenTheme.body_font(true))
    return made

## "Army", "Equipment": the gold words above a group.
static func section(text: String) -> Label:
    return label(text, SECTION, GOLD, true)

static func rule() -> ColorRect:
    var line := ColorRect.new()
    line.color = RULE
    line.custom_minimum_size.y = 2
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return line

## A blue button; `primary` is the filled gold one for the main action or the open tab. The caller keeps the touch size,
## with UiStyle.keep_touch_height or ResponsiveShell.track_action. Set toggle_mode before the call:
## a toggle button then turns gold by itself while it is pressed. White header glyphs belong on blue buttons only.
static func style_button(button: Button, primary := false, size := 20) -> void:
    var fill := GOLD_FILL if primary else PLATE
    var edge := GOLD if primary else EDGE
    var words := ON_GOLD if primary else GOLD
    button.begin_bulk_theme_override()
    button.add_theme_stylebox_override("normal", box(fill, edge))
    button.add_theme_stylebox_override("hover", box(fill.lightened(0.08), GOLD))
    var chosen := button.toggle_mode and not primary
    button.add_theme_stylebox_override("pressed", box(GOLD_FILL if chosen else fill.darkened(0.2) if primary else PLATE_DOWN, GOLD))
    button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
    button.add_theme_stylebox_override("disabled", box(Color(PLATE_DOWN, 0.7), Color(EDGE, 0.5)))
    var focus := box(Color.TRANSPARENT, Color.WHITE, 3)  # outside the button, where it stands on the dark page
    focus.draw_center = false
    focus.set_expand_margin_all(4)
    button.add_theme_stylebox_override("focus", focus)
    for color_name: String in ["font_color", "font_hover_color", "font_focus_color"]:
        button.add_theme_color_override(color_name, words)
    for color_name: String in ["font_pressed_color", "font_hover_pressed_color"]:
        button.add_theme_color_override(color_name, ON_GOLD if chosen else words)
    button.add_theme_color_override("font_disabled_color", QUIET)
    button.add_theme_font_override("font", RavenTheme.body_font(true))
    button.add_theme_font_size_override("font_size", size)
    button.end_bulk_theme_override()
    if button is OptionButton:
        _style_menu(button)

## Gray, and still a button (#936). The words beside it must say why.
static func style_spent(button: Button, size := 20) -> void:
    style_button(button, false, size)
    button.add_theme_stylebox_override("normal", box(SPENT, SPENT_EDGE))
    button.add_theme_stylebox_override("hover", box(SPENT.lightened(0.08), SPENT_EDGE))
    for state: String in ["pressed", "hover_pressed"]:
        button.add_theme_stylebox_override(state, box(SPENT.darkened(0.2), SPENT_EDGE))
    for color_name: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
        button.add_theme_color_override(color_name, SPENT_TEXT)

## The open list of an OptionButton.
static func _style_menu(button: OptionButton) -> void:
    var menu := button.get_popup()
    menu.add_theme_stylebox_override("panel", box(PLATE_DOWN, EDGE))
    menu.add_theme_stylebox_override("hover", box(PLATE.lightened(0.08), GOLD, 1, 2.0))
    menu.add_theme_color_override("font_color", TEXT)
    menu.add_theme_color_override("font_hover_color", GOLD)
    menu.add_theme_color_override("font_disabled_color", QUIET)
    if not menu.has_meta("touch"):
        menu.set_meta("touch", true)
        menu.about_to_popup.connect(func() -> void:  # the size of a finger is known once the list opens
            var size := menu.get_theme_font_size("font_size")
            menu.add_theme_constant_override("v_separation", ceili(UiStyle.touch_px(button) - menu.get_theme_font("font").get_height(size)))
            # A list too long for the screen opens with the chosen row in view, once its rows have their places (#862).
            if button.selected >= 0:
                button.get_tree().process_frame.connect(menu.scroll_to_item.bind(button.selected), CONNECT_ONE_SHOT))

## For a blue button at the edge of a scrolling list, which would cut off a focus frame around it.
static func focus_inside(button: Button) -> void:
    var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
    if focus != null:
        focus.set_expand_margin_all(0)

## A thin bar without words; the numbers stand beside it.
static func style_meter(bar: ProgressBar, fill := GOLD_FILL) -> void:
    bar.show_percentage = false
    bar.custom_minimum_size.y = 8
    for part: Array in [["background", TRACK], ["fill", fill]]:
        var made := StyleBoxFlat.new()
        made.bg_color = part[1]
        made.set_corner_radius_all(4)
        bar.add_theme_stylebox_override(part[0], made)

## One line of facts: the name on the left, the value on the right. Both wrap when they are long.
class Fact extends HBoxContainer:
    var title: Label
    var value: Label

    func _init(text := "", size := BODY) -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_theme_constant_override("separation", 12)
        title = RealmUi.label(text, size)
        title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        add_child(title)
        value = RealmUi.label("", size, RealmUi.GOLD, true)
        value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        value.size_flags_stretch_ratio = 1.3
        value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        add_child(value)

    func show_value(text: String, color := RealmUi.GOLD) -> void:
        value.text = text
        value.add_theme_color_override("font_color", color)

    ## "9 to 17": what a choice would change. Unchanged values are shown once.
    func show_change(before: String, after: String, color := RealmUi.GOLD) -> void:
        show_value(before if before == after else TranslationServer.translate("%s to %s") % [before, after], color)
