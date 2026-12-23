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
const Construction = preload("res://scripts/core/construction.gd")
const BuildTab = preload("res://scripts/ui/city_build_tab.gd")
const BuildingDetails = preload("res://scripts/ui/city_building_sheet.gd")
const RecruitTab = preload("res://scripts/ui/city_recruit_tab.gd")
const StatusBanner = preload("res://scripts/ui/city_status_banner.gd")
const TabStrip = preload("res://scripts/ui/city_tab_strip.gd")
const TavernPanel = preload("res://scripts/ui/tavern_panel.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const CitySceneView = preload("res://scripts/ui/city_scene.gd")
const GarrisonStrip = preload("res://scripts/ui/garrison_strip.gd")
## `tabs` keeps the order the rest of the game uses; the visible strip shows City, Build and Recruit.
const TAB_CITY := 0
const TAB_RECRUIT := 1
const TAB_BUILD := 2
const TAB_TAVERN := 3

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
var scene: CitySceneView
var tab_strip: TabStrip
var banner: StatusBanner
var build_tab: BuildTab
var building_sheet: BuildingDetails
var recruit_tab: RecruitTab
var recruit_focus := ""
var opportunity_details: Label
var dismiss_opportunities: Button
var slots: SettlementTroopSlots
var hero_tabs: SettlementHeroTabs
var quantity: QuantityPicker
var message: Label
var tab_details: Label
var hire_offer := Button.new()
var tavern_view: TavernPanel
var confirm: Button
var accepted: Dictionary = {}
var batches: Dictionary = {}
var visitor_id := 0
var transfer_to_army := false
var discard_dialog: ConfirmationDialog
var pending_direction := 0
var back_button: Button
var info_bar: VBoxContainer
var info_gold: Label
var info_coin: TextureRect
var info_tier: Label
var info_income: Label
var strip: GarrisonStrip
var hub_note: Label
var sheet: PanelContainer
var sheet_body: BoxContainer
var sheet_side: VBoxContainer
var sheet_selected: Label
var sheet_amount: Label
var sheet_arrows: TransferArrows
var cancel_transfer: Button
var dismiss_available := false
var sub_card: PanelContainer
const PRIMARY_ACTIONS := ["Hire"]

## Opaque to every edge of the screen, past the page margin, so no map shows around the city.
func _draw() -> void:
    # On a phone the city covers the screen's edges too; on a larger screen it is a panel over the landscape.
    var beside := get_viewport_rect().size.x > UiStyle.PANEL_SIZE.x
    draw_rect(Rect2(Vector2.ZERO, size) if beside else Rect2(-global_position, get_viewport_rect().size), RavenTheme.WOOD_DARK)

func _ready() -> void:
    resized.connect(queue_redraw)
    visibility_changed.connect(queue_redraw)
    shell = ResponsiveShell.new()
    add_child(shell)
    navigation = HBoxContainer.new()
    shell.add_header(navigation)
    navigation.add_theme_constant_override("separation", 10)
    back_button = _header_button("back", tr("Back to map"))
    back_button.name = "CityBack"
    back_button.text = tr("Map")
    back_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    back_button.pressed.connect(_back)
    navigation.add_child(back_button)
    var names := VBoxContainer.new()
    names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    names.alignment = BoxContainer.ALIGNMENT_CENTER
    names.add_theme_constant_override("separation", -2)
    navigation.add_child(names)
    shell.heading.reparent(names)
    shell.heading.clip_text = true
    shell.heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    shell.heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    info_tier = CityUi.label("", 13, RavenTheme.PARCHMENT_DARK)
    names.add_child(info_tier)
    _build_info_bar()
    banner = StatusBanner.new()
    shell.add_header(banner)
    banner.choose_pressed.connect(func() -> void: tabs.current_tab = TAB_BUILD)
    tab_strip = TabStrip.new()
    shell.add_header(tab_strip)
    tab_strip.tab_chosen.connect(func(tab: int) -> void: tabs.current_tab = tab)
    tabs = TabBar.new()
    for title: String in ["City", "Recruit", "Build", "Tavern"]:
        tabs.add_tab(tr(title))
    tabs.tab_changed.connect(_tab_changed)
    shell.add_header(tabs)
    tabs.hide()  # the model behind the visible strip; the Tavern is reached from its building
    body = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    shell.content.add_child(body)
    scene = CitySceneView.new()
    scene.name = "CityScene"
    scene.building_selected.connect(_building_tapped)
    hire_offer.name = "CityHireOffer"
    hire_offer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hire_offer.pressed.connect(func() -> void: tabs.current_tab = TAB_TAVERN)
    body.add_child(hire_offer)
    body.add_child(scene)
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
    slots.recruitment_requested.connect(func() -> void: tabs.current_tab = TAB_RECRUIT)
    body.add_child(slots)
    slots.set_compact_switching(true)
    # Transfer controls come straight after the city scene; the long status text moves below them (#472).
    body.move_child(slots, scene.get_index() + 1)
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
    build_tab = BuildTab.new()
    build_tab.building_chosen.connect(open_building)
    body.add_child(build_tab)
    recruit_tab = RecruitTab.new()
    body.add_child(recruit_tab)
    shell.add_footer(recruit_tab.footer)
    recruit_tab.purchased.connect(func(_message: String) -> void: _refresh())
    recruit_tab.building_requested.connect(open_building)
    recruit_tab.changed.connect(func() -> void: presentation_changed.emit())
    tavern_view = TavernPanel.new()
    body.add_child(tavern_view)
    tavern_view.presentation_changed.connect(func() -> void: presentation_changed.emit())
    tavern_view.done.hide()
    tavern_view.get_child(0).custom_minimum_size.x = 288  # wide enough for the candidate rows; fits a 320 px phone
    tavern_view.summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tavern_view.recruit_button.pressed.connect(_refresh)
    tavern_view.hide()
    sub_card = PanelContainer.new()
    sub_card.name = "TavernCard"
    sub_card.add_theme_stylebox_override("panel", _card_style())
    body.add_child(sub_card)
    var sub_box := VBoxContainer.new()
    sub_box.add_theme_constant_override("separation", 8)
    sub_card.add_child(sub_box)
    for sub_view: Control in [tab_details, tavern_view]:
        sub_view.reparent(sub_box)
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
    building_sheet = BuildingDetails.new()
    add_child(building_sheet)
    building_sheet.hide()
    building_sheet.closed.connect(close_building)
    building_sheet.building_chosen.connect(open_building)
    building_sheet.build_requested.connect(_start_building)
    building_sheet.visit_requested.connect(_visit)
    CityUi.on_resize(self, func() -> void:
        if visible and state != null:
            _refresh.call_deferred())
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

## Treasury and daily income at the right of the header; they stay on every tab (TAD v0.13 7.1).
func _build_info_bar() -> void:
    info_bar = VBoxContainer.new()
    info_bar.name = "CityInfoBar"
    info_bar.alignment = BoxContainer.ALIGNMENT_CENTER
    info_bar.add_theme_constant_override("separation", -2)
    navigation.add_child(info_bar)
    var treasury := HBoxContainer.new()
    treasury.alignment = BoxContainer.ALIGNMENT_END
    info_bar.add_child(treasury)
    info_coin = CityUi.picture(CityUi.COIN, 0, 0)
    treasury.add_child(info_coin)
    info_gold = CityUi.label("", 18, RavenTheme.BRASS_LIGHT, true)
    info_gold.name = "CityTreasury"
    treasury.add_child(info_gold)
    info_income = CityUi.label("", 13)
    info_income.name = "CityIncome"
    info_income.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    info_bar.add_child(info_income)

func _update_info_bar(city: Dictionary) -> void:
    var points := CityUi.unit(self)
    # Where height is scarce the construction status shares the header's row.
    var home: Container = navigation if CityUi.shallow(self) else tab_strip.get_parent()
    if banner.get_parent() != home:
        banner.reparent(home, false)
        home.move_child(banner, 2 if home == navigation else tab_strip.get_index())
    banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    banner.size_flags_stretch_ratio = 1.6
    RavenTheme.title_label(shell.heading, int(23 * points))
    RavenTheme.apply_wood_button(back_button, int(15 * points))
    back_button.custom_minimum_size = Vector2(76, 44) * points
    info_tier.add_theme_font_size_override("font_size", int(13 * points))
    info_gold.add_theme_font_size_override("font_size", int(18 * points))
    info_income.add_theme_font_size_override("font_size", int(13 * points))
    info_coin.custom_minimum_size = Vector2(20, 20) * points
    info_gold.text = str(state.factions[state.player].gold)
    var tier := "Castle"
    if state.hamlets.has(city.tile):
        tier = Construction.classification(city.get("buildings", []))
    info_tier.text = tr(tier)
    info_income.text = tr("+%d per day") % Economy.settlement_income(city)
    if Economy.is_occupied(city):
        info_income.text = tr("No income until Day %d") % Economy.resume_day(city, state.day)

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
    var backdrop: StyleBoxTexture = RavenTheme.panel_style("wood").duplicate()
    backdrop.set_content_margin_all(8.0)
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
    RavenTheme.title_label(title, 34)
    header.add_child(title)
    var sheet_close := _header_button("close", tr("Close"))
    sheet_close.name = "TransferClose"
    sheet_close.pressed.connect(_close_sheet)
    header.add_child(sheet_close)
    slots.get_parent().remove_child(slots)
    slots.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slots.size_flags_stretch_ratio = 1.4
    # Rosters above the quantity in portrait, beside it when the window is too shallow for both.
    sheet_body = BoxContainer.new()
    sheet_body.name = "TransferBody"
    sheet_body.vertical = true
    sheet_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sheet_body.add_theme_constant_override("separation", 10)
    column.add_child(sheet_body)
    sheet_body.add_child(slots)
    sheet_side = VBoxContainer.new()
    sheet_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sheet_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sheet_side.add_theme_constant_override("separation", 10)
    sheet_body.add_child(sheet_side)
    slots.rosters.add_theme_constant_override("separation", 6)
    slots.set_sheet_mode(true)
    var garrison_card := PanelContainer.new()
    garrison_card.name = "GarrisonCard"
    garrison_card.add_theme_stylebox_override("panel", _card_style())
    slots.rosters.add_child(garrison_card)
    slots.garrison_column.reparent(garrison_card)
    garrison_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sheet_arrows = TransferArrows.new()
    slots.rosters.add_child(sheet_arrows)
    var army_card := PanelContainer.new()
    army_card.name = "ArmyCard"
    army_card.add_theme_stylebox_override("panel", _card_style())
    slots.rosters.add_child(army_card)
    slots.army_column.reparent(army_card)
    army_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var picker_card := PanelContainer.new()
    picker_card.add_theme_stylebox_override("panel", _card_style())
    sheet_side.add_child(picker_card)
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
    sheet_side.add_child(summary_panel)
    message.add_theme_font_size_override("font_size", 17)
    message.add_theme_color_override("font_color", Color("b7c4d6"))
    summary_panel.add_child(message)
    # On taller phones the spare height is shared between the sections instead of leaving one hole above the footer (#472 / #473).
    for before: Control in [picker_card, null]:
        var gap := Control.new()
        gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
        sheet_side.add_child(gap)
        if before != null:
            sheet_side.move_child(gap, before.get_index())
    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 10)
    sheet_side.add_child(footer)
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
    CityUi.on_resize(self, _arrange_sheet)
    _arrange_sheet()
    _sync_sheet()

func _arrange_sheet() -> void:
    sheet_body.vertical = not CityUi.shallow(self)

func _open_transfer(troop := "", from_army := false) -> void:
    if state == null or visitor_id == 0 or state.visiting_army_id(gate) != visitor_id:
        return
    slots.clear_selection()
    if not troop.is_empty():
        slots.select_stack(troop, from_army)
    shell.hide()
    sheet.show()
    _sync_sheet()
    CityUi.readable(sheet, CityUi.unit(self), 13.0)
    presentation_changed.emit()

func _close_sheet() -> void:
    _clear_preview()
    slots.clear_selection()
    sheet.hide()
    shell.show()
    _sync_sheet()
    presentation_changed.emit()

## The header button says where it leads.
func name_way_back(to_report: bool) -> void:
    back_button.text = tr("Kingdom") if to_report else tr("Map")
    back_button.accessibility_name = tr("Back to Kingdom") if to_report else tr("Back to map")
    back_button.tooltip_text = back_button.accessibility_name

func _back() -> void:
    if sheet.visible:
        _close_sheet()
    close_building()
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
        confirm.text = tr("Move %d %s") % [int(quantity.value), CityUi.counted(troop_label, int(quantity.value))]
    confirm.disabled = accepted.is_empty()

func open(game_state, tile: Vector2i, tab := TAB_CITY) -> void:
    state = game_state
    gate = tile
    recruit_focus = ""
    building_sheet.hide()
    tabs.set_block_signals(true)
    tabs.current_tab = tab
    tabs.set_block_signals(false)
    recruit_tab.open(state, gate)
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
        scene.hide()
        hire_offer.hide()
        banner.hide()
        tab_strip.hide()
        info_bar.hide()
        info_tier.hide()
        building_sheet.hide()
        sub_card.hide()
        build_tab.hide()
        recruit_tab.hide()
        recruit_tab.footer.hide()
        tab_details.hide()
        summary.show()
        tavern_view.hide()
        confirm.hide()
        opportunity_details.hide()
        dismiss_opportunities.hide()
        return
    for control: Control in [banner, tab_strip, info_bar, info_tier]:
        control.show()
    shell.heading.text = state.settlement_name(city)
    shell.heading.tooltip_text = shell.heading.text
    visitor_id = state.visiting_army_id(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
    var visitor_troops: Dictionary = visitor.get("troops", {})
    var garrison: Dictionary = city.get("garrison", {})
    scene.show_city(state, city)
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
    summary.text = "\n".join(lines)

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

func _show_hire_offer(on_city: bool) -> void:
    hire_offer.hide()
    if not on_city:
        return
    var status: Dictionary = state.tavern_status(state.player, gate)
    if status.get("candidates", []).is_empty():
        return
    var reason: String = state.hero_recruitment_restriction(state.player, gate)
    var missing: int = status.price - state.factions[state.player].gold
    var availability := tr("Can hire") if reason.is_empty() else tr(reason)
    if reason == "Insufficient gold.":
        availability = tr("Need %dg more") % missing
    var scale_unit := CityUi.unit(self)
    hire_offer.custom_minimum_size.y = 44 * scale_unit
    hire_offer.add_theme_font_size_override("font_size", int(15 * scale_unit))
    var candidate: Dictionary = status.candidates.front()
    var chosen := tavern_view.selected_candidate_id(gate)
    for available: Dictionary in status.candidates:
        if available.id == chosen:
            candidate = available
            break
    hire_offer.text = tr("Tavern · %s · %dg · %s") % [candidate.name, status.price, availability]
    hire_offer.show()

func _apply_tab() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var tab := tabs.current_tab
    if tab == TAB_CITY:
        _update_summary()
    summary.hide()
    opportunity_details.hide()
    if is_instance_valid(roster_carousel):
        roster_carousel.visible = false  # hero and city switching live on the map ribbons, not on the city screen
    _show_hire_offer(tab == TAB_CITY)
    scene.visible = tab == TAB_CITY
    strip.visible = tab == TAB_CITY
    hero_tabs.visible = tab == TAB_CITY and visitor_id != 0
    build_tab.visible = tab == TAB_BUILD
    recruit_tab.visible = tab == TAB_RECRUIT
    recruit_tab.footer.visible = tab == TAB_RECRUIT
    sub_card.visible = tab == TAB_TAVERN
    tab_details.hide()
    tavern_view.hide()
    confirm.disabled = accepted.is_empty()
    banner.show_status(state, city, tab != TAB_BUILD)
    tab_strip.show_tabs(tab, CityUi.startable(state, city), CityUi.reserve_total(city))
    _place_dismiss(tab)
    match tab:
        TAB_RECRUIT:
            recruit_tab.refresh()
        TAB_BUILD:
            build_tab.show_city(state, city)
        TAB_TAVERN:
            if city.get("buildings", []).has("Tavern"):
                tavern_view.open(state, gate)
            else:
                tab_details.text = tr("No tavern is available here.")
                tab_details.show()
    if building_sheet.visible:
        building_sheet.city = city
        building_sheet.refresh()
    UiStyle.skin_buttons(sub_card, PackedStringArray(PRIMARY_ACTIONS))
    if tab == TAB_TAVERN:
        var points := CityUi.unit(self)
        tavern_view.fit_width(minf(size.x - 84.0, 420.0 * points))
        CityUi.readable(sub_card, points, 15.0)
        _style_candidates(points)
        tavern_view.heading.add_theme_font_size_override("font_size", int(18 * points))

## The chosen hero stands out by a parchment row, as the chosen tab and destination do.
func _style_candidates(points: float) -> void:
    for row: Node in tavern_view.option.get_children():
        var button := row as Button
        button.add_theme_constant_override("icon_max_width", int(48 * points))
        button.custom_minimum_size.y = 56 * points
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        for style: String in ["pressed", "hover_pressed"]:
            button.add_theme_stylebox_override(style, CityUi.box(RavenTheme.PARCHMENT, RavenTheme.BRASS, 3, int(8 * points), 4 * points))
        for color_name: String in ["font_pressed_color", "font_hover_pressed_color"]:
            button.add_theme_color_override(color_name, RavenTheme.INK)

## Puts off this city's suggestions: "Not now" takes the place of Choose once the buildings are in view. While something is
## being built only troops can still be suggested, so the offer moves to Recruit and says what it hides.
func _place_dismiss(tab: int) -> void:
    if dismiss_opportunities.get_parent() != banner.extra:
        dismiss_opportunities.reparent(banner.extra, false)
    var points := CityUi.unit(self)
    RavenTheme.apply_wood_button(dismiss_opportunities, int(14 * points))
    dismiss_opportunities.custom_minimum_size = Vector2(74, 44) * points
    var building: bool = state.settlement_at(gate).has("pending_construction")
    dismiss_opportunities.text = tr("Hide troop\nalert") if building else tr("Hide city\nalerts")
    dismiss_opportunities.accessibility_name = dismiss_opportunities.text.replace("\n", " ")
    dismiss_opportunities.visible = dismiss_available and not dismiss_opportunities.disabled and tab == (TAB_RECRUIT if building else TAB_BUILD)

func _building_tapped(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    if scene.status_of(building) == "built" and (building == "Tavern" or not CityUi.troop_of(building).is_empty()):
        _visit(building)
    else:
        open_building(building)

## Shows a building's details over the Build tab. Looking never spends anything.
func open_building(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    tabs.current_tab = TAB_BUILD
    building_sheet.open(state, city, building)
    presentation_changed.emit()

func close_building() -> void:
    building_sheet.hide()
    presentation_changed.emit()

func _start_building(building: String) -> void:
    if state.start_construction(state.player, gate, building):
        close_building()
    _refresh()

func _visit(building: String) -> void:
    building_sheet.hide()
    if building == "Tavern":
        tabs.current_tab = TAB_TAVERN
        return
    recruit_focus = CityUi.troop_of(building)
    tabs.current_tab = TAB_RECRUIT

func _tab_changed(_index: int) -> void:
    shell.show()
    building_sheet.hide()
    _clear_preview()
    if state != null:
        if tabs.current_tab == TAB_RECRUIT:
            recruit_tab.open(state, gate, recruit_focus)
        recruit_focus = ""
        _apply_tab()
        shell.content.scroll_vertical = 0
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
        building_sheet.hide()
        recruit_tab.open(state, gate)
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
    message.text = tr("Move %d %s to %s?") % [count, CityUi.counted(SettlementSummary.troop_name(troop, ""), count), tr("visiting army") if to_army else tr("garrison")]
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
