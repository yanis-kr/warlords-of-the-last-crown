extends RefCounted

## The look of every small question over a hero screen: parchment, large answers, and the harmless one ready.
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

static func ask(dialog: AcceptDialog, over: Control) -> void:
    dialog.add_theme_stylebox_override("panel", RavenTheme.page_style())
    dialog.add_theme_font_override("title_font", RavenTheme.display_font())
    dialog.add_theme_font_size_override("title_font_size", 25)
    dialog.add_theme_constant_override("title_height", 44)
    var border := StyleBoxFlat.new()
    border.bg_color = RavenTheme.NAVY_DEEP
    border.border_color = RavenTheme.BRASS
    border.set_border_width_all(3)
    border.set_corner_radius_all(4)
    border.expand_margin_top = 48.0
    for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
        border.set_expand_margin(side, 4.0)
    dialog.add_theme_stylebox_override("embedded_border", border)
    dialog.add_theme_stylebox_override("embedded_unfocused_border", border)
    dialog.get_label().add_theme_color_override("font_color", RavenTheme.INK)
    dialog.get_label().add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    dialog.get_label().add_theme_font_size_override("font_size", 23)
    var cancel: Button = dialog.get_cancel_button() if dialog is ConfirmationDialog else dialog.get_ok_button()
    for button: Button in [dialog.get_ok_button(), cancel]:
        button.add_theme_font_size_override("font_size", 23)
    dialog.add_theme_constant_override("buttons_min_width", 170)
    dialog.add_theme_constant_override("buttons_min_height", int(UiStyle.touch_px(over)))
    dialog.reset_size()
    dialog.popup_centered()
    cancel.grab_focus()

