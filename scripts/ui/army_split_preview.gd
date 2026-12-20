extends MarginContainer
const ChoiceStrip = preload("res://scripts/ui/choice_strip.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")

## Presentation for the authoritative preview_split contract. This component
## never computes a legal allocation or mutates campaign state.
signal preview_requested(source_id: int, departing_hero_ids: Array, troop_origin_quantities: Dictionary, destination_id: int)
signal auto_balance_requested(source_id: int, departing_hero_ids: Array, destination_id: int)
signal fill_requested(source_id: int, departing_hero_ids: Array, destination_id: int, side: String)
signal split_requested(source_id: int, departing_hero_ids: Array, troop_origin_quantities: Dictionary, destination_id: int)
signal canceled

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")

var shell: ResponsiveShell
var source_label: Label
var left_button: Button
var right_button: Button
var other_summary: Label
var side_summary: Label
var destination_option: ChoiceStrip
var hero_rows: VBoxContainer
var allocation_rows: VBoxContainer
var reason_label: Label
var confirm_button: Button
var allocation_inputs: Dictionary = {}
var hero_inputs: Dictionary = {}
var fixture: Dictionary = {}
var draft_allocations: Dictionary = {}

func _ready() -> void:
	shell = ResponsiveShell.new()
	add_child(shell)
	shell.heading.text = tr("Split Army")
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	shell.content.add_child(body)
	source_label = Label.new()
	source_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(source_label)
	var sides := HBoxContainer.new()
	body.add_child(sides)
	left_button = Button.new()
	left_button.text = tr("Left")
	left_button.pressed.connect(_show_left)
	sides.add_child(left_button)
	shell.track_action(left_button)
	right_button = Button.new()
	right_button.text = tr("Right")
	right_button.pressed.connect(_show_right)
	sides.add_child(right_button)
	shell.track_action(right_button)
	other_summary = Label.new()
	other_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(other_summary)
	side_summary = Label.new()
	side_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(side_summary)
	var destination_heading := Label.new()
	destination_heading.text = tr("Destination")
	body.add_child(destination_heading)
	destination_option = ChoiceStrip.new()
	destination_option.item_selected.connect(_destination_changed)
	body.add_child(destination_option)
	shell.track_touch(destination_option)
	var heroes_heading := Label.new()
	heroes_heading.text = tr("Heroes departing")
	body.add_child(heroes_heading)
	hero_rows = VBoxContainer.new()
	body.add_child(hero_rows)
	var allocation_heading := Label.new()
	allocation_heading.text = tr("Troops by origin")
	body.add_child(allocation_heading)
	allocation_rows = VBoxContainer.new()
	body.add_child(allocation_rows)
	var utility_actions := HBoxContainer.new()
	body.add_child(utility_actions)
	_add_button(utility_actions, tr("Auto-balance"), _auto_balance)
	_add_button(utility_actions, tr("Fill Left"), _fill_left)
	_add_button(utility_actions, tr("Fill Right"), _fill_right)
	reason_label = Label.new()
	reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(reason_label)
	var cancel_button := Button.new()
	cancel_button.text = tr("Cancel")
	cancel_button.pressed.connect(func() -> void: canceled.emit())
	shell.add_action(cancel_button)
	confirm_button = Button.new()
	confirm_button.text = tr("Confirm Split")
	confirm_button.pressed.connect(_confirm)
	shell.add_action(confirm_button)

func open_preview(preview_result: Dictionary) -> void:
	fixture = preview_result.duplicate(true)
	_render()
	show()
	shell.content.scroll_vertical = 0

func update_preview(preview_result: Dictionary) -> void:
	fixture = preview_result.duplicate(true)
	_render()

func _render() -> void:
	var source: Dictionary = fixture.get("source", {})
	source_label.text = tr("Source · %s") % str(source.get("label", "Army"))
	destination_option.clear()
	for destination: Dictionary in fixture.get("destinations", []):
		destination_option.add_item(str(destination.get("label", "Unavailable")))
		destination_option.set_item_metadata(destination_option.item_count - 1, int(destination.get("id", 0)))
	var selected_destination := int(fixture.get("selected_destination_id", 0))
	for index in destination_option.item_count:
		if int(destination_option.get_item_metadata(index)) == selected_destination:
			destination_option.select(index)
	_build_heroes(source.get("heroes", []))
	draft_allocations = fixture.get("preview", {}).get("allocations", {}).duplicate(true)
	_build_allocations(source.get("troops", []), draft_allocations)
	_refresh_side_labels()
	var result: Dictionary = fixture.get("preview", {})
	var errors: Array = result.get("reasons", [])
	reason_label.text = "\n".join(PackedStringArray(errors))
	reason_label.visible = not errors.is_empty()
	confirm_button.disabled = not bool(result.get("valid", false)) or bool(fixture.get("pending", false))

func _build_heroes(heroes: Array) -> void:
	for existing: Control in hero_inputs.values():
		shell.untrack_touch(existing)
	_clear_children(hero_rows)
	hero_inputs.clear()
	var selected_ids: Array = fixture.get("departing_hero_ids", [])
	for hero: Dictionary in heroes:
		var choice := CheckButton.new()
		choice.text = str(hero.get("label", "Hero"))
		choice.button_pressed = int(hero.get("id", 0)) in selected_ids
		choice.disabled = not bool(hero.get("can_depart", true))
		choice.toggled.connect(_hero_changed)
		hero_rows.add_child(choice)
		shell.track_action(choice)
		hero_inputs[int(hero.get("id", 0))] = choice

func _build_allocations(troops: Array, allocations: Dictionary) -> void:
	for existing: Control in allocation_inputs.values():
		shell.untrack_touch(existing)
	_clear_children(allocation_rows)
	allocation_inputs.clear()
	for troop: Dictionary in troops:
		var type_id: String = str(troop.get("type", ""))
		var heading := Label.new()
		heading.text = str(troop.get("label", type_id))
		allocation_rows.add_child(heading)
		var origins: Dictionary = troop.get("origins", {})
		var split_origins: Dictionary = allocations.get(type_id, {})
		var active_side: String = str(fixture.get("active_side", "left"))
		for origin: String in origins:
			var quantity_row := HBoxContainer.new()
			allocation_rows.add_child(quantity_row)
			var label := Label.new()
			label.text = tr("%s · %s") % [origin, tr("Stays") if active_side == "left" else tr("Departs")]
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			quantity_row.add_child(label)
			var amount := QuantityPicker.new()
			amount.compact = true
			amount.min_value = 0
			amount.max_value = int(origins[origin])
			var departing := clampi(int(split_origins.get(origin, 0)), 0, int(amount.max_value))
			amount.value = int(amount.max_value) - departing if active_side == "left" else departing
			amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			amount.value_changed.connect(_allocation_changed)
			quantity_row.add_child(amount)
			shell.track_touch(amount)
			allocation_inputs["%s|%s" % [type_id, origin]] = amount

func _refresh_side_labels() -> void:
	var result: Dictionary = fixture.get("preview", {})
	var sides: Dictionary = result.get("sides", {})
	var left: Dictionary = sides.get("left", {})
	var right: Dictionary = sides.get("right", {})
	var active: String = str(fixture.get("active_side", "left"))
	var current: Dictionary = left if active == "left" else right
	var other: Dictionary = right if active == "left" else left
	left_button.button_pressed = active == "left"
	right_button.button_pressed = active == "right"
	side_summary.text = _side_text(current)
	other_summary.text = tr("Other side · %s") % _side_text(other)

func _side_text(side: Dictionary) -> String:
	return tr("%s · %s · capacity %s") % [
		str(side.get("label", "Army")),
	str(side.get("heroes", "")),
	str(side.get("used_capacity", "—")),
	]

func _hero_changed(_pressed: bool) -> void:
	_request_preview()

func _allocation_changed(_value: float) -> void:
	_request_preview()

func _destination_changed(_index: int) -> void:
	_request_preview()

func _request_preview() -> void:
	fixture.pending = true
	confirm_button.disabled = true
	preview_requested.emit(
		int(fixture.get("source", {}).get("id", 0)),
		_selected_heroes(),
		_selected_allocations(),
		_selected_destination(),
	)

func _auto_balance() -> void:
	auto_balance_requested.emit(
		int(fixture.get("source", {}).get("id", 0)), _selected_heroes(), _selected_destination(),
	)

func _fill_left() -> void:
	fill_requested.emit(int(fixture.get("source", {}).get("id", 0)),
		_selected_heroes(), _selected_destination(), "left")

func _fill_right() -> void:
	fill_requested.emit(int(fixture.get("source", {}).get("id", 0)),
		_selected_heroes(), _selected_destination(), "right")

func _selected_heroes() -> Array:
	var selected: Array = []
	for hero_id: int in hero_inputs:
		if hero_inputs[hero_id].button_pressed:
			selected.append(hero_id)
	selected.sort()
	return selected

func _selected_allocations() -> Dictionary:
	var allocations: Dictionary = {}
	for key: String in allocation_inputs:
		var parts := key.split("|", false, 1)
		if not allocations.has(parts[0]):
			allocations[parts[0]] = {}
		var amount := int(allocation_inputs[key].value)
		if str(fixture.get("active_side", "left")) == "left":
			amount = int(allocation_inputs[key].max_value) - amount
		allocations[parts[0]][parts[1]] = amount
	return allocations

func _selected_destination() -> int:
	if destination_option.selected < 0:
		return 0
	return int(destination_option.get_selected_metadata())

func _confirm() -> void:
	if confirm_button.disabled:
		return
	split_requested.emit(int(fixture.get("source", {}).get("id", 0)),
		_selected_heroes(), _selected_allocations(), _selected_destination())

func _show_left() -> void:
	draft_allocations = _selected_allocations()
	fixture.active_side = "left"
	_build_allocations(fixture.get("source", {}).get("troops", []), draft_allocations)
	_refresh_side_labels()

func _show_right() -> void:
	draft_allocations = _selected_allocations()
	fixture.active_side = "right"
	_build_allocations(fixture.get("source", {}).get("troops", []), draft_allocations)
	_refresh_side_labels()

func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _add_button(parent: Container, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	shell.track_action(button)
