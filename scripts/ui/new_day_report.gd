extends CenterContainer

signal finished

const Movement = preload("res://scripts/core/movement.gd")

var report_panel: PanelContainer
var heading: Label
var summary: Label
var details: Label
var done: Button
var _receipt := {}
var _finished_once := false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    report_panel = PanelContainer.new()
    report_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    report_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(report_panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    report_panel.add_child(box)
    heading = Label.new()
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.add_theme_font_size_override("font_size", 23)
    box.add_child(heading)
    summary = Label.new()
    summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(summary)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    details = Label.new()
    details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    scroll.add_child(details)
    done = Button.new()
    done.text = "Continue"
    done.custom_minimum_size.y = 48
    done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    done.pressed.connect(_finish)
    box.add_child(done)
    hide()

func open(receipt: Dictionary, incoming_faction_name: String, settlement_names := {}) -> void:
    _receipt = receipt.duplicate(true)
    _finished_once = false
    var turn: Vector2i = _receipt.get("turn", Vector2i.ZERO)
    var week := int((turn.y - 1) / 5) + 1
    var week_day := posmod(turn.y - 1, 5) + 1
    heading.text = "Day %d · %s" % [turn.y, incoming_faction_name]
    summary.text = "Week %d · Day %d of 5" % [week, week_day]
    details.text = "\n".join(receipt_lines(_receipt, settlement_names))
    report_panel.custom_minimum_size = Vector2(_panel_width(get_viewport_rect().size.x), 0)
    show()
    done.grab_focus()

static func _panel_width(viewport_width: float) -> float:
    return minf(460.0, maxf(0.0, viewport_width - 24.0))

static func receipt_lines(receipt: Dictionary, settlement_names := {}) -> PackedStringArray:
    var lines := PackedStringArray()
    lines.append("Gold received · %+d" % int(receipt.get("gold_received", 0)))
    lines.append("Treasury · %d" % int(receipt.get("treasury", 0)))
    var settlements: Dictionary = receipt.get("settlements", {})
    var gates: Array = settlements.keys()
    gates.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
        return first.y < second.y or (first.y == second.y and first.x < second.x))
    var reported_settlement := false
    for gate: Variant in gates:
        if not gate is Vector2i or not settlements[gate] is Dictionary:
            continue
        var updates: Dictionary = settlements[gate]
        var name: String = str(settlement_names.get(gate, "Settlement %d, %d" % [gate.x + 1, gate.y + 1]))
        if updates.has("building"):
            lines.append("%s · %s completed" % [name, _display_name(str(updates.building))])
            reported_settlement = true
        var produced: Dictionary = updates.get("produced", {})
        var troop_types: Array = produced.keys()
        troop_types.sort()
        for troop: Variant in troop_types:
            var quantity: int = int(produced[troop])
            if quantity <= 0:
                continue
            lines.append("%s · +%d %s reserve" % [name, quantity, _display_name(str(troop))])
            reported_settlement = true
        if produced.is_empty() and not updates.get("restocked", []).is_empty():
            lines.append("%s · production quantity unavailable" % name)
            reported_settlement = true
    if not reported_settlement:
        lines.append("No construction or troop production reported.")
    var movement: Dictionary = receipt.get("movement_restored", {})
    var army_ids: Array = movement.keys()
    army_ids.sort()
    if army_ids.is_empty():
        lines.append("No army movement was restored.")
    else:
        for army_id: Variant in army_ids:
            var units: int = int(movement[army_id])
            lines.append("Army #%d · +%s movement" % [int(army_id), _format_movement(units)])
    return lines

static func _display_name(identifier: String) -> String:
    return identifier.replace("_", " ").capitalize()

static func _format_movement(units: int) -> String:
    if units % Movement.UNITS_PER_POINT == 0:
        return str(units / Movement.UNITS_PER_POINT)
    return "%.2f" % (float(units) / Movement.UNITS_PER_POINT)

func _finish() -> void:
    if _finished_once:
        return
    _finished_once = true
    hide()
    finished.emit()
