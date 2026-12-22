extends CenterContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")

signal finished
signal settlement_selected(tile: Vector2i)
signal hero_selected(hero_id: int)

const Movement = preload("res://scripts/core/movement.gd")

var report_panel: PanelContainer
var heading: Label
var summary: Label
var details: Label
var rows: VBoxContainer
var _names := {}
var _hero_names := {}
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
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 6)
    scroll.add_child(content)
    rows = VBoxContainer.new()
    rows.name = "KingdomReportRows"
    rows.add_theme_constant_override("separation", 6)
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(rows)
    # The plain-text receipt stays available to assistive technology and tests; the rows above are the display.
    details = Label.new()
    details.visible = false
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(details)
    done = Button.new()
    done.text = "Continue"
    done.custom_minimum_size.y = 48
    UiStyle.keep_touch_height(done, 48.0)  # stays at least 44pt after canvas scaling on small phones
    done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    done.pressed.connect(_finish)
    box.add_child(done)
    hide()

func open(receipt: Dictionary, incoming_faction_name: String, settlement_names := {}, hero_names := {}) -> void:
    _receipt = receipt.duplicate(true)
    _names = settlement_names
    _hero_names = hero_names
    _finished_once = false
    var turn: Vector2i = _receipt.get("turn", Vector2i.ZERO)
    var week := int((turn.y - 1) / 5) + 1
    var week_day := posmod(turn.y - 1, 5) + 1
    heading.text = "Day %d · %s" % [turn.y, incoming_faction_name]
    summary.text = "Week %d · Day %d of 5" % [week, week_day]
    details.text = "\n".join(receipt_lines(_receipt, settlement_names))
    _build_rows()
    # A centered panel shrinks to its minimum, so reserve room for the rows or the scroll area collapses to nothing.
    report_panel.custom_minimum_size = Vector2(_panel_width(get_viewport_rect().size.x), clampf(get_viewport_rect().size.y * 0.6, 160.0, 560.0))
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
    if identifier in RosterNames.TROOP_NAMES:
        return RosterNames.troop_name(identifier, "")
    return identifier.replace("_", " ").capitalize()

static func _format_movement(units: int) -> String:
    if units % Movement.UNITS_PER_POINT == 0:
        return str(units / Movement.UNITS_PER_POINT)
    return "%.2f" % (float(units) / Movement.UNITS_PER_POINT)

func _row(icon_id: String, text: String, target: Variant = null) -> void:
    var row: Control = Button.new() if target != null else PanelContainer.new()
    row.custom_minimum_size.y = 44
    UiStyle.keep_touch_height(row, 44.0)
    if row is PanelContainer:
        row.add_theme_stylebox_override("panel", UiStyle.card_style(Color("26364d")))
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var line := HBoxContainer.new()
    line.add_theme_constant_override("separation", 8)
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var badge := StatusBadge.make(icon_id, 30.0)
    badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    line.add_child(badge)
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    line.add_child(label)
    if row is Button:
        for state: String in ["normal", "hover", "pressed", "focus"]:
            row.add_theme_stylebox_override(state, UiStyle.card_style(Color("26364d") if state != "pressed" else Color("33486a")))
        row.alignment = HORIZONTAL_ALIGNMENT_LEFT
        row.accessibility_name = text
        row.add_child(line)
        line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
        if target is Vector2i:
            row.pressed.connect(func() -> void: settlement_selected.emit(target))
        else:
            row.pressed.connect(func() -> void: hero_selected.emit(int(target)))
    else:
        row.add_child(line)
    rows.add_child(row)

func _by_position(a: Vector2i, b: Vector2i) -> bool:
    return a.y < b.y or (a.y == b.y and a.x < b.x)

func _build_rows() -> void:
    for child in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    var receipt := _receipt
    var treasury := int(receipt.get("treasury", 0))
    var previous := int(receipt.get("previous_treasury", treasury - int(receipt.get("gold_received", 0))))
    _row("need_gold", "Treasury %d  (was %d, %+d)" % [treasury, previous, treasury - previous])
    var income: Dictionary = receipt.get("income", {})
    var gates: Array = income.keys()
    gates.sort_custom(_by_position)
    for gate: Vector2i in gates:
        _row("need_gold", "%s  %+d gold" % [_settlement(gate), int(income[gate])], gate)
    if int(receipt.get("other_income", 0)) != 0:
        _row("need_gold", "Other income  %+d gold" % int(receipt.other_income))
    if int(receipt.get("expenses", 0)) > 0:
        _row("need_gold", "Expenses  -%d gold" % int(receipt.expenses))
    var occupation: Dictionary = receipt.get("occupation", {})
    var occupied_tiles: Array = occupation.keys()
    occupied_tiles.sort_custom(_by_position)
    for gate: Vector2i in occupied_tiles:
        var entry: Dictionary = occupation[gate]
        if entry.state == "occupied":
            _row("locked", "%s under occupation · normal +%d, current 0 · resumes Day %d" % [
                _settlement(gate), int(entry.normal), int(entry.resumes)], gate)
        else:
            _row("built", "%s recovered · income +%d resumes today" % [_settlement(gate), int(entry.normal)], gate)
    var settlements: Dictionary = receipt.get("settlements", {})
    var updated: Array = settlements.keys()
    updated.sort_custom(_by_position)
    for gate: Vector2i in updated:
        var update: Dictionary = settlements[gate]
        if update.has("building"):
            _row("built", "%s · %s completed" % [_settlement(gate), _display_name(str(update.building))], gate)
        var produced: Dictionary = update.get("produced", {})
        var types: Array = produced.keys()
        types.sort()
        for troop: Variant in types:
            if int(produced[troop]) > 0:
                _row("troops", "%s · +%d %s available" % [_settlement(gate), int(produced[troop]), _display_name(str(troop))], gate)
    for event: Dictionary in receipt.get("events", []):
        var tile: Vector2i = event.tile
        if event.get("captured", false):
            _row("battle", "%s was captured on Day %d" % [_settlement(tile), int(event.day)], tile)
        else:
            _row("battle", "Battle at %d, %d on Day %d" % [tile.x + 1, tile.y + 1, int(event.day)], tile)
    for hero_id in receipt.get("levelups", []):
        _row("levelup", "%s can level up" % str(_hero_names.get(hero_id, "A hero")), int(hero_id))
    if rows.get_child_count() == 1:
        _row("built", "A quiet day. Nothing else to report.")

func _settlement(gate: Vector2i) -> String:
    return str(_names.get(gate, "Settlement %d, %d" % [gate.x + 1, gate.y + 1]))

func _finish() -> void:
    if _finished_once:
        return
    _finished_once = true
    hide()
    finished.emit()
