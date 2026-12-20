class_name UiStyle
extends RefCounted

## Shared button looks from the approved mockups (#471/#472): gold primary action, steel secondary action.

static func _box(fill: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.border_color = border
    box.set_border_width_all(2)
    box.set_corner_radius_all(radius)
    box.set_content_margin_all(8)
    return box

static func gold_button(button: Button) -> void:
    button.add_theme_stylebox_override("normal", _box(Color("d9a93c"), Color("f4d27a")))
    button.add_theme_stylebox_override("hover", _box(Color("e6b94d"), Color("f4d27a")))
    button.add_theme_stylebox_override("pressed", _box(Color("b98a2a"), Color("f4d27a")))
    button.add_theme_stylebox_override("disabled", _box(Color("6b5a30"), Color("8a7a4a")))
    for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(color_name, Color("1b1405"))
    button.add_theme_color_override("font_disabled_color", Color("2a2210"))
    button.add_theme_font_size_override("font_size", 20)

static func steel_button(button: Button) -> void:
    button.add_theme_stylebox_override("normal", _box(Color("2c4262"), Color("6e87a8")))
    button.add_theme_stylebox_override("hover", _box(Color("35507a"), Color("8aa3c4")))
    button.add_theme_stylebox_override("pressed", _box(Color("22344e"), Color("8aa3c4")))
    button.add_theme_stylebox_override("disabled", _box(Color("1a2536"), Color("3a4a62")))
    button.add_theme_color_override("font_color", Color("f2f6fb"))
    button.add_theme_font_size_override("font_size", 18)
