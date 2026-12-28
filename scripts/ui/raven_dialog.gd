extends RefCounted

## The look of every small question over a hero screen: night blue (#850), large answers, and the
## harmless one ready. The gold answer is `main`; without it, the harmless one.
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")

static func ask(dialog: AcceptDialog, over: Control, main: Button = null) -> void:
    dialog.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PAGE.lightened(0.03), Color.TRANSPARENT, 0, 20.0))
    dialog.add_theme_font_override("title_font", RavenTheme.display_font())
    dialog.add_theme_font_size_override("title_font_size", 25)
    dialog.add_theme_color_override("title_color", RealmUi.GOLD)
    dialog.add_theme_constant_override("title_height", 44)
    var border := StyleBoxFlat.new()
    border.bg_color = RealmUi.PAGE_TOP
    border.border_color = RealmUi.GOLD_FILL.darkened(0.25)
    border.set_border_width_all(2)
    border.set_corner_radius_all(4)
    border.expand_margin_top = 48.0
    for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
        border.set_expand_margin(side, 4.0)
    dialog.add_theme_stylebox_override("embedded_border", border)
    dialog.add_theme_stylebox_override("embedded_unfocused_border", border)
    dialog.get_label().add_theme_color_override("font_color", RealmUi.TEXT)
    dialog.get_label().add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    dialog.get_label().add_theme_font_size_override("font_size", 23)
    var cancel: Button = dialog.get_cancel_button() if dialog is ConfirmationDialog else dialog.get_ok_button()
    for button: Button in [dialog.get_ok_button(), cancel]:
        RealmUi.style_button(button, button == (main if main != null else cancel), 23)
    dialog.add_theme_constant_override("buttons_min_width", 170)
    dialog.add_theme_constant_override("buttons_min_height", int(UiStyle.touch_px(over)))
    dialog.reset_size()
    dialog.popup_centered()
    cancel.grab_focus()

