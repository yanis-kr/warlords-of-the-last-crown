extends Control

## Live lettering over the sky in Last Light Valley.
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

const GOLD := Color("ffda81")
const SHADE := Color(0.03, 0.03, 0.05, 0.6)
const HEIGHT := 118.0  # CSS pixels at full size
const WIDTH := 300.0

var beside := false  # the buttons stand next to the title instead of below it

func _init() -> void:
    name = "MainTitle"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    item_rect_changed.connect(queue_redraw)

func _draw() -> void:
    if beside:
        _shade()
    var u := minf(size.x / WIDTH, size.y / HEIGHT)
    var middle := size.x * 0.5
    var top := (size.y - HEIGHT * u) * 0.5
    var display := RavenTheme.display_font()
    var large := int(78.0 * u)
    var word := tr("Warlords")
    var wide := display.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, large).x
    _words(display, Vector2(middle - wide * 0.5, top + 78.0 * u), word, large, GOLD, u)
    var quiet := FontVariation.new()
    quiet.base_font = RavenTheme.body_font(true)
    quiet.spacing_glyph = int(2.0 * u)
    var small := int(17.0 * u)
    var rest := tr("of the Last Crown")
    var span := quiet.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
    var line := top + 108.0 * u
    _words(quiet, Vector2(middle - span * 0.5, line), rest, small, GOLD, u)
    var reach := WIDTH * 0.5 * u
    var near := span * 0.5 + 10.0 * u
    if reach - near > 8.0 * u:
        for side: float in [-1.0, 1.0]:
            var y := line - 5.0 * u
            var center := Vector2(middle + side * near, y)
            var dx := Vector2(3.5 * u, 0)
            var dy := Vector2(0, 3.5 * u)
            draw_colored_polygon(PackedVector2Array([center - dx, center - dy, center + dx, center + dy]), GOLD)
            draw_polyline_colors(PackedVector2Array([Vector2(middle + side * near, y), Vector2(middle + side * reach, y)]),
                PackedColorArray([GOLD, Color(GOLD, 0.0)]), maxf(1.2 * u, 1.0), true)

## On a sideways phone the title and actions share the landscape.
func _shade() -> void:
    draw_rect(Rect2(-get_global_rect().position, get_viewport_rect().size), Color(0.02, 0.04, 0.09, 0.62))

func _words(font: Font, at: Vector2, text: String, font_size: int, color: Color, u: float) -> void:
    draw_string_outline(font, at + Vector2(0, 1.5 * u), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(5.0 * u), Color(SHADE, 0.35))
    draw_string(font, at + Vector2(0, 2.0 * u), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, SHADE)
    draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
