extends MarginContainer

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

## Renders authoritative Recruit All previews and emits the accepted preview.
signal canceled
signal authoritative_confirm_requested(accepted: Dictionary)
signal presentation_changed

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

var shell: ResponsiveShell
var destination_label: Label
var treasury_label: Label
var capacity_label: Label
var entries_box: VBoxContainer
var total_label: Label
var feedback: Label
var confirm_button: Button
var quantity_inputs: Array[QuantityPicker] = []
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
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	total_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_footer(total_label)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_footer(feedback)
	var cancel_button := Button.new()
	cancel_button.text = tr("Cancel")
	cancel_button.pressed.connect(func() -> void: canceled.emit())
	shell.add_action(cancel_button)
	confirm_button = Button.new()
	confirm_button.text = tr("Confirm Recruit All")
	confirm_button.pressed.connect(_confirm)
	shell.add_action(confirm_button)

func open_authoritative(game_state, gate: Vector2i, destination_id: int, label: String, quantities = null) -> void:
	authoritative_state = game_state
	authoritative_tile = gate
	authoritative_destination = destination_id
	accepted_preview = game_state.preview_recruit_all(game_state.player, gate, destination_id, quantities)
	if quantities != null and not accepted_preview.get("available", false):
		accepted_preview = game_state.preview_recruit_all(game_state.player, gate, destination_id)
	var entries: Array = []
	for line: Dictionary in accepted_preview.get("lines", []):
		entries.append({"troop": line.troop, "label": RosterNames.troop_name(line.troop, ""),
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
		treasury_label.hide()
		capacity_label.hide()
		total_label.hide()
		feedback.text = tr("Recruitment is unavailable. Return to the settlement and check its status.")
		feedback.show()
		confirm_button.disabled = true
		return
	accepted_preview = result
	treasury_label.show()
	capacity_label.show()
	total_label.show()
	for index in result.lines.size():
		var line: Dictionary = result.lines[index]
		var reasons := PackedStringArray()
		for reason: String in line.exclusions:
			var text := _exclusion_text(reason)
			if not text.is_empty():
				reasons.append(text)
		entry_labels[index].text = tr("%s · %d available · %d gold each") % [RosterNames.troop_name(line.troop, ""), int(line.reserve), int(line.price)]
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
		var quantity := QuantityPicker.new()
		quantity.compact = true
		quantity.name = "RecruitAllQuantity%d" % index
		quantity.min_value = 0
		quantity.max_value = maxi(0, int(entry.get("available", 0)))
		quantity.value = clampi(int(entry.get("quantity", 0)), 0, int(quantity.max_value))
		quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quantity.editable = quantity.max_value > 0
		quantity.value_changed.connect(_refresh_totals)
		row.add_child(quantity)
		shell.track_touch(quantity)
		quantity_inputs.append(quantity)
	_refresh_totals()

func _refresh_totals(_value: float = 0.0) -> void:
	_authoritative_totals()
	presentation_changed.emit()

func _confirm() -> void:
	if not confirm_button.disabled:
		authoritative_confirm_requested.emit(accepted_preview.duplicate(true))
