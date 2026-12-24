extends RefCounted

## Kingdom Report layout regression (#525): an open dialog is not enough. At both phone sizes every row must have
## real height, sit inside the panel, carry the expected text, and the Continue button must stay on screen.

const NewDayReport = preload("res://scripts/ui/new_day_report.gd")

static func run(check: Callable, tree: SceneTree) -> void:
    for size in [Vector2i(375, 667), Vector2i(430, 932)]:
        await _at_size(check, tree, size)

static func _at_size(check: Callable, tree: SceneTree, phone: Vector2i) -> void:
    # The project stretches a 640-wide canvas over the phone's screen, so that is the space the report is laid out in.
    var size := Vector2i(640, roundi(640.0 * phone.y / phone.x))
    var viewport := SubViewport.new()
    viewport.size = size
    tree.root.add_child(viewport)
    var host := Control.new()
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    viewport.add_child(host)
    var report := NewDayReport.new()
    report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    host.add_child(report)
    await tree.process_frame
    var gate := Vector2i(6, 2)
    var receipt := {"turn": Vector2i(1, 8), "gold_received": 125, "previous_treasury": 325, "treasury": 450,
        "income": {gate: 125}, "settlements": {gate: {"building": "market", "produced": {"archers": 8}}},
        "movement_restored": {}, "events": [{"tile": Vector2i(4, 4), "day": 8, "captured": false}], "levelups": [7]}
    report.open(receipt, "Human", {gate: "Human Capital"}, {7: "Mira"})
    await tree.process_frame
    await tree.process_frame
    var label := "%dx%d" % [phone.x, phone.y]
    var panel := report.report_panel.get_global_rect()
    var bounds := Rect2(Vector2.ZERO, Vector2(size))
    check.call(bounds.encloses(panel) and panel.size.y >= 160.0, "v0.12 report layout %s: the panel fits the screen with room for rows" % label)
    var texts := []
    var all_visible := true
    var min_height := 9999.0
    var index := 0
    for row: Control in report.rows.get_children():
        var rect := row.get_global_rect()
        if not row.has_meta("section"):
            min_height = minf(min_height, rect.size.y)
        # Long reports scroll, so only the leading rows must sit inside the panel without scrolling.
        # Section titles are not touch targets.
        if (rect.size.y < 44.0 * 640.0 / phone.x and not row.has_meta("section")) or (index < 3 and not panel.encloses(rect)):
            all_visible = false
        index += 1
        for item: Label in row.find_children("*", "Label", true, false):
            texts.append(item.text)
    check.call(report.rows.get_child_count() >= 5 and all_visible, "v0.12 report layout %s: every row is at least 44 tall and the first rows sit inside the panel (min %.0f)" % [label, min_height])
    var joined := "|".join(texts)
    check.call(joined.contains("Treasury 450  (was 325, +125)") and joined.contains("Human Capital  +125 gold")
        and joined.contains("Market completed") and not joined.contains("available") and joined.contains("Mira can level up"),
        "v0.12 report layout %s: rows contain the expected treasury, income, construction and level-up data without routine stock" % label)
    check.call(bounds.encloses(report.done.get_global_rect()) and report.done.get_global_rect().size.y >= 44.0,
        "v0.12 report layout %s: Continue is on screen and at least 44 tall" % label)
    viewport.queue_free()
