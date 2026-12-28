class_name StackTile
extends Button

## Graphical troop stack (#471/#472/#473): framed unit illustration, count badge, caption and a gold
## selected state, in the approved mockups' style. It is a Button so every roster keeps one touch target and
## the same pressed/disabled/drag behaviour; `description` carries the full text for tooltips, a11y and tests.

const SIZE := Vector2(72, 96)
const GOLD := Color("ffcf4d")
const EDGE := Color("c9973a")
const EMPTY_EDGE := Color("8a6a35")
const FILL := Color("0c1630")

var portrait: Texture2D
var caption := ""
var count := 0
var description := ""
var pace_label := ""
var pace_limit := false
var selected := false:
    set(value):
        selected = value
        queue_redraw()
var empty_slot := false
## Roster strips and the transfer sheet draw square tiles without the caption line (approved mockups).
var show_caption := true
## Ink on parchment, cream on wood. Two lines let long names such as "Heavy Shooters" stay whole.
var caption_color := Color("c5d0de")
var caption_size := 13
var caption_lines := 1

func _init() -> void:
    custom_minimum_size = SIZE
    focus_mode = Control.FOCUS_NONE
    clip_text = true
    flat = true
    for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
            "font_disabled_color", "font_hover_pressed_color"]:
        add_theme_color_override(color_name, Color(0, 0, 0, 0))  # text is drawn by the tile, kept for a11y
    for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        add_theme_stylebox_override(state, StyleBoxEmpty.new())

func setup(troop_caption: String, troop_count: int, art: Texture2D, detail: String) -> StackTile:
    caption = troop_caption
    count = troop_count
    portrait = art
    description = detail
    text = detail
    tooltip_text = detail
    accessibility_name = detail
    queue_redraw()
    return self

## Dashed "+" slot that shows where another stack can go; not interactive.
static func placeholder() -> StackTile:
    var tile := StackTile.new()
    tile.empty_slot = true
    tile.disabled = true
    tile.set_meta("troop", "")  # empty slots carry no troop, so roster loops can read the key safely
    tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return tile

func _notification(what: int) -> void:
    if what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED:
        queue_redraw()

func _draw() -> void:
    var frame := Rect2(Vector2(2, 2), Vector2(size.x - 4, size.x - 4))
    var box := StyleBoxFlat.new()
    box.set_corner_radius_all(5)
    box.set_border_width_all(5 if selected else 3)
    if empty_slot:
        box.bg_color = Color(FILL, 0.5)
        box.border_color = EMPTY_EDGE
        draw_style_box(box, frame)
        var font := get_theme_default_font()
        draw_string(font, Vector2(0, frame.get_center().y + 10), "+", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, EMPTY_EDGE)
        return
    box.bg_color = FILL
    box.border_color = GOLD if selected else EDGE
    if selected:
        box.shadow_color = Color(0.1, 0.06, 0.02, 0.8) if caption_color.get_luminance() < 0.5 else Color(GOLD, 0.45)
        box.shadow_size = 6
    draw_style_box(box, frame)
    if portrait != null:
        draw_texture_rect(portrait, frame.grow(-4), false, Color.WHITE if not disabled else Color(1, 1, 1, 0.5))
    var font := get_theme_default_font()
    if not pace_label.is_empty():
        var strip := Rect2(frame.position + Vector2(4, 4), Vector2(frame.size.x - 8, 19))
        draw_rect(strip, Color("ffc360") if pace_limit else Color("101a28df"))
        var label_size := 15
        while label_size > 10 and font.get_string_size(pace_label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x > strip.size.x:
            label_size -= 1
        draw_string(font, strip.position + Vector2(0, 15), pace_label, HORIZONTAL_ALIGNMENT_CENTER,
            strip.size.x, label_size, Color("231806") if pace_limit else Color.WHITE)
    var badge_text := str(count)
    var badge_width := maxf(28.0, 11.0 * badge_text.length() + 12.0)
    var badge := Rect2(Vector2(frame.end.x - badge_width - 3, frame.end.y - 29), Vector2(badge_width, 26))
    var badge_box := StyleBoxFlat.new()
    badge_box.bg_color = Color(0, 0, 0, 0.8)
    badge_box.set_corner_radius_all(7)
    draw_style_box(badge_box, badge)
    draw_string(font, badge.position + Vector2(0, 20), badge_text, HORIZONTAL_ALIGNMENT_CENTER, badge_width, 20, Color.WHITE)
    if show_caption:
        if caption_lines > 1:
            draw_multiline_string(font, Vector2(0, frame.end.y + caption_size + 2), caption, HORIZONTAL_ALIGNMENT_CENTER,
                size.x, caption_size, caption_lines, GOLD if selected and caption_color.get_luminance() > 0.5 else caption_color)
        else:
            draw_string(font, Vector2(0, size.y - 6), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, caption_size,
                GOLD if selected else caption_color)
