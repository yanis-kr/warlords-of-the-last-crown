extends MarginContainer
const ChoiceStrip = preload("res://scripts/ui/choice_strip.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

## Fixture-backed meeting and exchange presentation. Eligibility, routes,
## capacity, artifact placement and errors are always supplied by the caller.
signal meeting_requested(actor_id: int, target_id: int)
signal approach_requested(actor_id: int, target_id: int, destination: Vector2i)
signal exchange_preview_requested(actor_id: int, target_id: int, quantities: Array)
signal troop_exchange_requested(actor_id: int, target_id: int, quantities: Array)
signal artifact_exchange_requested(actor_id: int, target_id: int, artifact_id: String,
	from_hero_id: int, from_place: String, to_hero_id: int, to_place: String)
signal canceled

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const Movement = preload("res://scripts/core/movement.gd")

var shell: ResponsiveShell
var side_buttons: HBoxContainer
var active_summary: Label
var other_summary: Label
var meeting_summary: Label
var approach_picker: ChoiceStrip
var exchange_rows: VBoxContainer
var artifact_rows: VBoxContainer
var reason_label: Label
var confirm_exchange: Button
var meeting_button: Button
var quantity_inputs: Array[QuantityPicker] = []
var fixture: Dictionary = {}

func _ready() -> void:
	shell = ResponsiveShell.new()
	add_child(shell)
	shell.heading.text = tr("Meet and Exchange")
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.content.add_child(body)
	side_buttons = HBoxContainer.new()
	side_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side_buttons)
	_add_side_button("actor", side_buttons)
	_add_side_button("target", side_buttons)
	active_summary = Label.new()
	active_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(active_summary)
	other_summary = Label.new()
	other_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(other_summary)
	meeting_summary = Label.new()
	meeting_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(meeting_summary)
	approach_picker = ChoiceStrip.new()
	approach_picker.custom_minimum_size.y = 44
	approach_picker.item_selected.connect(_approach_selected)
	body.add_child(approach_picker)
	shell.track_touch(approach_picker)
	meeting_button = Button.new()
	meeting_button.custom_minimum_size.y = 44
	meeting_button.pressed.connect(_request_meeting)
	body.add_child(meeting_button)
	shell.track_action(meeting_button)
	var troop_heading := Label.new()
	troop_heading.text = tr("Troop exchange by origin")
	body.add_child(troop_heading)
	exchange_rows = VBoxContainer.new()
	body.add_child(exchange_rows)
	confirm_exchange = Button.new()
	confirm_exchange.text = tr("Exchange Troops")
	confirm_exchange.custom_minimum_size.y = 44
	confirm_exchange.pressed.connect(_confirm_exchange)
	body.add_child(confirm_exchange)
	shell.track_action(confirm_exchange)
	var artifact_heading := Label.new()
	artifact_heading.text = tr("Artifact exchange")
	body.add_child(artifact_heading)
	artifact_rows = VBoxContainer.new()
	body.add_child(artifact_rows)
	reason_label = Label.new()
	reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(reason_label)
	var cancel := Button.new()
	cancel.text = tr("Cancel")
	cancel.custom_minimum_size.y = 44
	cancel.pressed.connect(func() -> void: canceled.emit())
	shell.add_action(cancel)

func open_preview(preview_result: Dictionary) -> void:
	fixture = preview_result.duplicate(true)
	_render()
	show()
	shell.content.scroll_vertical = 0

func update_preview(preview_result: Dictionary) -> void:
	fixture = preview_result.duplicate(true)
	_render()

func _render() -> void:
	var actor: Dictionary = fixture.get("actor", {})
	var target: Dictionary = fixture.get("target", {})
	var active_side: String = str(fixture.get("active_side", "actor"))
	var active: Dictionary = actor if active_side == "actor" else target
	var other: Dictionary = target if active_side == "actor" else actor
	for button: Button in side_buttons.get_children():
		button.button_pressed = button.get_meta("side") == active_side
	active_summary.text = _side_summary(active)
	other_summary.text = tr("Other side · %s") % _side_summary(other)
	var meeting: Dictionary = fixture.get("meeting", {})
	meeting_summary.text = str(meeting.get("summary", ""))
	var selected_contact := _selected_approach(meeting)
	var selected_is_contact := not selected_contact.is_empty() and int(selected_contact.get("cost", -1)) == 0
	meeting_button.text = tr("Meet") if selected_is_contact else tr("Approach")
	meeting_button.disabled = not bool(meeting.get("can_meet", false)) and not bool(meeting.get("approach_available", false))
	meeting_button.visible = bool(meeting.get("can_meet", false)) or bool(meeting.get("approach_available", false))
	approach_picker.clear()
	var approaches: Array = meeting.get("approaches", [])
	for approach: Dictionary in approaches:
		var tile: Vector2i = approach.get("tile", Vector2i.ZERO)
		var cost: float = float(approach.get("cost", 0)) / Movement.UNITS_PER_POINT
		approach_picker.add_item(tr("Contact at (%d, %d) · %.1f MP") % [tile.x, tile.y, cost])
		approach_picker.set_item_metadata(approach_picker.item_count - 1, tile)
	var selected_tile: Vector2i = meeting.get("destination", Vector2i.ZERO)
	for index in approach_picker.item_count:
		if approach_picker.get_item_metadata(index) == selected_tile:
			approach_picker.select(index)
	approach_picker.visible = approaches.size() > 1
	approach_picker.disabled = approaches.is_empty()
	_render_exchange()
	_render_artifacts()
	var reasons: Array = []
	reasons.append_array(meeting.get("reasons", []))
	reasons.append_array(fixture.get("exchange", {}).get("reasons", []))
	reason_label.text = "\n".join(PackedStringArray(reasons))
	reason_label.visible = not reasons.is_empty()

func _render_exchange() -> void:
	_clear_children(exchange_rows)
	quantity_inputs.clear()
	var exchange: Dictionary = fixture.get("exchange", {})
	for transfer: Dictionary in exchange.get("transfers", []):
		if str(transfer.get("from_side", "actor")) != str(fixture.get("active_side", "actor")):
			continue
		var row := VBoxContainer.new()
		exchange_rows.add_child(row)
		var label := Label.new()
		label.text = "%s · %s · %s to %s" % [str(transfer.get("label", transfer.get("type", "Troops"))), str(transfer.get("origin", "")), str(transfer.get("from_side", "actor")), str(transfer.get("to_side", "target"))]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var amount := QuantityPicker.new()
		amount.compact = true
		amount.min_value = 0
		amount.max_value = int(transfer.get("maximum", 0))
		amount.value = clampi(int(transfer.get("quantity", 0)), 0, int(amount.max_value))
		amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		amount.value_changed.connect(_quantity_changed)
		row.add_child(amount)
		shell.track_touch(amount)
		quantity_inputs.append(amount)
	confirm_exchange.disabled = not bool(exchange.get("valid", false)) or bool(exchange.get("pending", false))

func _render_artifacts() -> void:
	_clear_children(artifact_rows)
	for transfer: Dictionary in fixture.get("artifacts", {}).get("transfers", []):
		var row := HBoxContainer.new()
		artifact_rows.add_child(row)
		var description := Label.new()
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.text = "%s · %s to %s" % [str(transfer.get("label", transfer.get("id", "Artifact"))), str(transfer.get("from_side", "actor")), str(transfer.get("to_side", "target"))]
		row.add_child(description)
		var action := Button.new()
		action.text = tr("Transfer") if bool(transfer.get("allowed", false)) else tr("Unavailable")
		action.disabled = not bool(transfer.get("allowed", false))
		action.custom_minimum_size.y = 44
		action.pressed.connect(_transfer_artifact.bind(transfer))
		row.add_child(action)
		shell.track_action(action)
		if not bool(transfer.get("allowed", false)):
			var reason := Label.new()
			reason.text = str(transfer.get("reason", ""))
			reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			artifact_rows.add_child(reason)

func _add_side_button(side: String, parent: Container) -> void:
	var button := Button.new()
	button.text = tr("Actor") if side == "actor" else tr("Target")
	button.custom_minimum_size.y = 44
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.set_meta("side", side)
	button.pressed.connect(_select_side.bind(side))
	parent.add_child(button)
	shell.track_action(button)

func _side_summary(side: Dictionary) -> String:
	return "%s · %s · %s · %s" % [str(side.get("label", "Army")), str(side.get("strength", "—")), str(side.get("movement", "—")), str(side.get("capacity", "—"))]

func _select_side(side: String) -> void:
	fixture.active_side = side
	_render()

func _approach_selected(index: int) -> void:
	if index >= 0:
		fixture.meeting.destination = approach_picker.get_item_metadata(index)
		_render()

func _quantity_changed(_value: float) -> void:
	fixture.exchange.pending = true
	confirm_exchange.disabled = true
	exchange_preview_requested.emit(int(fixture.get("actor", {}).get("id", 0)), int(fixture.get("target", {}).get("id", 0)), _quantities())

func _quantities() -> Array:
	var transfers: Array = fixture.get("exchange", {}).get("transfers", [])
	var result: Array = []
	var input_index := 0
	for transfer: Dictionary in transfers:
		if str(transfer.get("from_side", "actor")) != str(fixture.get("active_side", "actor")):
			continue
		if input_index >= quantity_inputs.size():
			break
		result.append({"type": transfer.get("type", ""), "origin": transfer.get("origin", ""), "quantity": int(quantity_inputs[input_index].value), "from_side": transfer.get("from_side", "actor"), "to_side": transfer.get("to_side", "target")})
		input_index += 1
	return result

func _request_meeting() -> void:
	var actor_id := int(fixture.get("actor", {}).get("id", 0))
	var target_id := int(fixture.get("target", {}).get("id", 0))
	var meeting: Dictionary = fixture.get("meeting", {})
	var selected_contact := _selected_approach(meeting)
	if not selected_contact.is_empty() and int(selected_contact.get("cost", -1)) == 0:
		meeting_requested.emit(actor_id, target_id)
	elif bool(meeting.get("approach_available", false)) and not selected_contact.is_empty():
		approach_requested.emit(actor_id, target_id, selected_contact.tile)

func _selected_approach(meeting: Dictionary) -> Dictionary:
	var destination: Vector2i = meeting.get("destination", Vector2i.ZERO)
	for approach: Dictionary in meeting.get("approaches", []):
		if approach.get("tile") == destination:
			return approach
	if bool(meeting.get("can_meet", false)):
		return {"tile": destination, "cost": 0}
	if bool(meeting.get("approach_available", false)):
		return {"tile": destination, "cost": 1}
	return {}

func _confirm_exchange() -> void:
	if not confirm_exchange.disabled:
		troop_exchange_requested.emit(int(fixture.get("actor", {}).get("id", 0)), int(fixture.get("target", {}).get("id", 0)), _quantities())

func _transfer_artifact(transfer: Dictionary) -> void:
	artifact_exchange_requested.emit(int(fixture.get("actor", {}).get("id", 0)), int(fixture.get("target", {}).get("id", 0)),
		str(transfer.get("id", "")), int(transfer.get("from_hero_id", 0)), str(transfer.get("from_place", "backpack")),
		int(transfer.get("to_hero_id", 0)), str(transfer.get("to_place", "backpack")))

func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		_untrack_tree(child)
		parent.remove_child(child)
		child.queue_free()

func _untrack_tree(node: Node) -> void:
	if node is Control:
		shell.untrack_touch(node)
	for child: Node in node.get_children():
		_untrack_tree(child)
