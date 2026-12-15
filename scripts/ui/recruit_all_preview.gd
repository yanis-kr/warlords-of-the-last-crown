extends MarginContainer

## Renders the deterministic preview returned by the Recruit All engine command.
## This view only emits the selected destination and quantities; it never edits
## campaign state or tries to recreate recruitment legality locally.
signal confirm_requested(destination_kind: String, destination_id: int, quantities: Dictionary)
signal canceled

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
var preview: Dictionary = {}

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
	preview = preview_result.duplicate(true)
	_render()
	show()
	shell.content.scroll_vertical = 0

func _render() -> void:
	for child: Node in entries_box.get_children():
		entries_box.remove_child(child)
		child.queue_free()
	quantity_inputs.clear()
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
		var quantity := SpinBox.new()
		quantity.name = "RecruitAllQuantity%d" % index
		quantity.min_value = 0
		quantity.max_value = maxi(0, int(entry.get("available", 0)))
		quantity.value = clampi(int(entry.get("quantity", 0)), 0, int(quantity.max_value))
		quantity.custom_minimum_size.x = 104
		quantity.editable = exclusion.is_empty() and quantity.max_value > 0
		quantity.value_changed.connect(_refresh_totals)
		row.add_child(quantity)
		shell.track_touch(quantity)
		quantity_inputs.append(quantity)
	_refresh_totals()

func _refresh_totals(_value: float = 0.0) -> void:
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
