extends MarginContainer

## Renders the deterministic preview returned by the Recruit All engine command.
## This view only emits the selected destination and quantities; it never edits
## campaign state or tries to recreate recruitment legality locally.
signal confirm_requested(destination_kind: String, destination_id: int, quantities: Dictionary)
signal canceled
signal authoritative_confirm_requested(accepted: Dictionary)

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

var shell: ResponsiveShell
var destination_label: Label
var treasury_label: Label
var capacity_label: Label
var entries_box: VBoxContainer
var total_label: Label
var feedback: Label
var confirm_button: Button
var quantity_inputs: Array[SpinBox] = []
var entry_labels: Array[Label] = []
var preview: Dictionary = {}
var authoritative_state
var authoritative_tile: Vector2i
var authoritative_destination := 0
var accepted_preview: Dictionary = {}

func _ready() -> void:
	shell = ResponsiveShell.new()
	add_child(shell)
	shell.heading.text = tr("Recruit All")
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	shell.content.add_child(content)
	destination_label = Label.new()
	destination_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(destination_label)
	treasury_label = Label.new()
	content.add_child(treasury_label)
	capacity_label = Label.new()
	content.add_child(capacity_label)
	entries_box = VBoxContainer.new()
	entries_box.add_theme_constant_override("separation", 4)
	content.add_child(entries_box)
	total_label = Label.new()
	content.add_child(total_label)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(feedback)
	var cancel_button := Button.new()
	cancel_button.text = tr("Cancel")
	cancel_button.pressed.connect(func() -> void: canceled.emit())
	shell.add_action(cancel_button)
	confirm_button = Button.new()
	confirm_button.text = tr("Confirm Recruit All")
	confirm_button.pressed.connect(_confirm)
	shell.add_action(confirm_button)

func open_preview(preview_result: Dictionary) -> void:
	authoritative_state = null
	preview = preview_result.duplicate(true)
	_render()
	show()
	shell.content.scroll_vertical = 0

func open_authoritative(game_state, gate: Vector2i, destination_id: int, label: String, quantities = null) -> void:
	authoritative_state = game_state
	authoritative_tile = gate
	authoritative_destination = destination_id
	accepted_preview = game_state.preview_recruit_all(game_state.player, gate, destination_id, quantities)
	if quantities != null and not accepted_preview.get("available", false):
		accepted_preview = game_state.preview_recruit_all(game_state.player, gate, destination_id)
	var entries: Array = []
	for line: Dictionary in accepted_preview.get("lines", []):
		entries.append({"troop": line.troop, "label": line.troop.capitalize(),
			"available": line.reserve, "quantity": line.selected, "unit_cost": line.price,
			"exclusion": _exclusion_text(str(line.exclusion))})
	preview = {"destination": {"label": label}, "entries": entries}
	_render()
	show()
	shell.content.scroll_vertical = 0

func _exclusion_text(reason: String) -> String:
	match reason:
		"production_unavailable": return tr("Production unavailable.")
		"no_reserve": return tr("No troops in reserve.")
		"capacity": return tr("Destination capacity limits recruitment.")
		"gold": return tr("Available gold limits recruitment.")
		"unselected": return tr("Some troops are not selected.")
	return ""

func _authoritative_totals() -> void:
	var quantities := {}
	var entries: Array = preview.get("entries", [])
	for index in quantity_inputs.size():
		quantities[str(entries[index].troop)] = int(quantity_inputs[index].value)
	var result: Dictionary = authoritative_state.preview_recruit_all(
		authoritative_state.player, authoritative_tile, authoritative_destination, quantities)
	if not result.get("available", false):
		feedback.text = tr("The selected quantities are unavailable. Check gold, reserve and capacity.")
		feedback.show()
		confirm_button.disabled = true
		return
	accepted_preview = result
	for index in result.lines.size():
		var line: Dictionary = result.lines[index]
		var reasons := PackedStringArray()
		for reason: String in line.exclusions:
			var text := _exclusion_text(reason)
			if not text.is_empty():
				reasons.append(text)
		entry_labels[index].text = tr("%s · %d available · %d gold each") % [str(line.troop).capitalize(), int(line.reserve), int(line.price)]
		if not reasons.is_empty():
			entry_labels[index].text += "\n" + " ".join(reasons)
	treasury_label.text = tr("Treasury · %d gold") % int(result.gold)
	capacity_label.text = tr("Capacity · %d / %d") % [int(result.capacity) - int(result.capacity_remaining), int(result.capacity)]
	var count := 0
	for amount in result.quantities.values():
		count += int(amount)
	total_label.text = tr("Recruit %d · Cost %d gold · Gold remaining %d") % [count, int(result.total_cost), int(result.gold_remaining)]
	feedback.hide()
	confirm_button.disabled = count == 0

func _render() -> void:
	for child: Node in entries_box.get_children():
		entries_box.remove_child(child)
		child.queue_free()
	quantity_inputs.clear()
	entry_labels.clear()
	var destination: Dictionary = preview.get("destination", {})
	destination_label.text = tr("Destination · %s") % str(destination.get("label", "Unavailable"))
	treasury_label.text = tr("Treasury · %d gold") % int(preview.get("gold", 0))
	capacity_label.text = tr("Capacity · %d / %d") % [
		int(destination.get("used", 0)), int(destination.get("capacity", 0)),
	]
	var entries: Array = preview.get("entries", [])
	for index in entries.size():
		var entry: Dictionary = entries[index]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		entries_box.add_child(row)
		var description := Label.new()
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var exclusion: String = str(entry.get("exclusion", ""))
		description.text = tr("%s · %d available · %d gold each") % [
			str(entry.get("label", entry.get("troop", "Troops"))),
			int(entry.get("available", 0)), int(entry.get("unit_cost", 0)),
		]
		if not exclusion.is_empty():
			description.text += "\n" + exclusion
		row.add_child(description)
		entry_labels.append(description)
		var quantity := SpinBox.new()
		quantity.name = "RecruitAllQuantity%d" % index
		quantity.min_value = 0
		quantity.max_value = maxi(0, int(entry.get("available", 0)))
		quantity.value = clampi(int(entry.get("quantity", 0)), 0, int(quantity.max_value))
		quantity.custom_minimum_size.x = 104
		quantity.editable = quantity.max_value > 0 and (authoritative_state != null or exclusion.is_empty())
		quantity.value_changed.connect(_refresh_totals)
		row.add_child(quantity)
		shell.track_touch(quantity)
		quantity_inputs.append(quantity)
	_refresh_totals()

func _refresh_totals(_value: float = 0.0) -> void:
	if authoritative_state != null:
		_authoritative_totals()
		return
	var entries: Array = preview.get("entries", [])
	var total_cost := 0
	var projected_used := int(preview.get("destination", {}).get("used", 0))
	var recruit_count := 0
	var quantities: Array[int] = []
	for index in quantity_inputs.size():
		var amount := int(quantity_inputs[index].value)
		var entry: Dictionary = entries[index]
		quantities.append(amount)
		recruit_count += amount
		total_cost += amount * int(entry.get("unit_cost", 0))
		projected_used += amount * int(entry.get("capacity_per_troop", 0))
	var treasury := int(preview.get("gold", 0))
	var capacity := int(preview.get("destination", {}).get("capacity", 0))
	total_label.text = tr("Recruit %d · Cost %d gold · Gold remaining %d") % [
		recruit_count, total_cost, treasury - total_cost,
	]
	var errors: PackedStringArray = []
	var engine_reason: String = str(preview.get("reason", ""))
	if not engine_reason.is_empty():
		errors.append(engine_reason)
	if total_cost > treasury:
		errors.append(tr("The selected quantities exceed available gold."))
	if projected_used > capacity:
		errors.append(tr("The selected quantities exceed destination capacity."))
	feedback.text = "\n".join(errors)
	feedback.visible = not errors.is_empty()
	confirm_button.disabled = not bool(preview.get("valid", true)) or not errors.is_empty() or recruit_count == 0

func _confirm() -> void:
	if confirm_button.disabled:
		return
	if authoritative_state != null:
		authoritative_confirm_requested.emit(accepted_preview.duplicate(true))
		return
	var destination: Dictionary = preview.get("destination", {})
	var entries: Array = preview.get("entries", [])
	var quantities: Dictionary = {}
	for index in quantity_inputs.size():
		var amount := int(quantity_inputs[index].value)
		if amount > 0:
			var troop_id: String = str(entries[index].get("troop", ""))
			if not troop_id.is_empty():
				quantities[troop_id] = amount
	confirm_requested.emit(
		str(destination.get("kind", "")),
		int(destination.get("id", 0)),
		quantities,
	)
