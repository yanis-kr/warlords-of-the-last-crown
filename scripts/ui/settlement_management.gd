extends MarginContainer

## Settlement identity and roster are explicit: inspecting a remote city never
## changes the selected army or permits a remote troop transfer.
signal finished
signal presentation_changed
signal opportunities_changed

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const SettlementHeroTabs = preload("res://scripts/ui/settlement_hero_tabs.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Economy = preload("res://scripts/core/economy.gd")
const ConstructionPanel = preload("res://scripts/ui/construction_panel.gd")
const TavernPanel = preload("res://scripts/ui/tavern_panel.gd")
const RecruitmentPanel = preload("res://scripts/ui/recruitment_panel.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const CitySceneView = preload("res://scripts/ui/city_scene.gd")

var state
var gate := Vector2i(-1, -1)
var shell: ResponsiveShell
var tabs: TabBar
var navigation: HBoxContainer
var roster_carousel: ScrollContainer
var body: VBoxContainer
var summary: Label
var chips: HFlowContainer
var scene: CitySceneView
var construction_grid: Control
var picked_on_scene := false
var opportunity_details: Label
var dismiss_opportunities: Button
var slots: SettlementTroopSlots
var hero_tabs: SettlementHeroTabs
var quantity: QuantityPicker
var message: Label
var tab_details: Label
var construction_view: ConstructionPanel
var tavern_view: TavernPanel
var recruitment_view: RecruitmentPanel
var recruitment_actions: HBoxContainer
var confirm: Button
var accepted: Dictionary = {}
var batches: Dictionary = {}
var visitor_id := 0
var transfer_to_army := false
var discard_dialog: ConfirmationDialog
var pending_direction := 0

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    navigation = HBoxContainer.new()
    shell.add_header(navigation)
    var previous := Button.new()
    previous.text = "<"  # compact arrow like the mockup header; the full name stays for screen readers and tooltips
    previous.accessibility_name = tr("Previous City")
    previous.tooltip_text = tr("Previous City")
    previous.custom_minimum_size = Vector2(52, 44)
    UiStyle.steel_button(previous)
    previous.pressed.connect(_navigate.bind(-1))
    navigation.add_child(previous)
    shell.track_action(previous)
    shell.heading.reparent(navigation)
    shell.heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.heading.clip_text = true
    shell.heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    shell.heading.add_theme_color_override("font_color", Color("e9c46a"))
    var next := Button.new()
    next.text = ">"
    next.accessibility_name = tr("Next City")
    next.tooltip_text = tr("Next City")
    next.custom_minimum_size = Vector2(52, 44)
    UiStyle.steel_button(next)
    next.pressed.connect(_navigate.bind(1))
    navigation.add_child(next)
    shell.track_action(next)
    tabs = TabBar.new()
    for title: String in ["Troops", "Recruitment", "Construction", "Tavern"]:
        tabs.add_tab(tr(title))
    tabs.tab_changed.connect(_tab_changed)
    shell.add_header(tabs)
    shell.track_touch(tabs)
    body = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    shell.content.add_child(body)
    scene = CitySceneView.new()
    scene.name = "CityScene"
    scene.building_selected.connect(_building_tapped)
    body.add_child(scene)
    chips = HFlowContainer.new()
    chips.name = "CityChips"
    chips.add_theme_constant_override("h_separation", 6)
    chips.add_theme_constant_override("v_separation", 6)
    body.add_child(chips)
    summary = Label.new()
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_font_size_override("font_size", 12)
    summary.add_theme_color_override("font_color", Color("9fb0c4"))
    body.add_child(summary)
    opportunity_details = Label.new()
    opportunity_details.name = "SettlementOpportunityDetails"
    opportunity_details.accessibility_name = tr("Settlement actions and updates")
    opportunity_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(opportunity_details)
    dismiss_opportunities = Button.new()
    dismiss_opportunities.name = "DismissSettlementOpportunities"
    dismiss_opportunities.text = tr("Dismiss available actions")
    dismiss_opportunities.accessibility_description = tr("Dismisses this settlement's current actionable opportunities without ending the turn.")
    dismiss_opportunities.custom_minimum_size.y = 44
    dismiss_opportunities.pressed.connect(_dismiss_opportunities)
    body.add_child(dismiss_opportunities)
    shell.track_touch(dismiss_opportunities)
    quantity = QuantityPicker.new()
    quantity.min_value = 1
    quantity.set_idle(true)
    quantity.max_value = 9999
    quantity.value = 1
    quantity.prefix = tr("Quantity")
    quantity.value_changed.connect(func(_value: float) -> void: _clear_preview())
    body.add_child(quantity)
    shell.track_touch(quantity)
    slots = SettlementTroopSlots.new()
    slots.transfer_requested.connect(_preview_transfer)
    slots.selection_changed.connect(_clear_preview)
    slots.selection_changed.connect(func() -> void: presentation_changed.emit())  # keep the accessibility mirror current
    slots.selection_changed.connect(_limit_quantity)
    slots.recruitment_requested.connect(func() -> void: tabs.current_tab = 1)
    body.add_child(slots)
    slots.set_compact_switching(true)
    # Transfer controls come straight after the city scene; the long status text moves below them (#472).
    body.move_child(chips, scene.get_index() + 1)
    body.move_child(slots, chips.get_index() + 1)
    body.move_child(quantity, slots.get_index() + 1)
    hero_tabs = SettlementHeroTabs.new()
    hero_tabs.presentation_changed.connect(func() -> void: presentation_changed.emit())
    body.add_child(hero_tabs)
    body.move_child(summary, body.get_child_count() - 1)  # details trail the scene, garrison strip and visiting card
    tab_details = Label.new()
    tab_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(tab_details)
    construction_view = ConstructionPanel.new()
    body.add_child(construction_view)
    construction_view.done_button.hide()
    # The city scene is the building picker here; the card grid and dropdown would duplicate it.
    construction_view.building_option.hide()
    construction_grid = construction_view.cards["Barracks"].button.get_parent().get_parent()
    construction_grid.hide()
    construction_view.get_child(0).custom_minimum_size.x = 0
    construction_view.summary.custom_minimum_size.x = 0
    construction_view.start_button.pressed.connect(_refresh)
    construction_view.presentation_changed.connect(func() -> void: presentation_changed.emit())
    construction_view.hide()
    tavern_view = TavernPanel.new()
    body.add_child(tavern_view)
    tavern_view.presentation_changed.connect(func() -> void: presentation_changed.emit())
    tavern_view.done.hide()
    tavern_view.get_child(0).custom_minimum_size.x = 288  # wide enough for the candidate rows; fits a 320 px phone
    tavern_view.summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tavern_view.recruit_button.pressed.connect(_refresh)
    tavern_view.hide()
    recruitment_view = RecruitmentPanel.new()
    add_child(recruitment_view)
    recruitment_view.summary.custom_minimum_size.x = 0
    recruitment_view.box.reparent(body)
    recruitment_actions = recruitment_view.shell.actions
    recruitment_actions.reparent(shell.column)
    shell.column.move_child(recruitment_actions, shell.actions.get_index())
    recruitment_view.done.hide()
    recruitment_view.recruit_all_panel.reparent(self)
    recruitment_view.recruit_all_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    recruitment_view.bulk_opened.connect(func() -> void:
        shell.hide()
        presentation_changed.emit())
    recruitment_view.bulk_closed.connect(func() -> void:
        shell.show()
        presentation_changed.emit())
    recruitment_view.recruit_all_panel.presentation_changed.connect(func() -> void: presentation_changed.emit())
    recruitment_view.purchase_completed.connect(_refresh)
    recruitment_view.hide()
    recruitment_view.box.hide()
    recruitment_actions.hide()
    message = Label.new()
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    shell.add_footer(message)
    var back := Button.new()
    back.text = tr("Back")
    back.pressed.connect(func() -> void: finished.emit())
    shell.add_action(back)
    confirm = Button.new()
    confirm.text = tr("Confirm transfer")
    confirm.pressed.connect(_confirm_transfer)
    shell.add_action(confirm)
    discard_dialog = ConfirmationDialog.new()
    discard_dialog.title = tr("Discard transfer preview?")
    discard_dialog.dialog_text = tr("Changing cities discards the unconfirmed transfer.")
    discard_dialog.ok_button_text = tr("Discard")
    discard_dialog.get_ok_button().custom_minimum_size = Vector2(84, 44)
    discard_dialog.get_cancel_button().custom_minimum_size = Vector2(84, 44)
    discard_dialog.confirmed.connect(_discard_and_navigate)
    add_child(discard_dialog)

func open(game_state, tile: Vector2i) -> void:
    state = game_state
    gate = tile
    _clear_preview()
    slots.clear_selection()
    _refresh()
    show()
    shell.content.scroll_vertical = 0
    presentation_changed.emit()

func attach_roster_carousel(carousel: ScrollContainer) -> void:
    if not is_instance_valid(carousel) or shell == null:
        return
    roster_carousel = carousel
    if carousel.get_parent() != body:
        var previous_parent := carousel.get_parent()
        if previous_parent != null:
            previous_parent.remove_child(carousel)
        body.add_child(carousel)
    carousel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    carousel.offset_left = 0.0
    carousel.offset_top = 0.0
    carousel.offset_right = 0.0
    carousel.offset_bottom = 0.0
    carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    carousel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    carousel.custom_minimum_size = Vector2(0, 84)
    # Keep the city tabs in their established upper strip for touch controls;
    # place roster navigation at the top of the scrollable management content.
    body.move_child(carousel, summary.get_index())  # after the castle, garrison strip and visiting card (#472)

func detach_roster_carousel() -> void:
    if not is_instance_valid(roster_carousel):
        return
    if roster_carousel.get_parent() == body:
        body.remove_child(roster_carousel)
    roster_carousel = null

func _refresh() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        shell.heading.text = tr("Settlement unavailable")
        shell.heading.tooltip_text = ""
        summary.text = tr("This settlement is no longer available.")
        slots.hide()
        hero_tabs.hide()
        quantity.hide()
        recruitment_view.box.hide()
        recruitment_actions.hide()
        tab_details.hide()
        construction_view.hide()
        tavern_view.hide()
        confirm.hide()
        opportunity_details.hide()
        dismiss_opportunities.hide()
        return
    shell.heading.text = state.settlement_name(city)
    shell.heading.tooltip_text = shell.heading.text
    visitor_id = state.visiting_army_id(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
    var visitor_troops: Dictionary = visitor.get("troops", {})
    var garrison: Dictionary = city.get("garrison", {})
    scene.show_city(city)
    _update_summary()
    slots.set_transfer_available(not visitor.is_empty())
    slots.show_rosters(visitor_troops, garrison, state.army_origins(visitor) if not visitor.is_empty() else {}, state.garrison_origins(city))
    var troop_names := PackedStringArray()
    var visitor_origins: Dictionary = state.army_origins(visitor) if not visitor.is_empty() else {}
    for troop: String in visitor_troops.keys():
        var cohort: Dictionary = visitor_origins.get(troop, {})
        var origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        troop_names.append("%d %s" % [visitor_troops[troop], (SettlementSummary.cohort_name(troop, origin) if not origin.is_empty() else troop.capitalize()).to_upper()])
    hero_tabs.show_heroes(visitor.get("heroes", []), city.get("civilization", "Human"), " · ".join(troop_names))
    slots.show_reserves(city.get("production", {}), city.civilization, Economy.is_occupied(city))
    _apply_tab()
    opportunities_changed.emit()
    presentation_changed.emit()

func _update_summary() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var current_visitor: int = state.visiting_army_id(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(current_visitor, {})
    var lines := PackedStringArray([tr("%s\nGarrison · %d / %d leadership  |  Visiting army · %s") % [
        state.settlement_name(city), Movement.leadership_used(city.get("garrison", {})), city.garrison_capacity,
        tr("none") if visitor.is_empty() else str(Movement.leadership_used(visitor.get("troops", {}))) + " / " + str(state.leadership(visitor)),
    ]])
    lines.append_array(SettlementSummary.development(city, state.day))
    lines.append_array(SettlementSummary.stock(city))
    var defense: Dictionary = state.settlement_defense_strength(state.player, gate, state.player)
    if defense.get("available", false):
        lines.append(tr("Defense strength · %d") % defense.value)
    var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, city)
    if opportunity.get("available", false):
        lines.append(tr("City opportunities · %d available") % opportunity.get("actionable", []).size())
    _update_opportunity_details(city, opportunity)
    _show_chips(city, visitor, defense)
    summary.text = "\n".join(lines)

## Status chips under the city scene: garrison and visitor leadership, defense, income (#472).
func _show_chips(city: Dictionary, visitor: Dictionary, defense: Dictionary) -> void:
    for child: Node in chips.get_children():
        chips.remove_child(child)
        child.queue_free()
    _add_chip(tr("Garrison"), "%d / %d" % [Movement.leadership_used(city.get("garrison", {})), city.garrison_capacity])
    _add_chip(tr("Visiting army"), tr("none") if visitor.is_empty() else "%d / %d" % [
        Movement.leadership_used(visitor.get("troops", {})), state.leadership(visitor)])
    if defense.get("available", false):
        _add_chip(tr("Defense"), str(defense.value))
    for line: String in SettlementSummary.development(city, state.day):
        if line.begins_with("Income"):
            _add_chip(tr("Income"), line.get_slice("·", 1).strip_edges())

func _add_chip(caption: String, value: String) -> void:
    var panel := PanelContainer.new()
    var frame := StyleBoxFlat.new()
    frame.bg_color = Color("101b2b")
    frame.border_color = Color("8d7a4a")
    frame.set_border_width_all(1)
    frame.set_corner_radius_all(8)
    frame.content_margin_left = 8
    frame.content_margin_right = 8
    frame.content_margin_top = 3
    frame.content_margin_bottom = 3
    panel.add_theme_stylebox_override("panel", frame)
    var label := Label.new()
    label.text = "%s  %s" % [caption, value]
    label.add_theme_font_size_override("font_size", 13)
    label.add_theme_color_override("font_color", Color("e9c46a"))
    label.accessibility_name = "%s %s" % [caption, value]
    panel.add_child(label)
    chips.add_child(panel)

func _update_opportunity_details(city: Dictionary, opportunity: Dictionary) -> void:
    dismiss_opportunities.visible = opportunity.get("available", false)
    var actionable: Array = opportunity.get("actionable", [])
    dismiss_opportunities.disabled = actionable.is_empty()
    var lines := PackedStringArray()
    if not actionable.is_empty():
        lines.append(tr("Available actions · %d") % actionable.size())
        var kinds := {}
        for key: String in actionable:
            if key.begins_with("build:"):
                kinds["Construction"] = true
            elif key == "tavern":
                kinds["Tavern"] = true
            elif key.begins_with("garrison:"):
                kinds["Garrison recruitment"] = true
            elif key.begins_with("visitor:"):
                kinds["Visiting army recruitment"] = true
        var kind_names: Array = kinds.keys()
        kind_names.sort()
        for kind: String in kind_names:
            lines.append("• " + tr(kind))
    if opportunity.get("empty_garrison", false):
        lines.append(tr("Advisory · Settlement garrison is empty"))
    var updates: Dictionary = opportunity.get("updates", {})
    if updates.has("building"):
        lines.append(tr("Turn update · Completed %s") % str(updates.building))
    if updates.has("recruit"):
        lines.append(tr("Turn update · %s recruited") % str(updates.recruit))
    var restocked: Variant = updates.get("restocked", [])
    if not restocked.is_empty():
        var troop_names := PackedStringArray()
        for troop: String in restocked:
            troop_names.append(SettlementSummary.troop_name(troop, city.civilization))
        lines.append(tr("Turn update · Restocked %s") % ", ".join(troop_names))
    opportunity_details.text = "\n".join(lines)
    opportunity_details.visible = not lines.is_empty()

func _dismiss_opportunities() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, city)
    if opportunity.get("actionable", []).is_empty():
        _refresh()
        return
    state.actions.dismiss_city(state, state.player, city)
    _refresh()

func _apply_tab() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var troops := tabs.current_tab == 0
    if troops:
        _update_summary()
    else:
        summary.hide()
        opportunity_details.hide()
        dismiss_opportunities.hide()
    summary.visible = troops
    if is_instance_valid(roster_carousel):
        roster_carousel.visible = troops
    slots.visible = troops
    scene.visible = troops  # the castle is the Troops hub; other tabs open straight onto their own panel
    chips.visible = troops
    hero_tabs.visible = troops
    quantity.visible = troops
    confirm.visible = troops
    confirm.disabled = accepted.is_empty()
    recruitment_view.box.hide()
    recruitment_actions.hide()
    tab_details.visible = tabs.current_tab == 3
    construction_view.hide()
    tavern_view.hide()
    match tabs.current_tab:
        1:
            recruitment_view.open(state, gate)
            recruitment_view.hide()
            recruitment_view.box.show()
            recruitment_actions.show()
        2:
            construction_view.open(state, city)
            # Opened from the tab strip the castle is not on screen, so the building cards pick the building.
            construction_grid.visible = not picked_on_scene
            picked_on_scene = false
        3:
            if city.get("buildings", {}).has("Tavern"):
                tab_details.hide()
                tavern_view.open(state, gate)
            else:
                tab_details.text = tr("No tavern is available here.")

func _building_tapped(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    if building == "Tavern" and scene.status_of(building) == "built":
        tabs.current_tab = 3
        return
    picked_on_scene = true
    tabs.current_tab = 2
    construction_view._select_building(building)

func _tab_changed(_index: int) -> void:
    shell.show()
    recruitment_view.recruit_all_panel.hide()
    _clear_preview()
    if state != null:
        _apply_tab()
    presentation_changed.emit()

func _navigate(direction: int) -> void:
    if not accepted.is_empty():
        pending_direction = direction
        discard_dialog.popup_centered()
        return
    _change_city(direction)

func _discard_and_navigate() -> void:
    var direction := pending_direction
    pending_direction = 0
    _change_city(direction)

func _change_city(direction: int) -> void:
    var next: Variant = state.navigate_settlement(state.player, gate, direction)
    if next is Vector2i:
        gate = next
        _clear_preview()
        slots.clear_selection()
        _refresh()
        shell.content.scroll_vertical = 0

func _preview_transfer(troop: String, to_army: bool) -> void:
    _clear_preview()
    var city: Dictionary = state.settlement_at(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
    if city.is_empty() or visitor.is_empty() or state.visiting_army_id(gate) != visitor_id:
        message.text = tr("The visiting army is no longer available.")
        _refresh()
        return
    var source: Dictionary = state.garrison_origins(city) if to_army else state.army_origins(visitor)
    var available: int = (city.garrison if to_army else visitor.troops).get(troop, 0)
    var count := int(quantity.value)
    if count > available:
        message.text = tr("Only %d are available in the selected source.") % available
        return
    batches = TroopRoster.select_counts(source, {troop: count})
    transfer_to_army = to_army
    var preview: Dictionary = state.preview_garrison_transfer(state.player, visitor_id, gate, to_army, batches)
    if not preview.get("available", false):
        message.text = tr("Transfer unavailable: %s") % str(preview.get("reason", "unavailable"))
        return
    accepted = preview
    message.text = tr("Move %d %s to %s?") % [count, troop.capitalize(), tr("visiting army") if to_army else tr("garrison")]
    confirm.disabled = false
    presentation_changed.emit()

func _confirm_transfer() -> void:
    if accepted.is_empty():
        return
    var result: Dictionary = state.transfer_garrison(state.player, visitor_id, gate, transfer_to_army, batches, accepted)
    _clear_preview()
    slots.clear_selection()
    _refresh()
    message.text = tr("Troops transferred.") if result.get("success", false) else tr("Transfer unavailable: %s") % str(result.get("reason", "unavailable"))

func _clear_preview() -> void:
    accepted.clear()
    batches.clear()
    if confirm != null:
        confirm.disabled = true
    if message != null:
        message.text = ""

## Cap the quantity picker at what the selected stack holds (#473).
func _limit_quantity() -> void:
    if slots.selected_troop.is_empty():
        quantity.set_idle(true)
        quantity.set_available(9999)
        return
    var city: Dictionary = state.settlement_at(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
    var source: Dictionary = visitor.get("troops", {}) if slots.selected_from_army else city.get("garrison", {})
    quantity.set_idle(false)
    quantity.set_available(int(source.get(slots.selected_troop, 1)))
