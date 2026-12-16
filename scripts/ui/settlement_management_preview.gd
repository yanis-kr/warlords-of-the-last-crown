extends MarginContainer

## Fixture-driven settlement presentation. All legality, availability and
## opportunity state comes from the authoritative settlement preview.
signal tab_requested(tab: String)
signal side_requested(side: String)
signal recruit_all_requested(destination_kind: String, destination_id: int)
signal opportunity_requested(opportunity_id: String)
signal dismiss_opportunity_requested(opportunity_id: String)
signal end_turn_warning_requested(decision: String)

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const TABS := ["Troops", "Recruitment", "Construction", "Tavern"]

var shell: ResponsiveShell
var entity_label: Label
var sticky_summary: Label
var tab_bar: TabBar
var content_box: VBoxContainer
var side_option: OptionButton
var other_side_summary: Label
var opportunities_box: VBoxContainer
var fixture: Dictionary = {}

func _ready() -> void:
	shell = ResponsiveShell.new()
	add_child(shell)
	shell.heading.text = tr("Settlement Management")
	entity_label = Label.new()
	entity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shell.add_header(entity_label)
	sticky_summary = Label.new()
	sticky_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_header(sticky_summary)
	tab_bar = TabBar.new()
	for tab in TABS:
		tab_bar.add_tab(tr(tab))
	tab_bar.tab_changed.connect(_tab_changed)
	shell.add_header(tab_bar)
	shell.track_touch(tab_bar)
	content_box = VBoxContainer.new()
	content_box.add_theme_constant_override("separation", 8)
	shell.content.add_child(content_box)
	var sides_row := HBoxContainer.new()
	content_box.add_child(sides_row)
	side_option = OptionButton.new()
	side_option.item_selected.connect(_side_changed)
	sides_row.add_child(side_option)
	shell.track_action(side_option)
	other_side_summary = Label.new()
	other_side_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	other_side_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sides_row.add_child(other_side_summary)
	opportunities_box = VBoxContainer.new()
	content_box.add_child(opportunities_box)
	var cancel := Button.new()
	cancel.text = tr("Back")
	cancel.pressed.connect(func() -> void: end_turn_warning_requested.emit("back"))
	shell.add_action(cancel)
	var end_turn := Button.new()
	end_turn.text = tr("End Turn")
	end_turn.pressed.connect(func() -> void: end_turn_warning_requested.emit("end"))
	shell.add_action(end_turn)

func open_fixture(result: Dictionary) -> void:
	fixture = result.duplicate(true)
	_render()
	show()
	shell.content.scroll_vertical = 0

func update_fixture(result: Dictionary) -> void:
	fixture = result.duplicate(true)
	_render()

func _render() -> void:
	var settlement: Dictionary = fixture.get("settlement", {})
	entity_label.text = str(settlement.get("label", tr("Settlement")))
	var sides: Dictionary = fixture.get("sides", {})
	var garrison: Dictionary = sides.get("garrison", {})
	var visitor: Dictionary = sides.get("visitor", {})
	var reserves: Array = fixture.get("reserves", [])
	sticky_summary.text = tr("Garrison · %s  |  Visitor · %s  |  Unpurchased reserves · %d") % [
		str(garrison.get("summary", tr("empty"))),
	str(visitor.get("summary", tr("none"))), reserves.size(),
	]
	side_option.clear()
	side_option.add_item(tr("Garrison"))
	side_option.set_item_metadata(0, "garrison")
	if bool(visitor.get("present", false)):
		side_option.add_item(tr("Visiting Army"))
		side_option.set_item_metadata(1, "visitor")
	var active_side: String = str(fixture.get("active_side", "garrison"))
	for index in side_option.item_count:
		if str(side_option.get_item_metadata(index)) == active_side:
			side_option.select(index)
	other_side_summary.text = tr("Other side · %s") % str((visitor if active_side == "garrison" else garrison).get("summary", tr("none")))
	var selected_tab: String = str(fixture.get("active_tab", "Troops"))
	for index in TABS.size():
		if TABS[index] == selected_tab:
			tab_bar.current_tab = index
	_render_tab(selected_tab)
	_render_opportunities()
	var warning: Dictionary = fixture.get("end_turn_warning", {})
	var warning_open := bool(warning.get("open", false))
	for action: Button in shell.actions.get_children():
		action.visible = not warning_open or action.text in [tr("Back"), tr("End Turn")]
	if warning_open:
		_add_label(str(warning.get("message", tr("Optional city actions remain."))))
		for item in warning.get("items", []):
			_add_label("• " + str(item))

func _render_tab(tab: String) -> void:
	_clear_content()
	side_option.visible = tab == "Troops"
	other_side_summary.visible = tab == "Troops"
	match tab:
		"Troops":
			var side_key: String = str(fixture.get("active_side", "garrison"))
			var side: Dictionary = fixture.get("sides", {}).get(side_key, {})
			_add_label(str(side.get("label", tr("Garrison"))))
			for unit: Dictionary in side.get("troops", []):
				_add_label("%s · %s · %s" % [str(unit.get("label", tr("Troops"))), str(unit.get("quantity", 0)), str(unit.get("origin_summary", ""))])
		"Recruitment":
			_add_label(tr("Recruitment reserves"))
			for reserve: Dictionary in fixture.get("reserves", []):
				_add_label("%s · %s available" % [str(reserve.get("label", tr("Troops"))), str(reserve.get("available", 0))])
			for destination: Dictionary in fixture.get("recruitment_destinations", []):
				var button := Button.new()
				button.text = tr("Recruit All for %s") % str(destination.get("label", destination.get("kind", "")))
				button.pressed.connect(_request_recruit_all.bind(
					str(destination.get("kind", "")), int(destination.get("id", 0))))
				content_box.add_child(button)
				shell.track_action(button)
		"Construction":
			for building: Dictionary in fixture.get("construction", []):
				_add_label("%s · %s" % [str(building.get("label", tr("Building"))), str(building.get("status", ""))])
		"Tavern":
			var tavern: Dictionary = fixture.get("tavern", {})
			_add_label(str(tavern.get("summary", tr("No hero offers available."))))
			for hero: Dictionary in tavern.get("candidates", []):
				_add_label("%s · %s" % [str(hero.get("name", tr("Hero"))), str(hero.get("class", ""))])

func _render_opportunities() -> void:
	_clear_children(opportunities_box)
	for opportunity: Dictionary in fixture.get("opportunities", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		opportunities_box.add_child(row)
		var description := Label.new()
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var actionable := bool(opportunity.get("actionable", false))
		description.text = "%s  %s" % ["!" if actionable else "i", str(opportunity.get("label", ""))]
		row.add_child(description)
		if actionable:
			var manage := _row_button(row, tr("Manage"))
			manage.pressed.connect(_manage_opportunity.bind(str(opportunity.get("id", ""))))
			var dismiss := _row_button(row, tr("Later"))
			dismiss.pressed.connect(_dismiss_opportunity.bind(str(opportunity.get("id", ""))))

func _request_recruit_all(destination_kind: String, destination_id: int) -> void:
	recruit_all_requested.emit(destination_kind, destination_id)

func _manage_opportunity(opportunity_id: String) -> void:
	opportunity_requested.emit(opportunity_id)

func _dismiss_opportunity(opportunity_id: String) -> void:
	dismiss_opportunity_requested.emit(opportunity_id)

func _tab_changed(index: int) -> void:
	if index < 0 or index >= TABS.size():
		return
	fixture.active_tab = TABS[index]
	_render_tab(TABS[index])
	tab_requested.emit(TABS[index])

func _side_changed(index: int) -> void:
	if index < 0:
		return
	var side: String = str(side_option.get_item_metadata(index))
	fixture.active_side = side
	other_side_summary.text = tr("Other side · %s") % str(fixture.get("sides", {}).get("visitor" if side == "garrison" else "garrison", {}).get("summary", tr("none")))
	_render_tab("Troops")
	side_requested.emit(side)

func _row_button(parent: Container, label: String) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 44
	parent.add_child(button)
	shell.track_action(button)
	return button

func _add_label(text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content_box.add_child(label)

func _clear_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		_untrack_tree(child)
		parent.remove_child(child)
		child.queue_free()

func _clear_content() -> void:
	for child: Node in content_box.get_children():
		if child != side_option.get_parent() and child != opportunities_box:
			_untrack_tree(child)
			content_box.remove_child(child)
			child.queue_free()

func _untrack_tree(node: Node) -> void:
	if node is Control:
		shell.untrack_touch(node)
	for child: Node in node.get_children():
		_untrack_tree(child)
