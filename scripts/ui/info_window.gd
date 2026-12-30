extends "res://scripts/ui/blocking_window.gd"

## A small window with a title, something to read or look at, and Close (#920).

const Styles = preload("res://scripts/ui/ui_style.gd")

var unit := 1.0
var width := 0.0  # of the content

## Empties the window and returns the column for its content; call present() when that is filled.
func begin(title: String, css_unit: float) -> VBoxContainer:
    unit = css_unit
    if frame != null:
        remove_child(frame)
        frame.queue_free()
    frame = CenterContainer.new()
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(frame)
    var panel := PanelContainer.new()
    panel.name = "Window"
    panel.add_theme_stylebox_override("panel", RealmUi.window_style(12.0 * unit))
    frame.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", int(8 * unit))
    panel.add_child(column)
    width = minf(358.0 * unit, Styles.room(self).x - 24.0 * unit) - 28.0 * unit
    var heading := RealmUi.label(title, int(24 * unit), RealmUi.GOLD, true)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(heading)
    return column

func present(column: VBoxContainer) -> void:
    var close := Button.new()
    close.name = "CloseWindow"
    close.text = tr("Close")
    close.custom_minimum_size.y = maxf(46.0 * unit, Styles.touch_px(self))
    RealmUi.style_button(close, true, int(17 * unit))
    close.pressed.connect(dismiss)
    column.add_child(close)
    first_focus = close
    if visible:
        close.grab_focus()
    show()

func paragraph(words: String, css: int, color := RealmUi.TEXT, bold := false) -> Label:
    var label := RealmUi.label(words, int(css * unit), color, bold)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size.x = width - 12.0 * unit
    return label
