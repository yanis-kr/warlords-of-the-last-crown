extends RefCounted

## Read-only presentation of the World projection. Missing fields are never counts.
const Palette = preload("res://scripts/core/faction_setup.gd")

class Shield extends Control:
    var tint: Color
    var mark: int

    func _init(color: String, unit: float) -> void:
        tint = Palette.COLORS.get(color, RealmUi.QUIET)
        mark = Palette.COLORS.keys().find(color)
        custom_minimum_size = Vector2(28, 32) * unit
        mouse_filter = MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var u := size.x / 28.0
        draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * u)
        var edge := PackedVector2Array([Vector2(1, 2), Vector2(27, 2), Vector2(26, 18),
            Vector2(22, 25), Vector2(14, 30), Vector2(6, 25), Vector2(2, 18), Vector2(1, 2)])
        draw_colored_polygon(edge, tint.darkened(0.52))
        draw_polyline(edge, RealmUi.GOLD, 1.6, true)
        match mark:
            0: draw_polyline(PackedVector2Array([Vector2(5, 19), Vector2(14, 9), Vector2(23, 19)]), tint, 4, true)
            1: draw_line(Vector2(14, 4), Vector2(14, 26), tint, 6)
            2: draw_line(Vector2(5, 20), Vector2(23, 5), tint, 5, true)
            3:
                draw_line(Vector2(5, 13), Vector2(23, 13), tint, 4)
                draw_line(Vector2(14, 5), Vector2(14, 23), tint, 4)
            4: draw_circle(Vector2(14, 14), 7, tint)
            _: draw_colored_polygon(PackedVector2Array([Vector2(14, 5), Vector2(22, 14), Vector2(14, 24), Vector2(6, 14)]), tint)

class Sword extends Control:
    func _init() -> void:
        mouse_filter = MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(PRESET_FULL_RECT)

    func _draw() -> void:
        var u := size.y / 56.0
        var h := size.y - 5 * u
        var x := size.x / 2
        draw_set_transform(Vector2(x, h), 0, Vector2.ONE * u)
        for side in [-1, 1]:
            draw_line(Vector2(38 * side, 0), Vector2(x / u * side * 0.92, 0), RealmUi.EDGE, 1)
        draw_colored_polygon(PackedVector2Array([Vector2(-17,-1.8), Vector2(24,-1), Vector2(32,0),
            Vector2(24,1), Vector2(-17,1.8)]), RealmUi.GOLD)
        draw_line(Vector2(-31,0), Vector2(-17,0), RealmUi.GOLD, 2)
        draw_circle(Vector2(-31,0), 2.6, RealmUi.GOLD)
        draw_line(Vector2(-17,-5), Vector2(-17,5), RealmUi.GOLD, 2.8)

static func campaign_action(button: Button, points: int) -> void:
    RealmUi.style_button(button, false, points)
    button.add_theme_stylebox_override("normal", RealmUi.box(Color(RealmUi.PAGE, 0.72), Color.TRANSPARENT, 0, 4))
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.add_child(Sword.new())

static func count(row: Dictionary, key: String, total := -1) -> String:
    var value: Variant = row.get(key)
    if not value is int or value < 0:
        return "?"
    return str(value) if total < 0 else "%d/%d" % [value, total]

static func add_row(list: Container, row: Dictionary, viewer: int, relics: int, obelisks: int, unit: float) -> void:
    var body := VBoxContainer.new()
    body.name = "Kingdom%d" % row.faction
    list.add_child(body)
    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", roundi(8 * unit))
    body.add_child(header)
    header.add_child(Shield.new(row.color, unit))
    var title := RealmUi.label(list.tr("%s (you)") % row.name if row.faction == viewer else row.name, roundi(17 * unit), RealmUi.GOLD, true)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(title)
    if row.eliminated:
        body.add_child(RealmUi.label(list.tr("Fallen on Day %d") % row.fallen_day if row.fallen_day else list.tr("Fallen"), roundi(15 * unit)))
        return
    var stats := HBoxContainer.new()
    body.add_child(stats)
    var labels := [list.tr("Relics"), list.tr("Obelisks"), list.tr("Cities"), list.tr("Heroes"), list.tr("Artifacts")]
    var values := [count(row, "crown_relics", relics), count(row, "obelisks", obelisks),
        count(row, "cities"), count(row, "heroes"), count(row, "artifacts")]
    title.set_meta("world_summary", "%s\n%s · %s · %s\n%s · %s" % [title.text,
        list.tr("Cities %s") % values[2], list.tr("Heroes %s") % values[3], list.tr("Artifacts %s") % values[4],
        list.tr("Crown Relics %s") % values[0], list.tr("Obelisks %s") % values[1]])
    for i in labels.size():
        var column := VBoxContainer.new()
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        column.add_theme_constant_override("separation", 0)
        stats.add_child(column)
        var amount := RealmUi.label(values[i], roundi(16 * unit), RealmUi.TEXT, true)
        var caption := RealmUi.label(labels[i], roundi(13 * unit), RealmUi.QUIET)
        caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        amount.accessibility_name = "%s %s" % [labels[i], values[i]]
        for part: Label in [amount, caption]:
            part.set_meta("world_stat", true)
            part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            column.add_child(part)
    body.add_child(RealmUi.rule())
