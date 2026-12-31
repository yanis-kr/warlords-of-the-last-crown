extends HBoxContainer

## City | Build | Recruit. The open tab is gold and pointed at its content; the count says what waits there.
signal tab_chosen(tab: int)

const TABS := [[0, "City"], [2, "Build"], [1, "Recruit"]]

class Tab extends Button:
    var chosen := false
    var count := 0
    var points := 1.0

    func _draw() -> void:
        if chosen:
            var middle := size.x * 0.5
            draw_colored_polygon(PackedVector2Array([Vector2(middle - 9 * points, size.y - 1), Vector2(middle + 9 * points, size.y - 1),
                Vector2(middle, size.y + 7 * points)]), RealmUi.GOLD_FILL)

var buttons: Dictionary = {}

func _ready() -> void:
    name = "CityTabs"
    for entry: Array in TABS:
        var button := Tab.new()
        button.name = "CityTab" + entry[1]
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(func() -> void: tab_chosen.emit(entry[0]))
        add_child(button)
        buttons[entry[0]] = button

func show_tabs(current: int, buildable: int, reserve: int, full := false) -> void:
    var points := CityUi.unit(self)
    add_theme_constant_override("separation", int(5 * points))
    for entry: Array in TABS:
        var button: Tab = buttons[entry[0]]
        button.chosen = current == entry[0] or (current == 3 and entry[0] == 0)
        button.count = {2: buildable, 1: reserve}.get(entry[0], 0)
        button.points = points
        button.set_meta("chosen", button.chosen)
        button.text = tr(entry[1]) + (" (%d)" % button.count if button.count > 0 else "")
        button.accessibility_name = tr(entry[1]) + " tab"
        button.accessibility_description = {2: tr("%d buildings can be started") % buildable, 1: tr("%d troops in reserve") % reserve}.get(entry[0], "")
        button.custom_minimum_size.y = 46 * points
        if full and entry[0] == 1:
            button.accessibility_description += " · " + tr("Garrison full")
        if full and entry[0] == 1 and not button.chosen:
            RealmUi.style_spent(button, int(16 * points))
        else:
            RealmUi.style_button(button, button.chosen, int(16 * points))
        button.queue_redraw()
