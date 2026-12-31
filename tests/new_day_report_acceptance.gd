extends RefCounted

const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const Production = preload("res://scripts/core/production.gd")

static func run(check: Callable) -> void:
    var gate_a := Vector2i(6, 2)
    var gate_b := Vector2i(3, 5)
    var receipt := {
        "turn": Vector2i(2, 11),
        "gold_received": 225,
        "treasury": 725,
        "settlements": {
            gate_a: {"building": "barracks", "produced": {"spearmen": 4, "heavy_shooters": 2}},
            gate_b: {"produced": {"archers": 3}},
        },
        "movement_restored": {4: 8, 2: 5},
    }
    var lines := NewDayReport.receipt_lines(receipt, {gate_a: "Human Capital", gate_b: "East Hold"})
    check.call(lines[0] == "Gold received · +225" and lines[1] == "Treasury · 725"
        and lines[2] == "Human Capital · Barracks completed"
        and lines[3] == "Human Capital · +2 Ballista Squads reserve"
        and lines[4] == "Human Capital · +4 Spearmen reserve"
        and lines[5] == "East Hold · +3 Archers reserve"
        and lines[6] == "Army #2 · +1.25 movement" and lines[7] == "Army #4 · +2 movement",
        "daily report reads exact receipt income, treasury, settlement construction/production and restored movement in stable order")

    var legacy_lines := NewDayReport.receipt_lines({
        "gold_received": 0, "treasury": 100,
        "settlements": {gate_a: {"restocked": ["spearmen"]}},
        "movement_restored": {},
    })
    check.call(legacy_lines[0] == "Gold received · +0" and legacy_lines[1] == "Treasury · 100"
        and legacy_lines[2] == "Settlement 7, 3 · production quantity unavailable"
        and legacy_lines[3] == "No army movement was restored.",
        "older receipt data never fabricates troop quantities or movement")
    check.call(NewDayReport._panel_width(320.0) == 300.0
        and NewDayReport._panel_width(390.0) == 370.0
        and NewDayReport._panel_width(844.0) == 620.0,
        "daily report width stays inside compact phone and larger viewports")

    var tree := Engine.get_main_loop() as SceneTree
    var report := NewDayReport.new()
    tree.root.add_child(report)
    var acknowledgments := [0]
    report.finished.connect(func() -> void: acknowledgments[0] += 1)
    report.open(receipt, "Rival Realm", {gate_a: "Rival Capital"})
    var correct_date := report.heading.text == "Day 11 · Rival Realm" \
        and report.summary.text == "Week 3 · Day 1 of 5"
    var dates := [1, 5, 6, 10, 11].map(func(day: int) -> Array:
        return [Production.week_of(day), Production.day_of_week(day)])
    check.call(dates == [[1, 1], [1, 5], [2, 1], [2, 5], [3, 1]], "a week is five days and begins on Day 1 (#947)")
    var modal_blocks_map := report.visible and report.mouse_filter == Control.MOUSE_FILTER_STOP \
        and report.done.visible and report.done.custom_minimum_size.y >= 44
    report.done.pressed.emit()
    report.done.pressed.emit()
    check.call(correct_date and modal_blocks_map and not report.visible and acknowledgments[0] == 1,
        "daily report identifies incoming faction and accepts one mandatory acknowledgment")
    report.open(receipt, "Rival Realm")
    report.done.pressed.emit()
    check.call(acknowledgments[0] == 2,
        "a new daily receipt opens a fresh single acknowledgment lifecycle")
    report.free()
