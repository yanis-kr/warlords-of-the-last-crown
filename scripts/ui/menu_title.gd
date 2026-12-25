extends Control

## The main menu's title (issue #787): a small crown, "Warlords" in the display letters and the rest of the name set quietly
## between two thin rules. Drawn from the game's fonts, so it is sharp at every size and needs no picture.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const MenuPlate = preload("res://scripts/ui/menu_plate.gd")

const GOLD := Color("f3d48c")
const SHADE := Color(0.03, 0.03, 0.05, 0.6)
const HEIGHT := 132.0  # CSS pixels at full size
const WIDTH := 300.0

var unit := 1.0  # canvas units per CSS pixel
var beside := false  # the buttons stand next to the title instead of below it

func _init() -> void:
    name = "MainTitle"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    item_rect_changed.connect(queue_redraw)

func _draw() -> void:
    _shade()
    var u := minf(size.x / WIDTH, size.y / HEIGHT)
    var middle := size.x * 0.5
    var top := (size.y - HEIGHT * u) * 0.5
    MenuPlate.draw_icon(self, "crown", Vector2(middle, top + 14.0 * u), u, 36.0, GOLD)
    var display := RavenTheme.display_font()
    var large := int(78.0 * u)
    var word := tr("Warlords")
    var wide := display.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x
    _words(display, Vector2(middle - wide * 0.5, top + 94.0 * u), word, large, GOLD, u)
    var quiet := FontVariation.new()
    quiet.base_font = RavenTheme.body_font(true)
    quiet.spacing_glyph = int(2.0 * u)
    var small := int(17.0 * u)
    var rest := tr("of the Last Crown")
    var span := quiet.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
    var line := top + 122.0 * u
    _words(quiet, Vector2(middle - span * 0.5, line), rest, small, RavenTheme.CREAM, u)
    var reach := WIDTH * 0.5 * u
    var near := span * 0.5 + 10.0 * u
    if reach - near > 8.0 * u:
        for side: float in [-1.0, 1.0]:
            var y := line - 5.0 * u
            draw_polyline_colors(PackedVector2Array([Vector2(middle + side * near, y), Vector2(middle + side * reach, y)]),
                PackedColorArray([GOLD, Color(GOLD, 0.0)]), maxf(1.2 * u, 1.0), true)

## The painting gets darker from just above the title down, so the words read on a bright river too.
func _shade() -> void:
    var here := get_global_rect()
    var screen := get_viewport_rect()
    var dark := Color(0.03, 0.04, 0.05)
    var steps := [[-36.0 * unit, 0.0], [size.y * 0.35, 0.5], [size.y, 0.62], [screen.end.y - here.position.y, 0.3]]
    if beside:  # the buttons stand next to the title: an even veil over the whole height
        steps = [[-here.position.y, 0.15], [0.0, 0.42], [size.y, 0.5], [screen.end.y - here.position.y, 0.35]]
    for index in steps.size() - 1:
        var from := Vector2(-here.position.x, steps[index][0])
        var to := Vector2(screen.end.x - here.position.x, steps[index + 1][0])
        var above := Color(dark, steps[index][1])
        var below := Color(dark, steps[index + 1][1])
        draw_polygon(PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]), PackedColorArray([above, above, below, below]))

func _words(font: Font, at: Vector2, text: String, font_size: int, color: Color, u: float) -> void:
    draw_string_outline(font, at + Vector2(0, 1.5 * u), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(5.0 * u), Color(SHADE, 0.35))
    draw_string(font, at + Vector2(0, 2.0 * u), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, SHADE)
    draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
