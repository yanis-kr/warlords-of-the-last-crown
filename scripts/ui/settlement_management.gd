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
const GarrisonStrip = preload("res://scripts/ui/garrison_strip.gd")
const ICON_GOLD = preload("res://assets/ui/hud-gold.svg")
const ICON_CROWN = preload("res://assets/ui/hud-crown.svg")
const RECRUITING_BUILDINGS := ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop"]

## The two arrows between the Move troops cards; the one pointing at the destination is lit.
class TransferArrows extends Control:
    var down_active := false
    var up_active := false

    func _init() -> void:
        custom_minimum_size = Vector2(0, 40)
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var middle := size.x / 2.0
        var y := size.y / 2.0
        var lit := Color("e9c46a")
        var dim := Color("e9c46a", 0.35)
        draw_colored_polygon(PackedVector2Array([Vector2(middle - 40, y - 12), Vector2(middle - 58, y + 12), Vector2(middle - 22, y + 12)]), lit if up_active else dim)
        draw_colored_polygon(PackedVector2Array([Vector2(middle + 40, y + 12), Vector2(middle + 22, y - 12), Vector2(middle + 58, y - 12)]), lit if down_active else dim)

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
var back_button: Button
var close_button: Button
var info_bar: HBoxContainer
var info_gold: Label
var info_tier: Label
var info_income: Label
var strip: GarrisonStrip
var hub_note: Label
var sheet: PanelContainer
var sheet_selected: Label
var sheet_amount: Label
var sheet_arrows: TransferArrows
var cancel_transfer: Button
var dismiss_available := false
var sub_card: PanelContainer
const SUB_SHEET_TITLES := ["", "Recruitment", "Construction", "Tavern"]
const PRIMARY_ACTIONS := ["Buy for", "Start Construction", "Hire", "Recruit All"]

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    navigation = HBoxContainer.new()
    shell.add_header(navigation)
    back_button = _header_button("back", tr("Back"))
    back_button.name = "CityBack"
    back_button.pressed.connect(_back)
    navigation.add_child(back_button)
    var previous := Button.new()
    previous.text = "<"  # compact arrow like the mockup header; the full name stays for screen readers and tooltips
    previous.accessibility_name = tr("Previous City")
    previous.tooltip_text = tr("Previous City")
    previous.custom_minimum_size = Vector2(52, 44)
    UiStyle.steel_button(previous)
    previous.pressed.connect(_navigate.bind(-1))
    navigation.add_child(previous)
    shell.track_action(previous)
    previous.hide()  # the mockup header is back and close only; other cities open from the map ribbon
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
    next.hide()
    close_button = _header_button("close", tr("Close"))
    close_button.name = "CityClose"
    close_button.pressed.connect(func() -> void: finished.emit())
    navigation.add_child(close_button)
    _build_info_bar()
    tabs = TabBar.new()
    for title: String in ["Troops", "Recruitment", "Construction", "Tavern"]:
        tabs.add_tab(tr(title))
    tabs.tab_changed.connect(_tab_changed)
    shell.add_header(tabs)
    shell.track_touch(tabs)
    tabs.hide()  # the castle's plots open recruitment, construction and the Tavern (approved mockup)
    body = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
    dismiss_opportunities.text = tr("Not now")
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
    quantity.value_changed.connect(func(_value: float) -> void: _auto_preview())
    body.add_child(quantity)
    shell.track_touch(quantity)
    slots = SettlementTroopSlots.new()
    slots.transfer_requested.connect(_preview_transfer)
    slots.selection_changed.connect(_clear_preview)
    slots.selection_changed.connect(func() -> void: presentation_changed.emit())  # keep the accessibility mirror current
    slots.selection_changed.connect(_limit_quantity)
    slots.selection_changed.connect(_auto_preview)
    slots.recruitment_requested.connect(func() -> void: tabs.current_tab = 1)
    body.add_child(slots)
    slots.set_compact_switching(true)
    # Transfer controls come straight after the city scene; the long status text moves below them (#472).
    body.move_child(chips, scene.get_index() + 1)
    body.move_child(slots, chips.get_index() + 1)
    body.move_child(quantity, slots.get_index() + 1)
    hero_tabs = SettlementHeroTabs.new()
    hero_tabs.presentation_changed.connect(func() -> void: presentation_changed.emit())
    hero_tabs.transfer_pressed.connect(func() -> void: _open_transfer())
    body.add_child(hero_tabs)
    strip = GarrisonStrip.new()
    strip.stack_pressed.connect(func(troop: String) -> void: _open_transfer(troop, false))
    body.add_child(strip)
    body.move_child(strip, hero_tabs.get_index())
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
    sub_card = PanelContainer.new()
    sub_card.name = "BuildingSheet"
    sub_card.add_theme_stylebox_override("panel", _card_style())
    body.add_child(sub_card)
    var sub_box := VBoxContainer.new()
    sub_box.add_theme_constant_override("separation", 8)
    sub_card.add_child(sub_box)
    for sub_view: Control in [tab_details, construction_view, tavern_view, recruitment_view.box]:
        sub_view.reparent(sub_box)
    dismiss_opportunities.reparent(sub_box)  # a quiet button at the foot of the sheet, not a bar above it
    sub_card.hide()
    hub_note = Label.new()
    hub_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hub_note.hide()
    shell.add_footer(hub_note)
    shell.actions.hide()  # navigation lives in the header; the transfer sheet owns Cancel and Move
    message = Label.new()
    message.name = "TransferSummary"
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    confirm = Button.new()
    confirm.name = "ConfirmTransfer"
    confirm.text = tr("Move troops")
    confirm.pressed.connect(_confirm_transfer)
    _build_transfer_sheet()
    discard_dialog = ConfirmationDialog.new()
    discard_dialog.title = tr("Discard transfer preview?")
    discard_dialog.dialog_text = tr("Changing cities discards the unconfirmed transfer.")
    discard_dialog.ok_button_text = tr("Discard")
    discard_dialog.get_ok_button().custom_minimum_size = Vector2(84, 44)
    discard_dialog.get_cancel_button().custom_minimum_size = Vector2(84, 44)
    discard_dialog.confirmed.connect(_discard_and_navigate)
    add_child(discard_dialog)

func _header_button(kind: String, accessible: String) -> Button:
    var button := Button.new()
    button.icon = UiStyle.glyph(kind)
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.accessibility_name = accessible
    button.tooltip_text = accessible
    button.custom_minimum_size = Vector2(56, 44)
    UiStyle.keep_touch_height(button, 44.0, true)
    UiStyle.steel_button(button)
    shell.track_action(button)
    return button

## Gold, settlement tier and daily income under the heading, as in the approved City Details mockup (#472).
func _build_info_bar() -> void:
    info_bar = HBoxContainer.new()
    info_bar.name = "CityInfoBar"
    info_bar.add_theme_constant_override("separation", 8)
    shell.add_header(info_bar)
    info_bar.add_child(_info_icon(ICON_GOLD))
    info_gold = Label.new()
    info_gold.add_theme_font_size_override("font_size", 22)
    info_gold.add_theme_color_override("font_color", Color("f1d8a1"))
    info_bar.add_child(info_gold)
    info_bar.add_child(_info_icon(ICON_CROWN))
    info_tier = Label.new()
    info_tier.add_theme_font_size_override("font_size", 22)
    info_bar.add_child(info_tier)
    info_income = Label.new()
    info_income.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    info_income.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    info_income.add_theme_font_size_override("font_size", 16)
    info_income.add_theme_color_override("font_color", Color("9fb0c4"))
    info_bar.add_child(info_income)

func _info_icon(texture: Texture2D) -> TextureRect:
    var icon := TextureRect.new()
    icon.texture = texture
    icon.custom_minimum_size = Vector2(28, 28)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _update_info_bar(city: Dictionary) -> void:
    info_gold.text = str(state.factions[state.player].gold)
    var tier := "Castle"
    if state.hamlets.has(city.tile):
        tier = "Town" if not city.get("buildings", []).is_empty() else "Village"
    info_tier.text = tr(tier)
    info_income.text = tr("+%d GOLD / DAY") % Economy.settlement_income(city)
    if Economy.is_occupied(city):
        info_income.text = tr("OCCUPIED · DAY %d") % Economy.resume_day(city, state.day)

func _card_style() -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color("14233a")
    box.border_color = Color("8d7a4a")
    box.set_border_width_all(2)
    box.set_corner_radius_all(14)
    box.set_content_margin_all(12)
    return box

## The Move troops sheet (#473): two cards, the quantity, a live summary and Cancel / Move, over the city screen.
func _build_transfer_sheet() -> void:
    sheet = PanelContainer.new()
    sheet.name = "TransferSheet"
    sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var backdrop := StyleBoxFlat.new()
    backdrop.bg_color = Color("0b1422")
    sheet.add_theme_stylebox_override("panel", backdrop)
    sheet.hide()
    add_child(sheet)
    var inset := MarginContainer.new()
    for side: String in ["left", "top", "right", "bottom"]:
        inset.add_theme_constant_override("margin_" + side, 12)
    sheet.add_child(inset)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 10)
    inset.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var sheet_back := _header_button("back", tr("Cancel move"))
    sheet_back.name = "TransferBack"
    sheet_back.pressed.connect(_close_sheet)
    header.add_child(sheet_back)
    var title := Label.new()
    title.text = tr("Move troops")
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    title.add_theme_color_override("font_color", Color("e9c46a"))
    header.add_child(title)
    var sheet_close := _header_button("close", tr("Close"))
    sheet_close.name = "TransferClose"
    sheet_close.pressed.connect(_close_sheet)
    header.add_child(sheet_close)
    slots.get_parent().remove_child(slots)
    slots.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    column.add_child(slots)
    slots.rosters.add_theme_constant_override("separation", 6)
    slots.set_sheet_mode(true)
    var garrison_card := PanelContainer.new()
    garrison_card.name = "GarrisonCard"
    garrison_card.add_theme_stylebox_override("panel", _card_style())
    slots.rosters.add_child(garrison_card)
    slots.garrison_column.reparent(garrison_card)
    sheet_arrows = TransferArrows.new()
    slots.rosters.add_child(sheet_arrows)
    var army_card := PanelContainer.new()
    army_card.name = "ArmyCard"
    army_card.add_theme_stylebox_override("panel", _card_style())
    slots.rosters.add_child(army_card)
    slots.army_column.reparent(army_card)
    var picker_card := PanelContainer.new()
    picker_card.add_theme_stylebox_override("panel", _card_style())
    column.add_child(picker_card)
    var picker_box := VBoxContainer.new()
    picker_box.add_theme_constant_override("separation", 8)
    picker_card.add_child(picker_box)
    var picker_heading := HBoxContainer.new()
    picker_box.add_child(picker_heading)
    sheet_selected = Label.new()
    sheet_selected.name = "TransferSelected"
    sheet_selected.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sheet_selected.add_theme_font_size_override("font_size", 20)
    picker_heading.add_child(sheet_selected)
    sheet_amount = Label.new()
    sheet_amount.name = "TransferAmount"
    sheet_amount.add_theme_font_size_override("font_size", 20)
    sheet_amount.add_theme_color_override("font_color", Color("e9c46a"))
    picker_heading.add_child(sheet_amount)
    quantity.get_parent().remove_child(quantity)
    picker_box.add_child(quantity)
    quantity.heading.hide()  # the card heading carries "N to move"
    for button: Button in [quantity.minus, quantity.plus, quantity.preset_one, quantity.preset_half, quantity.preset_all]:
        UiStyle.steel_button(button)
    var summary_panel := PanelContainer.new()
    var dashed := StyleBoxFlat.new()
    dashed.bg_color = Color("0f1b2e")
    dashed.border_color = Color("3f5876")
    dashed.set_border_width_all(2)
    dashed.set_corner_radius_all(12)
    dashed.set_content_margin_all(10)
    summary_panel.add_theme_stylebox_override("panel", dashed)
    column.add_child(summary_panel)
    message.add_theme_font_size_override("font_size", 17)
    message.add_theme_color_override("font_color", Color("b7c4d6"))
    summary_panel.add_child(message)
    # On taller phones the spare height is shared between the sections instead of leaving one hole above the footer (#472 / #473).
    for before: Control in [picker_card, summary_panel, null]:
        var gap := Control.new()
        gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
        column.add_child(gap)
        if before != null:
            column.move_child(gap, before.get_index())
    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 10)
    column.add_child(footer)
    cancel_transfer = Button.new()
    cancel_transfer.name = "CancelTransfer"
    cancel_transfer.text = tr("Cancel")
    cancel_transfer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cancel_transfer.size_flags_stretch_ratio = 0.8
    UiStyle.steel_button(cancel_transfer)
    UiStyle.keep_touch_height(cancel_transfer, 44.0, true)
    cancel_transfer.pressed.connect(_close_sheet)
    footer.add_child(cancel_transfer)
    confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    confirm.size_flags_stretch_ratio = 1.4
    UiStyle.gold_button(confirm)
    footer.add_child(confirm)
    shell.track_action(cancel_transfer)
    shell.track_action(confirm)
    shell.track_touch(quantity)
    _sync_sheet()

func _open_transfer(troop := "", from_army := false) -> void:
    if state == null or visitor_id == 0 or state.visiting_army_id(gate) != visitor_id:
        return
    slots.clear_selection()
    if not troop.is_empty():
        slots.select_stack(troop, from_army)
    shell.hide()
    sheet.show()
    _sync_sheet()
    presentation_changed.emit()

func _close_sheet() -> void:
    _clear_preview()
    slots.clear_selection()
    sheet.hide()
    shell.show()
    _sync_sheet()
    presentation_changed.emit()

## Header back: one step toward the map (the transfer sheet, then a building sheet, then the city).
func _back() -> void:
    if sheet.visible:
        _close_sheet()
    elif tabs.current_tab != 0:
        tabs.current_tab = 0
    else:
        finished.emit()

## Selecting a stack (or changing the quantity) previews the move to the other side straight away.
func _auto_preview() -> void:
    if state == null or slots.selected_troop.is_empty():
        _clear_preview()
        _sync_sheet()
        return
    _preview_transfer(slots.selected_troop, not slots.selected_from_army)

func _sync_sheet() -> void:
    if sheet == null:
        return
    var troop: String = slots.selected_troop
    var city: Dictionary = state.settlement_at(gate) if state != null else {}
    sheet_arrows.up_active = not troop.is_empty() and slots.selected_from_army
    sheet_arrows.down_active = not troop.is_empty() and not slots.selected_from_army
    sheet_arrows.queue_redraw()
    if troop.is_empty() or city.is_empty():
        sheet_selected.text = tr("SELECT A STACK")
        sheet_amount.text = ""
        confirm.text = tr("Move troops")
    else:
        var troop_label := SettlementSummary.troop_name(troop, city.get("civilization", "Human"))
        var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
        var source: Dictionary = visitor.get("troops", {}) if slots.selected_from_army else city.get("garrison", {})
        sheet_selected.text = tr("SELECTED  %d %s") % [int(source.get(troop, 0)), troop_label]
        sheet_amount.text = tr("%d TO MOVE") % int(quantity.value)
        confirm.text = tr("Move %d %s") % [int(quantity.value), troop_label]
    confirm.disabled = accepted.is_empty()

func open(game_state, tile: Vector2i) -> void:
    state = game_state
    gate = tile
    _clear_preview()
    slots.clear_selection()
    sheet.hide()
    shell.show()
    hub_note.hide()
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
        strip.hide()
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
    _update_info_bar(city)
    _update_summary()
    slots.set_transfer_available(not visitor.is_empty())
    strip.show_garrison(garrison, state.garrison_origins(city), not visitor.is_empty())
    hero_tabs.transfer_button.disabled = visitor.is_empty()
    var hero_name: String = tr("Visiting army") if visitor.get("heroes", []).is_empty() else ("%s's army" % visitor.heroes.front().name)
    slots.set_card_headings(hero_name, tr("LEADERSHIP %d / %d") % [Movement.leadership_used(visitor_troops), state.leadership(visitor) if not visitor.is_empty() else 0],
        tr("%s garrison") % state.settlement_name(city), tr("CAPACITY %d / %d") % [Movement.leadership_used(garrison), city.garrison_capacity])
    slots.show_rosters(visitor_troops, garrison, state.army_origins(visitor) if not visitor.is_empty() else {}, state.garrison_origins(city))
    var troop_names := PackedStringArray()
    var visitor_origins: Dictionary = state.army_origins(visitor) if not visitor.is_empty() else {}
    for troop: String in visitor_troops.keys():
        var cohort: Dictionary = visitor_origins.get(troop, {})
        var origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        troop_names.append("%d %s" % [visitor_troops[troop], (SettlementSummary.cohort_name(troop, origin) if not origin.is_empty() else SettlementSummary.troop_name(troop, "")).to_upper()])
    # A hero's portrait follows the hero's own kingdom, never the culture of the settlement visited (#529).
    hero_tabs.show_heroes(visitor.get("heroes", []), state.factions[state.player].civilization, " · ".join(troop_names))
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
    dismiss_available = opportunity.get("available", false)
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
    opportunity_details.text = "  ·  ".join(lines)
    opportunity_details.add_theme_font_size_override("font_size", 14)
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
    summary.visible = false
    if is_instance_valid(roster_carousel):
        roster_carousel.visible = false  # hero and city switching live on the map ribbons, not on the mockup's city screen
    # The hub follows the mockup (no status text); the building sheets carry the dismiss control.
    opportunity_details.hide()
    dismiss_opportunities.visible = not troops and dismiss_available
    scene.visible = troops  # the castle is the hub; the building sheets open straight onto their own panel
    strip.visible = troops
    chips.visible = false  # status chips are folded into the info bar and the Move troops cards
    summary.visible = false
    hero_tabs.visible = troops
    confirm.disabled = accepted.is_empty()
    recruitment_view.box.hide()
    recruitment_actions.hide()
    tab_details.visible = tabs.current_tab == 3
    construction_view.hide()
    tavern_view.hide()
    sub_card.visible = not troops
    if troops:
        shell.heading.text = state.settlement_name(city)
    else:
        shell.heading.text = tr(SUB_SHEET_TITLES[tabs.current_tab])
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
    UiStyle.skin_buttons(sub_card, PackedStringArray(PRIMARY_ACTIONS))
    UiStyle.skin_buttons(recruitment_actions, PackedStringArray(PRIMARY_ACTIONS))

func _building_tapped(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    if scene.status_of(building) == "built":
        if building == "Tavern":
            tabs.current_tab = 3
            return
        if building in RECRUITING_BUILDINGS:
            tabs.current_tab = 1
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
    message.text = tr("Move %d %s to %s?") % [count, SettlementSummary.troop_name(troop, ""), tr("visiting army") if to_army else tr("garrison")]
    _sync_sheet()
    presentation_changed.emit()

func _confirm_transfer() -> void:
    if accepted.is_empty():
        return
    var result: Dictionary = state.transfer_garrison(state.player, visitor_id, gate, transfer_to_army, batches, accepted)
    _clear_preview()
    slots.clear_selection()
    _refresh()
    message.text = tr("Troops transferred.") if result.get("success", false) else tr("Transfer unavailable: %s") % str(result.get("reason", "unavailable"))
    hub_note.text = message.text
    hub_note.show()
    sheet.hide()
    shell.show()
    _sync_sheet()
    presentation_changed.emit()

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
    var limit: Dictionary = state.max_garrison_transfer(state.player, visitor_id, gate, not slots.selected_from_army, slots.selected_troop)
    # The picker tops out at the largest move the destination accepts, never at what the source merely holds.
    quantity.set_available(maxi(1, int(limit.max)) if int(limit.held) > 0 else int(source.get(slots.selected_troop, 1)))
    if bool(limit.limited) and int(limit.held) > 0:
        message.text = tr("Destination room limits this move to %d of %d.") % [int(limit.max), int(limit.held)]
